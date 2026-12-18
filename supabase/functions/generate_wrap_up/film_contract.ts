// The film contract (#561): rules every template's planner keeps, checked
// on one shape. Each template decides its own scenes, but the story is
// always told in the trip's day order:
//
// - the film is split into chapters of consecutive Journal days, in day
//   order (day labels never go backwards; a day only repeats as a part of
//   a day the template splits on purpose);
// - a template with day pages gives each chapter exactly one, and every
//   day with a photo in the film is in a chapter;
// - every scene inside a chapter shows only its chapter's days' photos and
//   words, and a photo carried across a cut stays in its chapter;
// - no text shows twice in one scene;
// - plus the standing rules: ≤ 75 s, coverage, no scene type twice in a
//   row (day pages too), at most 3 reveals.
//
// Opening, quest list, finale and ending scenes are the whole film's
// (chapter null): they may show any day.
//
// Test-only: film_contract.test.ts runs it on every template; nothing in
// the edge function imports it.

import type { TripData } from "./gather.ts";
import { norm, noteAboutDay } from "./film_slots.ts";
import { isWeakLine } from "./excerpts.ts";
import { dayNumberOf } from "./sky_story.ts";
import { withFilmPhotos } from "./film_photos.ts";
import { WRAP_UP_LIMITS } from "./wrap_up_limits.ts";
import { skyStoryFilm } from "./sky_film.ts";
import { goldenVowsFilm, gvShortestSeconds } from "./gv_film.ts";
import { neonNightFilm } from "./neon_film.ts";
import { fieldNotesFilm } from "./fn_film.ts";
import { firstSnowFilm } from "./fs_film.ts";
import { FS_REVEALS } from "./fs_skeleton.ts";
import { sunkissedFilm } from "./sk_film.ts";
import { SK_REVEALS, type SkType } from "./sk_skeleton.ts";

export type ContractTemplate =
  | "sky_story"
  | "golden_vows"
  | "neon_night"
  | "field_notes"
  | "first_snow"
  | "sunkissed";

export const CONTRACT_TEMPLATES: readonly ContractTemplate[] = [
  "sky_story",
  "golden_vows",
  "neon_night",
  "field_notes",
  "first_snow",
  "sunkissed",
];

// A word on screen: a note's (note_id), a photo's caption or place
// (photo_id), else text the contract finds the source of itself.
export interface CWord {
  text: string;
  note_id?: string | null;
  photo_id?: string | null;
  // What it is ("title", "line", "caption"…), for the report.
  what: string;
}

// The app's finale tile counts (#564), each tile 54 px (5 % wide).
const SKY_MOSAIC_TILES = 122;
const NN_HEART_TILES = 137;

// The photos [tiles] cells show of [ids]: all of them, or sampled evenly
// (the app's ⌊k × N / cells⌋) when there are more photos than cells.
function tilesShow(ids: readonly string[], tiles: number): string[] {
  if (ids.length <= tiles) return [...ids];
  return [
    ...new Set(
      Array.from(
        { length: tiles },
        (_, k) => ids[Math.floor((k * ids.length) / tiles) % ids.length],
      ),
    ),
  ];
}

export interface CScene {
  kind: string;
  // Its chapter's index, or null: the whole film's (opening, quest list,
  // finale, ending, mosaic).
  chapter: number | null;
  // The chapter's day page (Sky Story's page, a Field Notes day, a First
  // Snow day transition, a Neon / Golden Vows chapter card, a Sunkissed
  // day or route page).
  dayPage: boolean;
  // The finale / mosaic: the whole film's photos.
  finale?: boolean;
  // Coverage (#564): the photos this scene shows at ≥ 5 % of the frame's
  // width, as its player draws them. Absent: all of [photo_ids], unless
  // [smallTiles] (then none).
  shown?: string[];
  // A finale whose tiles are under 5 % of the frame's width (none since
  // #564 grew Sky Story's mosaic and Neon Night's heart to 54 px).
  smallTiles?: boolean;
  // The photos it features at ≥ 15 % of the frame's width for ≥ 1 s.
  // Absent: all of [photo_ids], unless [finale] (then none).
  featured?: string[];
  reveal?: boolean;
  photo_ids: string[];
  // A photo flown in from the scene before.
  carry_in?: string | null;
  words: CWord[];
}

