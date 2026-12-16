// Sunkissed's cut by code (#551, PR 4): the scene sequence, each scene's
// photo count and length, which photo goes where and which photo is carried
// across which cut. A port of the design's planner (docs/design/sunkissed,
// SUNKISSED.md §5, its four reference plans for 5 / 12 / 18 / 30 photos
// are the tests' truth):
//
// - Scene types and their ranges (photos, beats min / typical / max) are the
//   engine's, the same table as the app's `SkSceneType`.
// - The sequence is a size class's template (hero, water, rack, pair… in the
//   order of the reference plans) filtered by what the memory has: the water
//   scene needs 2+ photos that show water, the night scene 2+ evening photos,
//   the note page a line that fits, the route page 2+ places.
// - Counts start at each scene's minimum and grow one photo at a time in the
//   engine's order (montage, rack, day, route, water, night) until the fresh
//   photos shown equal the memory's photos (under 30) or 5/6 of them.
// - Each scene type plays once (#557), except the day pages (day, route),
//   which repeat to hold more photos, and the note page: up to 2, with at
//   least 3 scenes between them, when a second line fits and 75 s holds.
// - A photo is carried across at most ONE cut: the last photo fresh to scene
//   A flies into scene B when B takes one (docs: day, route, rack, montage,
//   note, water, night, finale, a pair's 3rd print) — never into the
//   opening, the quest list, a hero or the ending. The finale's balloon is
//   carried into the ending.
// - Lengths: typical beats (a montage 4 + 1.25 a photo), stretched toward the
//   floor (42 s), shrunk toward the minimum past the limit (75 s).
//
// Words and the dates are sk_film.ts's.

import type { TripData } from "./gather.ts";
import config from "./sunkissed.json" with { type: "json" };
import { buildFsBase, type FsBase, type FsPhoto } from "./fs_skeleton.ts";
import { hourOf } from "./fs_skeleton.ts";
import { waterPhotoIds } from "./film_template.ts";
import {
  groupDaysEvenly,
  SKY_MIN_PART_PHOTOS,
  SKY_PART_BREAK_MINUTES,
} from "./sky_skeleton.ts";
import { MAX_SKY_PAGES } from "./sky_story.ts";

export type SkType =
  | "opening"
  | "quest"
  | "day"
  | "route"
  | "hero"
  | "pair"
  | "rack"
  | "montage"
  | "note"
  | "water"
  | "night"
  | "finale"
  | "ending";

export type SkTransition = "leak" | "flare" | "flash" | "splash";

// [min photos, max photos, min beats, typical beats, max beats] — the app's
// SkSceneType.
export const SK_RANGE: Readonly<
  Record<SkType, readonly [number, number, number, number, number]>
> = {
  opening: [1, 1, 7, 8, 10],
  quest: [0, 1, 6, 7, 10],
  day: [1, 3, 6, 7, 9],
  route: [2, 4, 8, 10, 12],
  hero: [1, 1, 7, 8, 10],
  pair: [2, 3, 7, 8, 10],
  rack: [4, 6, 10, 13, 14],
  montage: [5, 8, 9, 12, 14],
  note: [0, 1, 6, 7, 12],
  water: [2, 4, 8, 9, 11],
  night: [2, 3, 8, 9, 11],
  finale: [6, 12, 11, 12, 14],
  ending: [0, 0, 6, 7, 8],
};

export const SK_BPM: number = config.bpm;
export const SK_BEAT = 60 / config.bpm;
export const SK_MAX_SECONDS: number = config.maxSeconds;
export const SK_FLOOR_SECONDS: number = config.floorSeconds;
export const SK_ALL_SHOWN_BELOW: number = config.allShownBelow;
export const SK_MAX_REVEALS: number = config.maxReveals;
export const SK_MAX_QUESTS: number = config.maxQuests;
export const SK_EVENING_HOUR: number = config.eveningHour;
export const SK_MIN_BALLOON_SCENES: number = config.minBalloonScenes;
export const SK_MAX_NOTE_PAGES: number = config.maxNotePages;
// Scenes between two note pages, at least.
export const SK_NOTE_PAGE_GAP: number = config.notePageGap;

// Scene types that may play more than once (#557): the day pages, and the
// note page up to SK_MAX_NOTE_PAGES.
export const SK_REPEATABLE: ReadonlySet<SkType> = new Set(["day", "route"]);

export const SK_REVEALS: ReadonlySet<SkType> = new Set([
  "hero",
  "pair",
  "montage",
]);

// Scenes the balloon plays in (SUNKISSED.md: the hero, pair, montage and the
// note page show at most its shadow).
const BALLOON_SCENES: ReadonlySet<SkType> = new Set([
  "opening",
  "quest",
  "day",
  "route",
  "rack",
  "water",
  "night",
  "finale",
  "ending",
]);

// Scenes that take a carried-in photo (the pair: as its 3rd print).
const TAKES_CARRY: ReadonlySet<SkType> = new Set([
  "day",
  "route",
  "rack",
  "montage",
  "note",
  "water",
  "night",
  "finale",
  "pair",
]);

// The order extra photos are dealt to scenes (engine.js).
const GROW_ORDER: readonly SkType[] = [
  "montage",
  "rack",
  "day",
  "route",
  "water",
  "night",
];

export type SkBand = "none" | "solo" | "small" | "crowd";

export const bandOf = (count: number): SkBand =>
  count <= 0 ? "none" : count === 1 ? "solo" : count <= 3 ? "small" : "crowd";

export interface SkScene {
  type: SkType;
  // Every photo the scene shows, in order (a carried-in photo first).
  photo_ids: string[];
  // The photo carried in from the scene before, else null.
  carry_in: string | null;
  beats: number;
  balloon: boolean;
  // The balloon arrives carried across the cut (finale → ending).
  balloon_carry: boolean;
  transition_in: SkTransition | null;
  // Its chapter's index (#562), or null: the whole film's (opening,
  // quest list, finale, ending).
  chapter: number | null;
  // Its chapter's first day number, else that of its first photo.
  day: number;
  // Local hours of its photos (the day page's sky).
  hours: number[];
}