export interface CChapter {
  // Its Journal day numbers (1 = the memory's first day), ascending.
  days: number[];
  // A part of a day the template splits on purpose (its days repeat the
  // chapter before's).
  part?: boolean;
}

export interface CFilm {
  template: ContractTemplate;
  hasDayPages: boolean;
  chapters: CChapter[];
  scenes: CScene[];
  // null: the player holds it (Neon Night's NnFit).
  seconds: number | null;
  // The film's photos.
  photos: number;
  // Variety: day pages may follow day pages (Sky Story is all pages).
  variety: boolean;
}

export interface ContractInput {
  name: string;
  tripData: TripData;
  heroScores?: Record<string, number>;
  summaries?: ReadonlyMap<string, string>;
  orientations?: Record<string, string>;
}

export interface Violation {
  template: ContractTemplate;
  memory: string;
  rule: string;
  detail: string;
}

export const CONTRACT_RULES = [
  "day labels never go backwards",
  "each chapter has exactly one day page",
  "every day with photos is in a chapter",
  "no scene mixes chapters",
  "no carry crosses chapters",
  "every word comes from its scene's own days",
  "no text twice in one scene",
  "no weak note line",
  "length ≤ 75 s",
  "coverage",
  "featured",
  "no scene type twice in a row",
  "at most 3 reveals",
] as const;

const range = (a: number, b: number) =>
  Array.from({ length: Math.max(0, b - a + 1) }, (_, k) => a + k);

// --- Adapters: each template's content as a CFilm ------------------------

function skyBoard(input: ContractInput): CFilm | null {
  const film = skyStoryFilm(input.tripData, null, {
    heroScores: input.heroScores,
    summaries: input.summaries,
  });
  const c = film.content;
  if (!c) return null;
  const caps = captionsOf(input.tripData);
  const chapters: CChapter[] = [];
  const scenes: CScene[] = [
    {
      kind: "opening",
      chapter: null,
      dayPage: false,
      photo_ids: [],
      words: [],
    },
  ];
  c.pages.forEach((p, k) => {
    const days = range(p.first_day, p.last_day ?? p.first_day);
    const prev = chapters[chapters.length - 1];
    chapters.push({
      days,
      part: !!prev && prev.days.join() === days.join(),
    });
    const words: CWord[] = [];
    if (p.headline) words.push({ text: p.headline, what: "headline" });
    for (const e of p.excerpts) {
      words.push({ text: e.text, note_id: e.note_id, what: "line" });
    }
    if (p.excerpts.length === 0 && p.note && p.note_id) {
      words.push({ text: p.note, note_id: p.note_id, what: "note" });
    }
    if (p.sky_line) words.push({ text: p.sky_line, what: "sky line" });
    const cap = caps.get(p.hero_photo_id);
    if (cap) {
      words.push({ text: cap, photo_id: p.hero_photo_id, what: "caption" });
    }
    scenes.push({
      kind: "page",
      chapter: k,
      dayPage: true,
      photo_ids: [p.hero_photo_id, ...p.extra_photo_ids],
      words,
    });
  });
  scenes.push({
    kind: "mosaic",
    chapter: null,
    dayPage: false,
    finale: true,
    // #564: 116 + 6 tiles of 54 px (sky_mosaic.dart).
    shown: tilesShow(c.mosaic_photo_ids, SKY_MOSAIC_TILES),
    photo_ids: c.mosaic_photo_ids,
    words: [],
  });
  return {
    template: "sky_story",
    hasDayPages: true,
    chapters,
    scenes,
    seconds: film.seconds,
    photos: filmPhotoCount(input),
    variety: false,
  };
}

function gvBoard(input: ContractInput): CFilm | null {
  const film = goldenVowsFilm(input.tripData, null, {
    heroScores: input.heroScores,
    orientations: input.orientations,
    summaries: input.summaries,
  });
  const c = film.content;
  type Item =
    | { order: number; kind: "chapter"; chapter: number; page: number }
    | { order: number; kind: "main"; hero: number };
  const items: Item[] = [];
  c.chapters.forEach((ch, i) => {
    const pages = ch.pages ??
      [{ photo_ids: ch.photo_ids, layout: ch.layout, order: 1000 + i }];
    pages.forEach((p, k) =>
      items.push({ order: p.order, kind: "chapter", chapter: i, page: k })
    );
  });
  c.heroes.forEach((h, k) =>
    items.push({ order: h.order ?? k, kind: "main", hero: k })
  );
  items.sort((a, b) => a.order - b.order);
  // A chapter's days are its skeleton's (a day too small joins its
  // neighbour, so its prints may not show every one of them).
  const start = input.tripData.trip.start_date ?? "";
  const daysOf = (i: number) =>
    uniqueSorted(
      (film.skeleton.chapters[i]?.days ?? []).map((d) => dayNumberOf(start, d)),
    );
  const chapters: CChapter[] = c.chapters.map((_, i) => {
    const days = daysOf(i);
    return { days, part: i > 0 && daysOf(i - 1).join() === days.join() };
  });
  const mainChapter = new Map(
    film.skeleton.mains.map((m) => [m.photo_id, m.chapter]),
  );
  const scenes: CScene[] = [
    {
      kind: "opening",
      chapter: null,
      dayPage: false,
      photo_ids: [],
      words: [],
    },
  ];
  if (c.packing) {
    scenes.push({
      kind: "packing",
      chapter: null,
      dayPage: false,
      photo_ids: [],
      words: [],
    });
  }
  let current: number | null = null;
  for (const it of items) {
    if (it.kind === "chapter") {
      const ch = c.chapters[it.chapter];
      const page = (ch.pages ?? [{ photo_ids: ch.photo_ids, note: null }])[
        it.page
      ];
      current = it.chapter;
      const words: CWord[] = [];
      if (it.page === 0 && ch.title) {
        words.push({ text: ch.title, what: "title" });
      }
      if (page.note) words.push({ text: page.note, what: "page line" });
      scenes.push({
        kind: it.page === 0 ? "chapter" : "prints",
        chapter: it.chapter,
        dayPage: it.page === 0,
        photo_ids: page.photo_ids,
        words,
      });
    } else {
      const h = c.heroes[it.hero];
      const words: CWord[] = [];
      if (h.label) {
        words.push({ text: h.label, photo_id: null, what: "label" });
      }
      if (h.note) words.push({ text: h.note, what: "note" });
      scenes.push({
        kind: "main",
        chapter: mainChapter.get(h.photo_id) ?? current,
        dayPage: false,
        photo_ids: [h.photo_id],
        words,
      });
    }
  }
  if (c.carousel) {
    scenes.push({
      kind: "carousel",
      chapter: null,
      dayPage: false,
      photo_ids: c.carousel.photo_ids,
      words: [],
    });
  }
  scenes.push({
    kind: "heart",
    chapter: null,
    dayPage: false,
    finale: true,
    photo_ids: c.heart_photo_ids,
    words: [],
  });
  return {
    template: "golden_vows",
    hasDayPages: true,
    chapters,
    scenes,
    seconds: gvShortestSeconds(c),
    photos: filmPhotoCount(input),
    variety: false,
  };
}

function neonBoard(input: ContractInput): CFilm | null {
  const c = neonNightFilm(input.tripData, null, input.heroScores ?? {})
    .content;
  const start = input.tripData.trip.start_date;
  if (!start || c.chapters.length === 0) return null;
  const chapters: CChapter[] = c.chapters.map((ch, i) => {
    const days = uniqueSorted(ch.days.map((d) => dayNumberOf(start, d)));
    const prev = i > 0
      ? uniqueSorted(c.chapters[i - 1].days.map((d) => dayNumberOf(start, d)))
      : [];
    return { days, part: prev.join() === days.join() };
  });
  const scenes: CScene[] = [
    {
      kind: "opening",
      chapter: null,
      dayPage: false,
      photo_ids: [],
      words: [],
    },
  ];
  if (c.plan.length > 0) {
    scenes.push({
      kind: "plan",
      chapter: null,
      dayPage: false,
      photo_ids: [],
      words: [],
    });
  }
  const noteAfter = c.note
    ? (c.note.after_chapter ?? c.chapters.length - 1)
    : -2;
  c.chapters.forEach((ch, i) => {
    const words: CWord[] = [{ text: ch.title, what: "title" }];
    if (ch.note) words.push({ text: ch.note, what: "card line" });
    // A split alone (#564): no card; the split opens the chapter with its
    // title as its label.
    if (!ch.no_card) {
      scenes.push({
        kind: "card",
        chapter: i,
        dayPage: true,
        photo_ids: ch.card_photo_ids,
        featured: nnCardShown(ch.card_photo_ids),
        words,
      });
    }
    ch.moments.forEach((m, j) => {
      const opens = ch.no_card === true && j === 0;
      scenes.push({
        kind: m.type,
        chapter: i,
        dayPage: opens,
        photo_ids: m.photo_ids,
        words: [
          ...(opens ? [{ text: ch.title, what: "title" }] : []),
          ...(m.words ?? []).map((w) => ({
            text: w.text,
            what: "moment words",
          })),
        ],
      });
    });
    if (i === noteAfter && c.note) {
      scenes.push({
        kind: "note",
        chapter: i,
        dayPage: false,
        photo_ids: c.note.photo_id ? [c.note.photo_id] : [],
        words: [{
          text: c.note.text,
          note_id: c.note.note_id ?? null,
          what: "note scene",
        }],
      });
    }
  });
  scenes.push({
    kind: "heart",
    chapter: null,
    dayPage: false,
    finale: true,
    // #564: 137 cells of 54 px tiles (neon_heart.dart).
    shown: tilesShow(c.heart_photo_ids, NN_HEART_TILES),
    photo_ids: c.heart_photo_ids,
    words: [],
  });
  return {
    template: "neon_night",
    hasDayPages: true,
    chapters,
    scenes,
    seconds: null,
    photos: filmPhotoCount(input),
    variety: true,
  };
}