export interface SkInputs {
  tripData: TripData;
  // Each note page's line: its beats and its note's day, in order (empty
  // = no note page; a second one plays when it fits, #557). A page plays
  // in its note's chapter (#562).
  notePages: readonly SkNotePage[];
  // The note page's photo (carried in), when the line has one.
  heroScores?: Readonly<Record<string, number>>;
}

export interface SkCut {
  base: FsBase;
  scenes: SkScene[];
  // The chapters in day order (#562): consecutive Journal days.
  chapters: SkChapterOut[];
  // The note pages that play, as indices into SkInputs.notePages.
  note_pages: number[];
  water: string[];
  evening: string[];
  // Photos shown fresh, in scenes besides the finale.
  fresh: number;
  // Photos shown anywhere (the finale's included).
  shown: Set<string>;
  seconds: number;
  limit_seconds: number;
  repeats: number;
  // Why a feature scene is in or out (Plan inspector).
  features: Record<string, string>;
  checks: { rule: string; ok: boolean; note?: string }[];
}

export const beatsToSeconds = (beats: number) => beats * SK_BEAT;

// Photo-count classes of the reference plans' scene orders.
function template(n: number): SkType[] {
  if (n <= 8) return ["hero", "night"];
  if (n <= 15) return ["hero", "water", "rack", "pair", "note"];
  if (n <= 24) return ["montage", "note", "pair", "rack", "hero", "night"];
  return ["hero", "route", "rack", "pair", "note", "night", "montage", "water"];
}

// The finale's photo count (spec reference plans: 5 → 6, 12 → 7, 18 → 9,
// 30 → 12).
export function finaleCount(n: number): number {
  return Math.max(6, Math.min(12, Math.round(7 + (n - 12) * 5 / 18)));
}

function sceneBeats(type: SkType, count: number, noteBeats: number): number {
  // (noteBeats: this note page's line.)
  const [, , lo, typ, hi] = SK_RANGE[type];
  if (type === "montage") {
    return Math.max(lo, Math.min(hi, Math.round(4 + 1.25 * count)));
  }
  if (type === "note") return Math.max(typ, Math.min(hi, noteBeats));
  return typ;
}

// --- Chapters (#562) -------------------------------------------------------
//
// The film follows the trip's days: its Journal days in order, split into
// chapters of consecutive days as Sky Story splits them (groupDaysEvenly,
// at most MAX_SKY_PAGES). Each chapter opens with its own day page (day,
// or route when its photos name 2+ places), then plays its own scenes;
// every scene's photos are its chapter's, and a photo is carried only
// into the next scene of its chapter (the opening's into the first day
// page, which is always its chapter's). Feature scenes (hero, pair,
// rack, montage, water, night, note) are dealt to the chapters that fit
// them; when the chapters can't all hold a scene besides their day page,
// or 75 s can't hold them, neighbouring chapters merge (as Sky Story's
// days share pages).

export interface SkChapter {
  // Its Journal days ('YYYY-MM-DD') and their numbers, in order.
  keys: string[];
  days: number[];
  // Its film photos, in time order.
  photos: FsPhoto[];
  water: string[];
  evening: string[];
  // Its distinct places (the photos' own): 2+ = a route page.
  places: number;
  // A part of a day the chapter before also plays (Sky Story's split of a
  // long day): its day page says the same day.
  part: boolean;
}

interface Planned {
  type: SkType;
  chapter: number | null;
  count: number;
  carried: boolean;
}

// The note pages wanted, in order: each line's reading beats and its
// note's Journal day (the page plays in that day's chapter).
export interface SkNotePage {
  beats: number;
  day: string;
}

// Feature scenes given up first when 75 s can't hold them: the ones that
// show the fewest photos for their time first (a hero 1 photo in 7 beats,
// a montage 8 in 9), so the film keeps its coverage.
const DROP_ORDER: readonly SkType[] = [
  "hero",
  "night",
  "pair",
  "water",
  "rack",
  "montage",
];

// The order chapters are dealt the scenes that take any photo: the ones
// that hold the most photos first.
const DEAL_ORDER: readonly SkType[] = ["montage", "rack", "pair", "hero"];

// The scenes that take their photos by quality, water or evening; the
// rest take the chapter's next photos in time order.
const minOf = (t: SkType) => SK_RANGE[t][0];

function chapterOf(
  ps: FsPhoto[],
  waterSet: ReadonlySet<string>,
  part: boolean,
): SkChapter {
  return {
    keys: [...new Set(ps.map((p) => p.dayKey))],
    days: [...new Set(ps.map((p) => p.day))],
    photos: ps,
    water: ps.filter((p) => waterSet.has(p.id)).map((p) => p.id),
    evening: ps.filter((p) => hourOf(p.t) >= SK_EVENING_HOUR).map((p) => p.id),
    places: new Set(
      ps.map((p) => p.place?.trim().toLowerCase()).filter((x) => x),
    ).size,
    part,
  };
}

// The longest break in a one-day chapter's photos that leaves
// SKY_MIN_PART_PHOTOS on each side, at least [minMinutes] long: where a
// part starts, else null.
function partBreak(c: SkChapter, minMinutes: number): number | null {
  if (c.keys.length !== 1) return null;
  let best: { at: number; gap: number } | null = null;
  for (
    let k = SKY_MIN_PART_PHOTOS;
    k <= c.photos.length - SKY_MIN_PART_PHOTOS;
    k++
  ) {
    const gap = c.photos[k].t - c.photos[k - 1].t;
    if (gap >= minMinutes && (!best || gap > best.gap)) best = { at: k, gap };
  }
  return best?.at ?? null;
}