function fnBoard(input: ContractInput): CFilm | null {
  const film = fieldNotesFilm(input.tripData, null, {
    heroScores: input.heroScores,
    orientations: input.orientations,
    summaries: input.summaries,
  });
  const c = film.content;
  if (!c) return null;
  const caps = captionsOf(input.tripData);
  const chapters: CChapter[] = c.groups.map((g) => ({
    days: range(g.first_day, g.last_day),
  }));
  const scenes: CScene[] = c.scenes.map((s) => {
    const words: CWord[] = [];
    if (s.title) words.push({ text: s.title, what: "title" });
    if (s.line) {
      words.push({ text: s.line.text, note_id: s.line.note_id, what: "line" });
    }
    if (s.type === "hero" || s.type === "lake") {
      const cap = caps.get(s.photo_ids[0]);
      if (cap) {
        words.push({ text: cap, photo_id: s.photo_ids[0], what: "caption" });
      }
    }
    const global = ["opening", "plan", "finale", "closing"].includes(s.type);
    return {
      kind: s.type,
      chapter: global ? null : s.group,
      // The roll draws its first 12 frames (fn_scenes.dart `_roll`).
      shown: s.type === "roll"
        ? s.photo_ids.slice(0, FN_ROLL_FRAMES)
        : undefined,
      featured: s.type === "roll"
        ? s.photo_ids.slice(0, FN_ROLL_FRAMES)
        : undefined,
      dayPage: s.type === "daytrans",
      finale: s.type === "finale",
      // The mosaic holds the finale's photos (#564: 5.3 % wide).
      photo_ids: s.type === "finale" ? c.finale_photo_ids : s.photo_ids,
      words,
    };
  });
  return {
    template: "field_notes",
    hasDayPages: true,
    chapters,
    scenes,
    seconds: c.seconds,
    photos: filmPhotoCount(input),
    variety: true,
  };
}

function fsBoard(input: ContractInput): CFilm | null {
  const film = firstSnowFilm(input.tripData, null, {
    heroScores: input.heroScores,
    summaries: input.summaries,
  });
  const c = film.content;
  if (!c) return null;
  const chapters: CChapter[] = c.chapters.map((ch) => ({
    days: range(ch.first_day, ch.last_day),
    part: ch.part !== null && ch.part > 0,
  }));
  const titled = new Set<number>();
  const scenes: CScene[] = c.scenes.map((s) => {
    const dayPage = s.type === "snowday" || s.type === "footprints";
    const words: CWord[] = [];
    if (
      dayPage && s.chapter !== null && !titled.has(s.chapter) &&
      c.chapters[s.chapter]?.title
    ) {
      titled.add(s.chapter);
      words.push({ text: c.chapters[s.chapter].title!, what: "title" });
    }
    if (s.line) {
      words.push({ text: s.line.text, note_id: s.line.note_id, what: "line" });
    }
    const global = ["opening", "list", "finale", "ending"].includes(s.type);
    return {
      kind: s.type,
      chapter: global ? null : s.chapter,
      dayPage,
      finale: s.type === "finale",
      reveal: FS_REVEALS.has(s.type),
      // The snowflake holds the finale's photos (#564: ≥ 6.8 % wide).
      photo_ids: s.type === "finale" ? c.finale_photo_ids : s.photo_ids,
      words,
    };
  });
  return {
    template: "first_snow",
    // One chapter of one day plays no day transition (by design).
    hasDayPages: c.multi_day || c.chapters.length > 1,
    chapters,
    scenes,
    seconds: c.seconds,
    photos: filmPhotoCount(input),
    variety: true,
  };
}

// Sunkissed: each day / route page opens a chapter of its `days`; the
// scenes after it, up to the next, are that chapter's.
function skBoard(input: ContractInput): CFilm | null {
  const film = sunkissedFilm(input.tripData, {
    heroScores: input.heroScores,
    summaries: input.summaries,
    orientations: input.orientations,
  });
  const c = film.content;
  if (!c) return null;
  const chapters: CChapter[] = [];
  const declared = (c as { chapters?: { days: number[]; part?: boolean }[] })
    .chapters;
  if (declared) {
    for (const ch of declared) {
      chapters.push({ days: ch.days, part: ch.part ?? false });
    }
  }
  let current: number | null = null;
  const scenes: CScene[] = c.scenes.map((s) => {
    const sc = s as typeof s & { chapter?: number | null };
    const dayPage = s.type === "day" || s.type === "route";
    const global = ["opening", "quest", "finale", "ending"].includes(s.type);
    if (!declared && dayPage) {
      chapters.push({ days: [...s.days] });
      current = chapters.length - 1;
    }
    const chapter = global ? null : declared ? (sc.chapter ?? null) : current;
    const words: CWord[] = [];
    if (s.title) {
      words.push({
        text: s.title.text,
        note_id: s.title.note_id,
        what: "title",
      });
    }
    for (const l of s.lines) {
      words.push({ text: l.text, note_id: l.note_id, what: "opener line" });
    }
    if (s.note) {
      words.push({ text: s.note.text, note_id: s.note.note_id, what: "note" });
    }
    if (s.line) {
      words.push({ text: s.line.text, note_id: s.line.note_id, what: "line" });
    }
    // What each print shows: a slot's caption, else the photo's caption
    // (a carried print: its place), as the app draws it.
    const printed = !["opening", "quest", "finale", "ending", "note"]
      .includes(s.type);
    // Each caption once per scene (#561, the app's onceACaption): a twin
    // shows its place when that isn't shown yet, else nothing.
    const seen = new Set<string>(
      [s.title?.text, ...s.lines.map((l) => l.text)].flatMap((x) =>
        x ? [norm(x)] : []
      ),
    );
    for (const id of printed ? s.photo_ids : []) {
      const slot = s.captions[id];
      const p = c.photos[id];
      const carried = id === s.carry_in;
      let text: string | null = slot?.text ??
        (carried ? p?.place : p?.caption) ?? p?.place ?? null;
      if (text && seen.has(norm(text))) {
        text = p?.place && !seen.has(norm(p.place)) ? p.place : null;
      }
      if (text) seen.add(norm(text));
      if (text) {
        words.push({
          text,
          note_id: slot?.note_id ?? null,
          photo_id: slot?.note_id ? null : id,
          what: carried ? "carried print's place" : "print caption",
        });
      }
    }
    return {
      kind: s.type,
      chapter,
      dayPage,
      finale: s.type === "finale",
      // The finale's rays hold its prints large (#561).
      featured: s.type === "finale" ? s.photo_ids : undefined,
      reveal: SK_REVEALS.has(s.type as SkType),
      photo_ids: s.photo_ids,
      carry_in: s.carry_in,
      words,
    };
  });
  return {
    template: "sunkissed",
    hasDayPages: true,
    chapters,
    scenes,
    seconds: c.seconds,
    photos: filmPhotoCount(input),
    variety: true,
  };
}

export function boardOf(
  template: ContractTemplate,
  input: ContractInput,
): CFilm | null {
  switch (template) {
    case "sky_story":
      return skyBoard(input);
    case "golden_vows":
      return gvBoard(input);
    case "neon_night":
      return neonBoard(input);
    case "field_notes":
      return fnBoard(input);
    case "first_snow":
      return fsBoard(input);
    case "sunkissed":
      return skBoard(input);
  }
}