// [chapters] with long days cut into parts while there is room for more
// chapters (Sky Story: at its 2 h breaks; [minMinutes] 0: at the longest
// break, for a day too big for one chapter), the biggest day first.
function withParts(
  chapters: SkChapter[],
  waterSet: ReadonlySet<string>,
  minMinutes: number,
  most = MAX_SKY_PAGES,
): SkChapter[] {
  const out = [...chapters];
  while (out.length < most) {
    const order = out.map((c, i) => ({ c, i, at: partBreak(c, minMinutes) }))
      .filter((x) => x.at !== null)
      .sort((x, y) => y.c.photos.length - x.c.photos.length);
    const pick = order[0];
    if (!pick) break;
    const a = chapterOf(
      pick.c.photos.slice(0, pick.at!),
      waterSet,
      pick.c.part,
    );
    const b = chapterOf(pick.c.photos.slice(pick.at!), waterSet, true);
    out.splice(pick.i, 1, a, b);
  }
  return out;
}

// The chapter splits to try, best first (#562): Sky Story's — the days
// shared evenly over at most MAX_SKY_PAGES chapters, long days in parts
// at their 2 h breaks while there is room — then the same days without
// parts, then a day too big for one chapter in parts at its longest
// break; then each with one chapter fewer (neighbouring days merge).
function chapterOptions(
  photos: readonly FsPhoto[],
  dayKeys: readonly string[],
  waterSet: ReadonlySet<string>,
): SkChapter[][] {
  const days = dayKeys.map((k) => photos.filter((p) => p.dayKey === k))
    .filter((d) => d.length > 0);
  if (days.length === 0) return [[]];
  const out: SkChapter[][] = [];
  const seen = new Set<string>();
  const add = (cs: SkChapter[]) => {
    const key = cs.map((c) => c.photos.map((p) => p.id).join()).join("|");
    if (seen.has(key)) return;
    seen.add(key);
    out.push(cs);
  };
  for (let k = Math.min(MAX_SKY_PAGES, days.length); k >= 1; k--) {
    const plain = groupDaysEvenly(days, k).map((g) =>
      chapterOf(g.flat(), waterSet, false)
    );
    add(withParts(plain, waterSet, SKY_PART_BREAK_MINUTES));
    add(plain);
    for (let most = MAX_SKY_PAGES; most > k; most--) {
      add(withParts(plain, waterSet, 0, most));
    }
  }
  return out;
}

// The chapter a note of [day] plays in: its day's, else the nearest.
function chapterOfDay(chapters: readonly SkChapter[], day: string): number {
  const at = chapters.findIndex((c) => c.keys.includes(day));
  if (at >= 0) return at;
  let best = 0;
  let gap = Infinity;
  chapters.forEach((c, i) => {
    for (const k of c.keys) {
      const g = Math.abs(Date.parse(k) - Date.parse(day));
      if (g < gap) {
        gap = g;
        best = i;
      }
    }
  });
  return best;
}

// Whether [types] is a legal sequence: no type twice in a row, reveals never
// adjacent.
function legal(types: readonly SkType[]): boolean {
  for (let i = 1; i < types.length; i++) {
    if (types[i] === types[i - 1]) return false;
    if (SK_REVEALS.has(types[i]) && SK_REVEALS.has(types[i - 1])) return false;
  }
  return types.filter((t) => SK_REVEALS.has(t)).length <= SK_MAX_REVEALS;
}

function notesApart(types: readonly SkType[]): boolean {
  const at = types.flatMap((t, i) => t === "note" ? [i] : []);
  return at.every((x, k) => k === 0 || x - at[k - 1] - 1 >= SK_NOTE_PAGE_GAP);
}

function permutations<T>(xs: readonly T[]): T[][] {
  if (xs.length <= 1) return [[...xs]];
  const out: T[][] = [];
  xs.forEach((x, i) => {
    for (const rest of permutations([...xs.slice(0, i), ...xs.slice(i + 1)])) {
      out.push([x, ...rest]);
    }
  });
  return out;
}

// Which cuts carry a photo: within a chapter, A's last fresh photo into
// B when B takes one; the opening's photo into the first day page; the
// last chapter's into the finale. Never a day page from another chapter.
function carriesOf(plan: readonly Planned[]): boolean[] {
  const carried = plan.map(() => false);
  for (let i = 1; i < plan.length; i++) {
    const a = plan[i - 1];
    const b = plan[i];
    const same = a.chapter !== null && a.chapter === b.chapter;
    const opening = a.type === "opening" && b.chapter === 0 &&
      (b.type === "day" || b.type === "route");
    const finale = b.type === "finale" && a.chapter !== null;
    if (!same && !opening && !finale) continue;
    const freshInA = a.count - (carried[i - 1] ? 1 : 0);
    if (
      a.count > 0 && freshInA >= 1 && TAKES_CARRY.has(b.type) &&
      (b.count > 0 || b.type === "note")
    ) carried[i] = true;
  }
  return carried;
}

const freshOf = (plan: readonly Planned[]) =>
  plan.reduce(
    (sum, s) => s.type === "finale" ? sum : sum + s.count - (s.carried ? 1 : 0),
    0,
  );

function rescale(
  plan: readonly Planned[],
  noteBeats: readonly number[],
): { beats: number[]; total: number } {
  let page = 0;
  const beats = plan.map((s) =>
    sceneBeats(
      s.type,
      s.count,
      s.type === "note" ? noteBeats[page++] ?? SK_RANGE.note[3] : 0,
    )
  );
  return { beats, total: beats.reduce((a, b) => a + b, 0) };
}

interface PlanTry {
  plan: Planned[];
  features: Record<string, string>;
  // Note pages kept, in film order (indices into the wanted pages).
  notePages: number[];
  ok: boolean;
  why: string;
}