// --- Coverage: what each player shows large enough ---------------------
//
// Two measures (#564), on the players:
// - shown: on screen at ≥ 5 % of the frame's width. The coverage rule
//   counts it: every photo under 30, else 70 %.
// - featured: at ≥ 15 % of the frame's width for ≥ 1 s; at least
//   min(n, 20) photos.
// Measured:
// - Sky Story's mosaic tiles are 36 px of 1080 (3.3 %, sky_mosaic.dart):
//   not shown;
// - Golden Vows' heart cells hold max(N, 44) photos: 8–10 % (shown, not
//   featured);
// - Neon Night's card is a contact sheet of 106.5 px cells: a tile 2
//   columns wide is 225 px (21 %, featured), a 1-column tile 10 %
//   (shown); its heart's tiles are 40 px (3.7 %): not shown;
// - Field Notes' mosaic holds max(N, 80) cells: 5.3 % (shown); the roll
//   draws 12 frames of 280 px (featured), the rest never;
// - First Snow's snowflake prints are ≥ 73 px (6.8 %, shown);
// - Sunkissed's finale rays hold their prints large: featured.
// Overlap is not measured: a print covered by the next one still counts.

const FN_ROLL_FRAMES = 12;

// Which of a Neon card's photos sit in tiles 2 columns wide (ported from
// NnContactSheet.forPhotos).
export function nnCardShown(ids: readonly string[]): string[] {
  const n = ids.length;
  if (n <= 4) return [...ids];
  if (n === 5) return ids.slice(0, 3);
  if (n < 10) return [ids[0], ids[3]];
  return [ids[0], ids[3]];
}

// --- Checks --------------------------------------------------------------

function uniqueSorted(xs: readonly number[]): number[] {
  return [...new Set(xs)].sort((a, b) => a - b);
}

function filmPhotoCount(input: ContractInput): number {
  return withFilmPhotos(input.tripData, input.heroScores ?? {}).photos
    .filter((p) => p.use_in_wrap_up !== false).length;
}

function captionsOf(tripData: TripData): Map<string, string> {
  return new Map(
    tripData.photos.flatMap((p) =>
      p.caption?.trim() ? [[p.id, p.caption.trim()] as const] : []
    ),
  );
}

// Each photo's Journal day number.
function photoDays(tripData: TripData): Map<string, number> {
  const start = tripData.trip.start_date;
  return new Map(
    tripData.photos.flatMap((p) =>
      start && p.day_date
        ? [[p.id, dayNumberOf(start, p.day_date)] as const]
        : []
    ),
  );
}

// Each note's day number: its Journal day, or the day before for a note
// about "yesterday" written during the trip (noteAboutDay). A note of a
// day without photos plays on the nearest day with photos (#468), so it
// is that day's.
function noteDays(
  tripData: TripData,
  pDays: ReadonlyMap<string, number>,
): Map<string, number> {
  const start = tripData.trip.start_date;
  const photoDays = uniqueSorted([...pDays.values()]);
  const nearest = (d: number) =>
    photoDays.length === 0 || photoDays.includes(d)
      ? d
      : photoDays.reduce((best, x) =>
        Math.abs(x - d) < Math.abs(best - d) ? x : best
      );
  return new Map(
    tripData.notes.flatMap((n) =>
      start && n.id && n.day_date
        ? [
          [
            n.id,
            nearest(dayNumberOf(start, noteAboutDay(tripData, n, n.day_date))),
          ] as const,
        ]
        : []
    ),
  );
}