// The scenes of [chapters]: the opening, the quest list, each chapter's
// day page and feature scenes, the finale and the ending, with counts.
function planChapters(
  chapters: readonly SkChapter[],
  n: number,
  globalPlaces: number,
  quests: number,
  notePages: readonly SkNotePage[],
  limitBeats: number,
): PlanTry {
  const features: Record<string, string> = {};
  const k = chapters.length;
  const dayType = (c: SkChapter): SkType =>
    globalPlaces >= 2 && c.places >= 2 ? "route" : "day";
  // Generic photos: those not kept for a water or night scene of their
  // chapter.
  const assigned: SkType[][] = chapters.map(() => []);
  const notesOf: number[][] = chapters.map(() => []);
  const wanted = template(n);
  // Note pages: in their note's chapter.
  notePages.forEach((p, i) => {
    if (i >= SK_MAX_NOTE_PAGES || !wanted.includes("note")) return;
    const c = chapterOfDay(chapters, p.day);
    if (notesOf[c].length > 0) return;
    notesOf[c].push(i);
    assigned[c].push("note");
  });
  features.note = notePages.length === 0
    ? "no note line fits the page: no note scene"
    : wanted.includes("note")
    ? `${notesOf.flat().length} note page(s), each in its note's chapter`
    : "this size of film plays no note page";
  const pick = (
    t: SkType,
    fits: (c: SkChapter, i: number) => boolean,
    score: (c: SkChapter, i: number) => number,
  ) => {
    let best = -1;
    let bestScore = -Infinity;
    chapters.forEach((c, i) => {
      if (assigned[i].includes(t) || !fits(c, i)) return;
      // A chapter that needs a scene of its own (every chapter but the
      // last) and has none yet first.
      const s = score(c, i) +
        (i < k - 1 && assigned[i].length === 0 ? 1000 : 0);
      if (s > bestScore) {
        best = i;
        bestScore = s;
      }
    });
    if (best >= 0) assigned[best].push(t);
    return best;
  };
  if (wanted.includes("water")) {
    const at = pick("water", (c) => c.water.length >= 2, (c) => c.water.length);
    features.water = at >= 0
      ? `${chapters[at].water.length} photos show water in ${
        label(chapters[at].days)
      }`
      : "no chapter has 2 photos that show water: no water scene";
  }
  if (wanted.includes("night")) {
    const at = pick(
      "night",
      (c) => c.evening.length >= 2,
      (c) => c.evening.length,
    );
    features.night = at >= 0
      ? `${chapters[at].evening.length} photos from ${SK_EVENING_HOUR}:00 in ${
        label(chapters[at].days)
      }`
      : `no chapter has 2 photos from ${SK_EVENING_HOUR}:00: no night scene`;
  }
  // The generic photos a chapter has left for more scenes.
  const room = (i: number) =>
    chapters[i].photos.length - minOf(dayType(chapters[i])) -
    assigned[i].reduce(
      (a, t) =>
        a + (t === "water" || t === "night" || t === "note" ? 0 : minOf(t)),
      0,
    ) -
    (assigned[i].includes("water") ? 2 : 0) -
    (assigned[i].includes("night") ? 2 : 0);
  for (const t of DEAL_ORDER) {
    if (!wanted.includes(t)) continue;
    pick(
      t,
      (_, i) =>
        room(i) >= minOf(t) &&
        // Two reveals need a scene between them.
        !(SK_REVEALS.has(t) &&
          assigned[i].some((x) => SK_REVEALS.has(x)) &&
          assigned[i].filter((x) => !SK_REVEALS.has(x)).length === 0),
      (_, i) => room(i),
    );
  }
  // Every chapter but the last plays a scene besides its day page (else
  // two day pages would follow each other).
  for (let i = 0; i < k - 1; i++) {
    if (assigned[i].length > 0) continue;
    const from = assigned.findIndex((a, j) =>
      j !== i && a.filter((t) => t !== "note").length >= 2 &&
      a.some((t) =>
        t === "hero"
          ? chapters[i].photos.length >= 2
          : t === "pair"
          ? chapters[i].photos.length >= 3
          : false
      )
    );
    if (from < 0) {
      return {
        plan: [],
        features,
        notePages: [],
        ok: false,
        why: `${label(chapters[i].days)} has no scene but its day page`,
      };
    }
    const t = assigned[from].find((x) =>
      x === "hero" || (x === "pair" && chapters[i].photos.length >= 3)
    )!;
    assigned[from] = assigned[from].filter((x) => x !== t);
    assigned[i].push(t);
  }
  // 75 s: give up feature scenes (never a chapter's only one) until the
  // shortest film fits.
  const lows = () =>
    SK_RANGE.opening[2] + (quests > 0 ? SK_RANGE.quest[2] : 0) +
    SK_RANGE.finale[2] + SK_RANGE.ending[2] +
    chapters.reduce((a, c, i) =>
      a + SK_RANGE[dayType(c)][2] +
      assigned[i].reduce((b, t) =>
        b + (t === "note"
          ? Math.max(
            SK_RANGE.note[2],
            notePages[notesOf[i][0]]?.beats ?? 0,
          )
          : SK_RANGE[t][2]), 0), 0);
  for (const t of DROP_ORDER) {
    if (lows() <= limitBeats) break;
    const at = assigned.findIndex((a) => a.includes(t));
    if (at < 0) continue;
    const others = assigned[at].filter((x) => x !== t);
    if (others.length === 0 && at < k - 1) continue;
    assigned[at] = others;
    features[t] = `no time for it within ${SK_MAX_SECONDS} s`;
  }
  if (lows() > limitBeats) {
    return {
      plan: [],
      features,
      notePages: [],
      ok: false,
      why: `${k} chapters don't fit ${SK_MAX_SECONDS} s`,
    };
  }
  // Order each chapter's scenes: the legal order nearest the template's,
  // a night scene last (the day's evening), water by its photos' time.
  const prefer = (t: SkType, c: SkChapter) =>
    t === "night"
      ? 1e9
      : t === "water"
      ? median(c.photos.filter((p) => c.water.includes(p.id)).map((p) => p.t))
      : t === "note"
      ? 5e8
      : wanted.indexOf(t) - 1e9;
  const head: SkType[] = ["opening", ...(quests > 0 ? ["quest" as const] : [])];
  let types: SkType[] = [...head];
  const chapterOf: (number | null)[] = head.map(() => null);
  for (let i = 0; i < k; i++) {
    const c = chapters[i];
    const base = [...assigned[i]].sort((a, b) => prefer(a, c) - prefer(b, c));
    const options = permutations(base).sort((x, y) =>
      displacement(x, base) - displacement(y, base)
    );
    const next = options.find((o) => legal([...types, dayType(c), ...o])) ??
      null;
    if (!next) {
      return {
        plan: [],
        features,
        notePages: [],
        ok: false,
        why: `${label(c.days)}: no legal order of ${base.join(", ")}`,
      };
    }
    types = [...types, dayType(c), ...next];
    chapterOf.push(i, ...next.map(() => i));
  }
  types.push("finale", "ending");
  chapterOf.push(null, null);
  // Two note pages too close: the second one goes.
  const kept: number[] = [];
  if (!notesApart(types)) {
    const last = types.lastIndexOf("note");
    types.splice(last, 1);
    chapterOf.splice(last, 1);
    features.note = "two note lines, but not 3 scenes apart: one note page";
  }
  const order = chapterOf.flatMap((c, i) => types[i] === "note" ? [c!] : []);
  for (const c of order) kept.push(notesOf[c][0]);
  if (!legal(types)) {
    return {
      plan: [],
      features,
      notePages: [],
      ok: false,
      why: "no legal sequence",
    };
  }
  const plan: Planned[] = types.map((type, i) => ({
    type,
    chapter: chapterOf[i],
    count: type === "finale" ? finaleCount(n) : minOf(type),
    carried: false,
  }));
  // Counts: minima, a note page of 1 only when carried into, a pair of 3
  // when it gets a 3rd print, then grown one photo at a time inside each
  // chapter until it shows its photos (under 30) or 5/6 of them.
  const settle = () => {
    for (let r = 0; r < 4; r++) {
      const carried = carriesOf(plan);
      plan.forEach((s, i) => {
        s.carried = carried[i];
        if (s.type === "note") s.count = s.carried ? 1 : 0;
        if (s.type === "pair") s.count = Math.max(s.count, s.carried ? 3 : 2);
      });
    }
  };
  settle();
  const cap = (s: Planned) => {
    const c = chapters[s.chapter!];
    const max = SK_RANGE[s.type][1];
    return s.type === "water"
      ? Math.min(max, c.water.length + (s.carried ? 1 : 0))
      : s.type === "night"
      ? Math.min(max, c.evening.length + (s.carried ? 1 : 0))
      : max;
  };
  chapters.forEach((c, ci) => {
    const target = n < SK_ALL_SHOWN_BELOW
      ? c.photos.length
      : Math.round(c.photos.length * config.freshShare);
    const mine = plan.filter((s) => s.chapter === ci);
    const fresh = () => freshOf(mine);
    // Never more fresh photos than the chapter has.
    while (fresh() > c.photos.length) {
      const s = [...mine].reverse().find((x) =>
        x.count > (x.type === "note" ? 0 : minOf(x.type))
      );
      if (!s) break;
      s.count -= 1;
    }
    for (let guard = 0; guard < 100 && fresh() < target; guard++) {
      let grew = false;
      for (const t of [...GROW_ORDER, "pair" as SkType]) {
        for (const s of mine) {
          if (s.type !== t || s.count >= cap(s)) continue;
          if (fresh() >= target) break;
          s.count += 1;
          grew = true;
        }
      }
      if (!grew) break;
    }
  });
  // The film's share (under 30: every photo; else 5/6): a chapter with
  // room makes up for one that has none, while it has photos left.
  const target = n < SK_ALL_SHOWN_BELOW ? n : Math.round(n * config.freshShare);
  for (let guard = 0; guard < 100 && freshOf(plan) < target; guard++) {
    let grew = false;
    for (const t of [...GROW_ORDER, "pair" as SkType]) {
      for (const s of plan) {
        if (s.type !== t || s.chapter === null || s.count >= cap(s)) continue;
        const c = chapters[s.chapter];
        const mine = plan.filter((x) => x.chapter === s.chapter);
        if (freshOf(mine) >= c.photos.length) continue;
        if (freshOf(plan) >= target) break;
        s.count += 1;
        grew = true;
      }
    }
    if (!grew) break;
  }
  settle();
  return { plan, features, notePages: kept, ok: true, why: "" };
}

function median(xs: number[]): number {
  if (xs.length === 0) return 0;
  const s = [...xs].sort((a, b) => a - b);
  return s[Math.floor(s.length / 2)];
}

// How far [order] moves scenes from [base]'s places.
function displacement(order: readonly SkType[], base: readonly SkType[]) {
  return order.reduce((a, t, i) => a + Math.abs(base.indexOf(t) - i), 0);
}

const label = (days: readonly number[]) =>
  days.length <= 1
    ? `Day ${days[0] ?? 1}`
    : `Days ${days[0]}–${days[days.length - 1]}`;

interface CutContext {
  base: FsBase;
  photos: FsPhoto[];
  n: number;
  waterSet: Set<string>;
  water: string[];
  evening: string[];
  noteBeats: number[];
  // Each note page's note's Journal day (SkInputs.notePages).
  noteDays: string[];
  limitBeats: number;
}

// The cut of [tripData] (its film photos).
export function cutSunkissed(input: SkInputs): SkCut {
  const { tripData } = input;
  const base = buildFsBase(tripData, { heroScores: input.heroScores });
  const photos = base.photos;
  const n = photos.length;
  const waterSet = new Set(waterPhotoIds(tripData));
  const water = photos.filter((p) => waterSet.has(p.id)).map((p) => p.id);
  const evening = photos.filter((p) => hourOf(p.t) >= SK_EVENING_HOUR)
    .map((p) => p.id);
  const notePages = input.notePages;
  const noteBeats = notePages.map((p) => p.beats);
  const quests = Math.min((tripData.quests ?? []).length, SK_MAX_QUESTS);
  const limitBeats = Math.floor(SK_MAX_SECONDS / SK_BEAT);
  const ctx: CutContext = {
    base,
    photos,
    n,
    waterSet,
    water,
    evening,
    noteBeats,
    noteDays: notePages.map((p) => p.day),
    limitBeats,
  };
  const build = (
    cs: SkChapter[],
    t: PlanTry,
    m: readonly string[],
  ) => buildCut(ctx, cs, t, m);

  // The first chapter split whose film keeps every rule (photo bands
  // are a preference); else the first that plays legally, so the film
  // keeps as many chapters as it can (#562).
  const merges: string[] = [];
  let fallback: SkCut | null = null;
  for (const cs of chapterOptions(photos, base.dayKeys, waterSet)) {
    const t = planChapters(cs, n, base.places, quests, notePages, limitBeats);
    const name = cs.map((c) => label(c.days)).join(", ");
    if (!t.ok) {
      merges.push(`${name}: ${t.why}`);
      continue;
    }
    const cut = build(cs, t, merges);
    const broken = cut.checks.filter((k) =>
      !k.ok && !k.rule.startsWith("photo bands")
    );
    if (broken.length === 0) return cut;
    fallback ??= cut;
    merges.push(`${name}: ${broken.map((k) => k.rule).join(", ")}`);
  }
  if (fallback) {
    fallback.features.chapters += " — no split keeps every rule";
    return fallback;
  }
  const one = chapterOptions(photos, base.dayKeys, waterSet).at(-1)!;
  return build(one, {
    plan: [],
    features: {},
    notePages: [],
    ok: false,
    why: "",
  }, merges);
}