// The days [w] can come from: its note's, its photo's, else every note
// holding the text and every photo whose caption or place holds it. Empty:
// not the user's day words (the memory's name, "Day N", a fallback).
function wordDays(
  w: CWord,
  tripData: TripData,
  pDays: ReadonlyMap<string, number>,
  nDays: ReadonlyMap<string, number>,
): number[] {
  if (w.note_id) {
    // A note's day, or the day of the photo it was written on.
    const n = tripData.notes.find((x) => x.id === w.note_id);
    return uniqueSorted(
      [nDays.get(w.note_id), n?.photo_id ? pDays.get(n.photo_id) : undefined]
        .filter((d): d is number => !!d),
    );
  }
  if (w.photo_id) {
    const d = pDays.get(w.photo_id);
    return d ? [d] : [];
  }
  const t = norm(w.text);
  if (!t || t === norm(tripData.trip.name)) return [];
  const out: number[] = [];
  for (const n of tripData.notes) {
    if (n.id && norm(n.content).includes(t)) {
      const d = nDays.get(n.id);
      if (d) out.push(d);
      const p = n.photo_id ? pDays.get(n.photo_id) : undefined;
      if (p) out.push(p);
    }
  }
  for (const p of tripData.photos) {
    const own = [p.caption, p.place_text].filter((x): x is string => !!x)
      .map(norm);
    if (own.some((o) => o === t || (o.includes(t) && t.length >= 4))) {
      const d = pDays.get(p.id);
      if (d) out.push(d);
    }
  }
  return uniqueSorted(out);
}

const sameText = (a: string, b: string) => {
  const x = norm(a);
  const y = norm(b);
  if (!x || !y) return false;
  if (x === y) return true;
  // One inside the other: a phrase of 3+ words, or most of it (a name of
  // a word or two inside a line is the line's subject, not a repeat:
  // "Szimpla Kert" over "This particular is called Szimpla Kert…"; Neon's
  // `overlaps`, #448).
  const [short, long] = x.length <= y.length ? [x, y] : [y, x];
  return ` ${long} `.includes(` ${short} `) &&
    (short.split(" ").length >= 3 || short.length >= 0.6 * long.length);
};

const label = (days: readonly number[]) =>
  days.length === 0
    ? "Day ?"
    : days.length === 1
    ? `Day ${days[0]}`
    : days[days.length - 1] - days[0] === days.length - 1
    ? `Days ${days[0]}–${days[days.length - 1]}`
    : `Days ${days.join(", ")}`;

// The words that name a scene rather than say a line of a note.
const NAMING = new Set(["title", "headline", "label"]);