// [chapters] as planned by [tried], dealt and timed.
function buildCut(
  ctx: CutContext,
  chapters: SkChapter[],
  tried: PlanTry,
  merges: readonly string[],
): SkCut {
  const {
    base,
    photos,
    n,
    waterSet,
    water,
    evening,
    noteBeats,
    noteDays,
    limitBeats,
  } = ctx;
  const features = { ...tried.features };
  features.chapters = `${chapters.length} chapter(s): ${
    chapters.map((c) => label(c.days)).join(", ")
  }${merges.length ? ` (tried first: ${merges.join("; ")})` : ""}`;
  // One chapter that still breaks a rule plays as planned (the checks
  // say so); an empty memory plays nothing.
  const plan = tried.plan.length > 0 ? tried.plan : [
    { type: "opening" as SkType, chapter: null, count: 1, carried: false },
    {
      type: "finale" as SkType,
      chapter: null,
      count: finaleCount(n),
      carried: false,
    },
    { type: "ending" as SkType, chapter: null, count: 0, carried: false },
  ];
  const pageBeats = tried.notePages.map((i) => noteBeats[i]);
  const types = plan.map((s) => s.type);
  const { beats } = rescale(plan, pageBeats);
  // Stretch toward the floor, then shrink under the limit (a beat at a
  // time, scene by scene, to each one's range).
  const floorBeats = Math.ceil(SK_FLOOR_SECONDS / SK_BEAT);
  const sum = () => beats.reduce((a, b) => a + b, 0);
  for (let guard = 0; sum() < floorBeats && guard < 400; guard++) {
    let grew = false;
    for (let i = 0; i < beats.length && sum() < floorBeats; i++) {
      if (beats[i] < SK_RANGE[types[i]][4]) {
        beats[i] += 1;
        grew = true;
      }
    }
    if (!grew) break;
  }
  // A note page never goes below its line's reading time.
  let page = 0;
  const floors = types.map((t) =>
    t === "note"
      ? Math.max(SK_RANGE.note[2], pageBeats[page++] ?? 0)
      : SK_RANGE[t][2]
  );
  // Day pages last (#562): they open their chapter with its words.
  const opener = (t: SkType) => t === "day" || t === "route";
  for (const pass of [false, true]) {
    for (let guard = 0; sum() > limitBeats && guard < 400; guard++) {
      let shrank = false;
      for (let i = beats.length - 1; i >= 0 && sum() > limitBeats; i--) {
        if (opener(types[i]) && !pass) continue;
        if (beats[i] > floors[i]) {
          beats[i] -= 1;
          shrank = true;
        }
      }
      if (!shrank) break;
    }
  }

  // Photos, chapter by chapter: the opening's the earliest; a day page
  // its chapter's first; the hero its chapter's best; water from its
  // water photos, night from its evening ones; the rest in time order.
  // When a chapter can't show all its photos, near-duplicates (within 3
  // minutes of one at least as good) and the weakest stay out first;
  // each day keeps its best photo.
  const byId = base.byId;
  const byTime = (a: FsPhoto, b: FsPhoto) =>
    a.dayKey.localeCompare(b.dayKey) || a.t - b.t;
  const byQuality = (a: FsPhoto, b: FsPhoto) => b.q - a.q || byTime(a, b);
  const isDup = (p: FsPhoto) =>
    photos.some((o) =>
      o.id !== p.id && o.dayKey === p.dayKey &&
      Math.abs(o.t - p.t) <= 3 && (o.q > p.q || (o.q === p.q && o.t < p.t))
    );
  const used = new Set<string>();
  const dropped = new Set<string>();
  chapters.forEach((c, ci) => {
    const mine = plan.filter((s) => s.chapter === ci);
    const showing = freshOf(mine);
    const leave = Math.max(0, c.photos.length - showing);
    if (leave === 0) return;
    const reserved = new Set<string>([
      ...(mine.some((s) => s.type === "water") ? c.water : []),
      ...(mine.some((s) => s.type === "night") ? c.evening : []),
    ]);
    for (const key of c.keys) {
      const best = c.photos.filter((p) =>
        p.dayKey === key
      ).sort((x, y) => y.q - x.q || x.t - y.t)[0];
      if (best) {
        reserved.add(best.id);
      }
    }
    c.photos.filter((p) => !reserved.has(p.id))
      .map((p) => ({ p, dup: isDup(p) }))
      .sort((x, y) =>
        Number(y.dup) - Number(x.dup) || x.p.q - y.p.q || y.p.t - x.p.t
      )
      .slice(0, leave)
      .forEach((o) => dropped.add(o.p.id));
  });
  const takeFrom = (
    pool: readonly FsPhoto[],
    count: number,
    order: (a: FsPhoto, b: FsPhoto) => number,
  ): string[] => {
    const out = pool.filter((p) => !used.has(p.id) && !dropped.has(p.id))
      .sort(order).slice(0, count);
    out.forEach((p) => used.add(p.id));
    return out.map((p) => p.id);
  };
  // The photo [b] may take from [freshOfA]: a water scene only a water
  // photo, a night scene only an evening one (#562), else A's last.
  const suits = (b: SkType, id: string) =>
    b === "water"
      ? waterSet.has(id)
      : b === "night"
      ? hourOf(byId.get(id)?.t ?? 0) >= SK_EVENING_HOUR
      : true;
  // Each note page's note day, in film order (#569): the page carries in
  // a photo of that day, so its line and its photo are of one day (the
  // Day 6 house under a Day 5 line was not).
  const pageDays = tried.notePages.map((k) => noteDays[k] ?? "");
  const nextPageDay = (i: number): string | null => {
    if (plan[i + 1]?.type !== "note") return null;
    const k = plan.slice(0, i + 1).filter((x) => x.type === "note").length;
    return pageDays[k] || null;
  };
  const scenes: SkScene[] = [];
  let prevFresh: string[] = [];
  let notePage = 0;
  plan.forEach((s, i) => {
    const c = s.chapter === null ? null : chapters[s.chapter];
    const pageDay = s.type === "note" ? pageDays[notePage++] || null : null;
    const ofDay = (id: string) => byId.get(id)?.dayKey === pageDay;
    const carry = s.carried
      ? [...prevFresh].reverse().find((id) =>
        suits(s.type, id) && (!pageDay || ofDay(id))
      ) ??
        [...prevFresh].reverse().find((id) => suits(s.type, id)) ??
        null
      : null;
    const need = Math.max(0, s.count - (carry ? 1 : 0));
    const pool = c ? c.photos : photos;
    const waterIds = new Set(c ? c.water : water);
    const eveningIds = new Set(c ? c.evening : evening);
    const mine = plan.filter((x) => x.chapter === s.chapter);
    const reserved = new Set<string>([
      ...(mine.some((x) => x.type === "water") ? waterIds : []),
      ...(mine.some((x) => x.type === "night") ? eveningIds : []),
    ]);
    const generic = pool.filter((p) => !reserved.has(p.id));
    let fresh: string[] = [];
    if (s.type === "finale" || s.type === "ending" || s.type === "quest") {
      fresh = [];
    } else if (s.type === "opening") fresh = takeFrom(photos, need, byTime);
    else if (s.type === "water") {
      fresh = takeFrom(pool.filter((p) => waterIds.has(p.id)), need, byTime);
    } else if (s.type === "night") {
      fresh = takeFrom(pool.filter((p) => eveningIds.has(p.id)), need, byTime);
    } else {
      const order = s.type === "hero" ? byQuality : byTime;
      fresh = takeFrom(generic, need, order);
      // The chapter's generic photos ran out: take what is left of it.
      if (fresh.length < need) {
        fresh.push(...takeFrom(pool, need - fresh.length, order));
      }
    }
    // The scene before a note page shows a photo of the page's day when
    // its chapter has one left (#569): its last fresh photo makes way.
    const before = plan[i + 1]?.carried ? nextPageDay(i) : null;
    if (
      before && fresh.length > 0 &&
      !fresh.some((id) => byId.get(id)?.dayKey === before) &&
      s.type !== "water" && s.type !== "night" && s.type !== "opening"
    ) {
      const swap = takeFrom(
        (c ? c.photos : photos).filter((p) =>
          p.dayKey === before && !reserved.has(p.id)
        ),
        1,
        byTime,
      )[0];
      if (swap) {
        used.delete(fresh[fresh.length - 1]);
        fresh[fresh.length - 1] = swap;
      }
    }
    const ids = carry ? [carry, ...fresh] : fresh;
    const first = byId.get(fresh[0] ?? ids[0] ?? "");
    scenes.push({
      type: s.type,
      chapter: s.chapter,
      photo_ids: ids,
      carry_in: carry,
      beats: beats[i],
      balloon: BALLOON_SCENES.has(s.type),
      balloon_carry: s.type === "ending",
      transition_in: null,
      day: c ? c.days[0] : first?.day ?? 1,
      hours: ids.map((id) => hourOf(byId.get(id)?.t ?? 13 * 60)),
    });
    prevFresh = s.type === "finale" ? [] : fresh;
  });

  // The finale's ring: the carried photo first, then photos no scene
  // showed (best first), then the best shown ones.
  const fin = scenes.find((s) => s.type === "finale");
  if (fin) {
    const count = plan[scenes.indexOf(fin)].count;
    const ring: string[] = fin.carry_in ? [fin.carry_in] : [];
    const unshown = photos.filter((p) => !used.has(p.id)).sort(byQuality);
    for (const p of unshown) if (ring.length < count) ring.push(p.id);
    const shownBest = photos.filter((p) =>
      used.has(p.id) && !ring.includes(p.id)
    ).sort(byQuality);
    for (const p of shownBest) if (ring.length < count) ring.push(p.id);
    for (let k = 0; ring.length < count && photos.length; k++) {
      ring.push(photos[k % photos.length].id);
    }
    fin.photo_ids = ring;
    fin.hours = ring.map((id) => hourOf(byId.get(id)?.t ?? 13 * 60));
  }

  // Transitions at each cut (engine: a montage is entered by a flash, water
  // by the splash ripple, else leak and flare alternate; never the same one
  // twice in a row).
  let prev: SkTransition | null = null;
  let alternate: SkTransition = "leak";
  scenes.forEach((s, i) => {
    if (i === 0) return;
    let t: SkTransition;
    if (s.type === "montage") t = "flash";
    else if (s.type === "water") t = "splash";
    else {
      t = alternate;
      alternate = alternate === "leak" ? "flare" : "leak";
    }
    if (t === prev) {
      t = t === "leak" ? "flare" : t === "flare" ? "leak" : t;
    }
    s.transition_in = t;
    prev = t;
  });

  const shown = new Set(scenes.flatMap((s) => s.photo_ids));
  const seconds = beatsToSeconds(scenes.reduce((a, s) => a + s.beats, 0));
  const fresh = scenes.reduce(
    (a, s) =>
      s.type === "finale" ? a : a + s.photo_ids.length - (s.carry_in ? 1 : 0),
    0,
  );
  const out: SkChapterOut[] = chapters.map((c) => ({
    keys: c.keys,
    days: c.days,
    part: c.part,
    photo_ids: c.photos.map((p) => p.id),
  }));
  const checks = skChecks(scenes, n, shown, seconds, fresh, out, byId);
  return {
    base,
    scenes,
    chapters: out,
    water,
    evening,
    fresh,
    shown,
    seconds,
    limit_seconds: SK_MAX_SECONDS,
    repeats: Math.max(0, out.length - 1),
    features,
    checks,
    note_pages: tried.notePages,
  };
}

export interface SkChapterOut {
  keys: string[];
  days: number[];
  // A later part of the chapter before's day.
  part: boolean;
  // Its film photos, in time order (for its part of the day, #561).
  photo_ids: string[];
}

// The rule checks of a cut (Plan inspector).
export function skChecks(
  scenes: readonly SkScene[],
  n: number,
  shown: ReadonlySet<string>,
  seconds: number,
  _fresh: number,
  chapters: readonly SkChapterOut[] = [],
  byId: ReadonlyMap<string, FsPhoto> = new Map(),
): SkCut["checks"] {
  const types = scenes.map((s) => s.type);
  const out: SkCut["checks"] = [];
  const add = (rule: string, ok: boolean, note?: string) =>
    out.push(note === undefined ? { rule, ok } : { rule, ok, note });
  // The film follows the trip's days (#562).
  add(
    "chapters in day order",
    chapters.every((c, i) =>
      i === 0 || c.days[0] > chapters[i - 1].days.at(-1)! ||
      (c.part && c.days.join() === chapters[i - 1].days.join())
    ),
    chapters.map((c) => label(c.days)).join(", "),
  );
  const pages = chapters.map((_, i) =>
    scenes.filter((s) =>
      s.chapter === i && (s.type === "day" || s.type === "route")
    ).length
  );
  add(
    "one day page per chapter",
    pages.every((x) => x === 1),
    pages.some((x) => x !== 1) ? pages.join(" ") : undefined,
  );
  const strays = scenes.flatMap((s, i) =>
    s.chapter === null
      ? []
      : s.photo_ids.filter((id) =>
        !chapters[s.chapter!]?.keys.includes(byId.get(id)?.dayKey ?? "")
      ).map((id) => `${i + 1} ${s.type}: ${id}`)
  );
  add(
    "every scene shows its chapter's days, carries too",
    strays.length === 0,
    strays.length ? strays.slice(0, 4).join("; ") : undefined,
  );
  add(
    "no scene type twice in a row",
    types.every((t, i) => i === 0 || t !== types[i - 1]),
  );
  const twice = [...new Set(types)].filter((t) =>
    !SK_REPEATABLE.has(t) &&
    types.filter((x) => x === t).length > (t === "note" ? SK_MAX_NOTE_PAGES : 1)
  );
  add(
    "each scene type once (day pages aside, up to 2 note pages)",
    twice.length === 0,
    twice.length ? twice.join(", ") : undefined,
  );
  const notes = types.flatMap((t, i) => t === "note" ? [i] : []);
  add(
    "note pages at least 3 scenes apart",
    notes.every((at, k) =>
      k === 0 || at - notes[k - 1] - 1 >= SK_NOTE_PAGE_GAP
    ),
    `${notes.length} note page(s)`,
  );
  const reveals = types.filter((t) => SK_REVEALS.has(t)).length;
  add(
    "at most 3 reveals, never adjacent",
    reveals <= SK_MAX_REVEALS &&
      types.every((t, i) =>
        i === 0 || !(SK_REVEALS.has(t) && SK_REVEALS.has(types[i - 1]))
      ),
    `${reveals} reveals`,
  );
  const bands = scenes.map((s) => bandOf(s.photo_ids.length)).filter((b) =>
    b !== "none"
  );
  add(
    "photo bands alternate",
    bands.every((b, i) => i === 0 || b !== bands[i - 1]),
    bands.join(" "),
  );
  // A cut into a later chapter's day page never carries (#562: no photo
  // crosses chapters), so only the cuts that may carry count.
  const cuts = scenes.filter((s, i) =>
    i > 0 &&
    !((s.type === "day" || s.type === "route") && (s.chapter ?? 0) > 0)
  ).length;
  const carried = scenes.filter((s) => s.carry_in).length +
    scenes.filter((s) => s.balloon_carry).length;
  add(
    "at least half the cuts carried (chapter openers aside)",
    carried * 2 >= cuts,
    `${carried} of ${cuts}`,
  );
  const carriedIds = scenes.map((s) => s.carry_in).filter((x) => x);
  add(
    "a photo crosses at most one cut",
    new Set(carriedIds).size === carriedIds.length,
  );
  add(
    "balloon in at least 5 scenes",
    scenes.filter((s) => s.balloon).length >= SK_MIN_BALLOON_SCENES,
    `${scenes.filter((s) => s.balloon).length} scenes`,
  );
  const need = n < SK_ALL_SHOWN_BELOW ? n : Math.ceil(n * config.minShownShare);
  add(
    n < SK_ALL_SHOWN_BELOW ? "every photo shown" : "at least 70 % shown",
    shown.size >= need,
    `${shown.size} / ${n}`,
  );
  add(
    "length within 42–75 s",
    seconds <= SK_MAX_SECONDS + 1e-9 &&
      (seconds >= SK_FLOOR_SECONDS - 1e-9),
    `${seconds.toFixed(1)} s`,
  );
  const tr = scenes.map((s) => s.transition_in).filter((t) => t);
  add(
    "no transition twice in a row",
    tr.every((t, i) => i === 0 || t !== tr[i - 1]),
  );
  return out;
}