// Every rule [film] breaks for [input].
export function checkContract(film: CFilm, input: ContractInput): Violation[] {
  const out: Violation[] = [];
  const add = (rule: (typeof CONTRACT_RULES)[number], detail: string) =>
    out.push({ template: film.template, memory: input.name, rule, detail });
  const { tripData } = input;
  const pDays = photoDays(tripData);
  const nDays = noteDays(tripData, pDays);
  const { chapters, scenes } = film;

  // Chapters in the order they play.
  const played: number[] = [];
  for (const s of scenes) {
    if (s.chapter !== null && played[played.length - 1] !== s.chapter) {
      played.push(s.chapter);
    }
  }
  for (let k = 1; k < played.length; k++) {
    const a = chapters[played[k - 1]];
    const b = chapters[played[k]];
    if (!a || !b) continue;
    const back = b.days[0] < a.days[a.days.length - 1];
    const again = !b.part && b.days.some((d) => a.days.includes(d));
    const revisit = played.slice(0, k - 1).includes(played[k]);
    if (back || again || revisit) {
      add(
        "day labels never go backwards",
        `${label(a.days)} → ${label(b.days)}${revisit ? " (revisited)" : ""}`,
      );
    }
  }
  // A day in two chapters that aren't parts of one day.
  // (Parts of one day follow each other, each marked a part.)
  const partsOf = (i: number, j: number) =>
    chapters.slice(i + 1, j + 1).every((c) =>
      c.part && c.days.join() === chapters[i].days.join()
    );
  chapters.forEach((b, j) => {
    chapters.slice(0, j).forEach((a, i) => {
      const shared = b.days.filter((d) => a.days.includes(d));
      if (shared.length && !partsOf(i, j)) {
        add(
          "each chapter has exactly one day page",
          `${label(shared)} opens chapters ${i + 1} and ${j + 1}`,
        );
      }
    });
  });
  if (film.hasDayPages) {
    chapters.forEach((ch, i) => {
      const pages = scenes.filter((s) => s.chapter === i && s.dayPage).length;
      if (pages !== 1) {
        add(
          "each chapter has exactly one day page",
          `chapter ${i + 1} (${label(ch.days)}): ${pages} day pages`,
        );
      }
    });
  }
  const covered = new Set(chapters.flatMap((c) => c.days));
  const filmDays = uniqueSorted(
    scenes.flatMap((s) => s.photo_ids).map((id) => pDays.get(id))
      .filter((d): d is number => !!d),
  );
  const missing = filmDays.filter((d) => !covered.has(d));
  if (missing.length) {
    add("every day with photos is in a chapter", `missing ${label(missing)}`);
  }

  scenes.forEach((s, i) => {
    const at = `scene ${i + 1} ${s.kind}`;
    if (s.chapter !== null) {
      const days = chapters[s.chapter]?.days ?? [];
      const strays = s.photo_ids.filter((id) =>
        id !== s.carry_in && pDays.has(id) && !days.includes(pDays.get(id)!)
      );
      if (strays.length) {
        add(
          "no scene mixes chapters",
          `${at} in ${label(days)} shows ${
            strays.map((id) => `${id} (Day ${pDays.get(id)})`).join(", ")
          }`,
        );
      }
      if (
        s.carry_in && pDays.has(s.carry_in) &&
        !days.includes(pDays.get(s.carry_in)!)
      ) {
        add(
          "no carry crosses chapters",
          `${at} in ${label(days)} carries ${s.carry_in} (Day ${
            pDays.get(s.carry_in)
          })`,
        );
      }
      for (const w of s.words) {
        const from = wordDays(w, tripData, pDays, nDays);
        if (from.length && !from.some((d) => days.includes(d))) {
          add(
            "every word comes from its scene's own days",
            `${at} in ${label(days)}: ${w.what} "${w.text}" is ${label(from)}`,
          );
        }
      }
    }
    // A line of a note is never a stutter, empty praise or a scrap
    // (#569: "It's it's really nice."). Titles name things: not lines.
    for (const w of s.words) {
      if (!w.note_id || NAMING.has(w.what)) continue;
      if (isWeakLine(w.text)) {
        add("no weak note line", `${at}: ${w.what} "${w.text}"`);
      }
    }
    s.words.forEach((w, k) => {
      const twin = s.words.slice(0, k).find((v) => sameText(v.text, w.text));
      if (twin) {
        add(
          "no text twice in one scene",
          `${at}: "${w.text}" as ${twin.what} and ${w.what}`,
        );
      }
    });
  });

  const limit = WRAP_UP_LIMITS.longestFilmSeconds;
  if (film.seconds !== null && film.seconds > limit + 1e-6) {
    add("length ≤ 75 s", `${film.seconds.toFixed(1)} s`);
  }
  const n = film.photos;
  // Shown (≥ 5 % wide): every photo under 30, else 70 % (#564).
  const shown = new Set(
    scenes.flatMap((s) => s.shown ?? (s.smallTiles ? [] : s.photo_ids)),
  ).size;
  const need = n < 30 ? n : Math.ceil(n * 0.7);
  if (shown < need) {
    add(
      "coverage",
      `${shown} / ${n} photos shown (≥ 5 % wide), ${need} needed`,
    );
  }
  // Featured (≥ 15 % wide for ≥ 1 s): at least min(n, 20) (#564); Sky
  // Story min(n, 15): 5 pages × 5 photos with its openings and transitions
  // don't fit 20 in 75 s (#565).
  const featured = new Set(
    scenes.flatMap((s) => s.featured ?? (s.finale ? [] : s.photo_ids)),
  ).size;
  const want = Math.min(n, film.template === "sky_story" ? 15 : 20);
  if (featured < want) {
    add(
      "featured",
      `${featured} / ${n} photos featured (≥ 15 % wide, ≥ 1 s), ${want} needed`,
    );
  }
  if (film.variety) {
    for (let i = 1; i < scenes.length; i++) {
      const a = scenes[i - 1];
      const b = scenes[i];
      if (a.kind === b.kind) {
        add(
          "no scene type twice in a row",
          `scenes ${i} and ${i + 1}: ${b.kind}`,
        );
      }
    }
  }
  const reveals = scenes.filter((s) => s.reveal).length;
  if (reveals > 3) add("at most 3 reveals", `${reveals} reveals`);
  return out;
}

// The film of [template] for [input] and its violations (none when the
// template makes no film of it).
export function runContract(
  template: ContractTemplate,
  input: ContractInput,
): { film: CFilm | null; violations: Violation[] } {
  const film = boardOf(template, input);
  return { film, violations: film ? checkContract(film, input) : [] };
}
