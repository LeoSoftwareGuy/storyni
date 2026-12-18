// The Golden Vows film (#458): code's album (gv_skeleton.ts) with the
// words picked for its slots (gv_slots.ts), as content.golden_vows — the
// shape the app has read since #346.
//
// Length: the app plays the album toward content.film_seconds by how long
// its pages lie open (GoldenVowsTimeline.forStory, 0.7–1.8×). Past the
// longest film (75 s) even at its quickest, the album gives way in this
// order (#458): a main page's note line → a shorter clause of the same
// note → no note; the carousel; the packing card; main pages down to 2
// (uncaptioned, not Always, weakest first); then the app shortens the
// chapter pages, never below their title's reading time (GvFit). Second
// pages of prints go first, before the user's words (#460).
// Never a chapter, the title page, the heart or a caption. The album's
// limit is 75 s, and about 4 s a film photo below (#460: a small album
// plays quick) — for that one only pages without the user's words go
// (second pages, the carousel, the packing card, main pages without a
// note); notes are shortened or dropped only past 75 s.

import type { TripData } from "./gather.ts";
import { inclusiveDayCount } from "./assemble.ts";
import { decorativePhotos } from "./decorative.ts";
import { readingSeconds } from "./film_length.ts";
import type { WrapUpLanguage } from "./language.ts";
import { WRAP_UP_LIMITS } from "./wrap_up_limits.ts";
import { namesOf, placeTitlesFor, type SlotPicks } from "./film_slots.ts";
import {
  type GoldenVowsContent,
  GV_VERSION,
  gvPhotos,
  MAX_GV_CAROUSEL,
  MAX_GV_HEART,
  MIN_GV_CAROUSEL,
  MIN_GV_HEROES,
  packingOf,
} from "./golden_vows.ts";
import {
  buildGvSkeleton,
  type GvOccasionTrigger,
  type GvSkeleton,
} from "./gv_skeleton.ts";
import {
  buildGvSlots,
  gvChapterLine,
  gvDayTitle,
  gvLanguage,
  type GvSlot,
  type GvSlotResult,
  gvUnlistedNotes,
  gvWordGuard,
  resolveGvSlots,
} from "./gv_slots.ts";
import { sameLine } from "./neon_night.ts";

// The album's clock (golden_vows_timeline.dart): the scenes every album
// plays, and each page's dwell + turn.
const GV_TURN = 1.25;
const GV_FIXED = 5.4 + 1.0 + GV_TURN + 7.6 + 1.0 + 9.05;
const GV_PACKING = 6.5;
const GV_HERO_DWELL = 3.0;
const GV_CHAPTER_DWELL = 3.4;
const GV_CAROUSEL_DWELL = 6.0;
// How far the app shrinks the pages' dwell for a short film.
export const GV_MIN_DWELL_SCALE = 0.7;
// How far under the longest film the estimate keeps the album (#454's
// margin): the phone lays notes out with its own fonts.
export const GV_ESTIMATE_MARGIN_SECONDS = 1;

// The album's length at [scale] (golden_vows_timeline.dart): a main
// page lies open its dwell or as long as its note needs.
export function gvSecondsAt(content: GoldenVowsContent, scale: number): number {
  const hero = (note: string | null) =>
    Math.max(
      GV_HERO_DWELL * scale,
      note?.trim() ? readingSeconds(note) - GV_TURN : 0,
    ) + GV_TURN;
  // A page of prints: its dwell, or as long as its title and line need
  // (#460).
  const page = (title: string, note: string | null | undefined) =>
    Math.max(
      GV_CHAPTER_DWELL * scale,
      readingSeconds(title) - GV_TURN,
      note?.trim() ? readingSeconds(note) - GV_TURN : 0,
    ) + GV_TURN;
  return GV_FIXED + (content.packing?.items.length ? GV_PACKING : 0) +
    content.heroes.reduce((s, h) => s + hero(h.note), 0) +
    content.chapters.reduce(
      (s, c) =>
        s +
        (c.pages?.length
          ? c.pages.reduce((t, pg) => t + page(c.title, pg.note), 0)
          : page(c.title, null)),
      0,
    ) +
    (content.carousel ? GV_CAROUSEL_DWELL * scale + GV_TURN : 0);
}

// The album's longest (#460): 75 s, and about 4 s a film photo below.
export const GV_SECONDS_PER_PHOTO = 4;
export function gvLimitSeconds(photos: number): number {
  return Math.min(
    WRAP_UP_LIMITS.longestFilmSeconds,
    GV_SECONDS_PER_PHOTO * photos,
  );
}

// As short as the app can play it.
export const gvShortestSeconds = (content: GoldenVowsContent) =>
  gvSecondsAt(content, GV_MIN_DWELL_SCALE);

// One slot as the Plan inspector shows it (#458, Neon's NnSlotReport).
export interface GvSlotReport {
  slot: string;
  candidates: { id: string; text: string; score: number }[];
  pick: { ids: string[]; free_title: string | null } | null;
  chosen: { id: string; text: string }[];
  source: GvSlotResult["source"];
  reason: string;
}

export interface GoldenVowsFilm {
  content: GoldenVowsContent;
  skeleton: GvSkeleton;
  slots: GvSlot[];
  report: GvSlotReport[];
  // What the album gave up for its length, in order.
  trims: string[];
  // "N / M photos shown" on pages (the heart holds them all).
  shown: { pages: number; photos: number };
  // Notes on no main page's list, and why.
  unlisted: { note_id: string; text: string; reason: string }[];
  trigger: GvOccasionTrigger | null;
}

export interface GvFilmOptions {
  heroScores?: Readonly<Record<string, number>>;
  orientations?: Readonly<Record<string, string>>;
  // Photo summaries (photo_analysis): what can show a wedding.
  summaries?: ReadonlyMap<string, string>;
  language?: WrapUpLanguage;
}

// The Golden Vows film of [tripData] with [picks] (null: code picks every
// slot).
export function goldenVowsFilm(
  tripData: TripData,
  picks: SlotPicks | null,
  options: GvFilmOptions = {},
): GoldenVowsFilm {
  const heroScores = options.heroScores ?? {};
  const skeleton = buildGvSkeleton(
    tripData,
    heroScores,
    options.orientations ?? {},
    options.summaries ?? new Map(),
  );
  const appLanguage = options.language ?? "en";
  const language = gvLanguage(tripData, appLanguage);
  const slots = buildGvSlots(tripData, skeleton, appLanguage);
  const utcOffset = tripData.utc_offset_minutes ?? 0;
  const resolved = resolveGvSlots(slots, picks, {
    language,
    names: namesOf(tripData),
    dayTitle: (i) => gvDayTitle(tripData, skeleton, i, language),
    placeTitles: placeTitlesFor(skeleton.chapters),
    shown: [tripData.trip.name, tripData.trip.destination ?? ""],
    guard: gvWordGuard(tripData, options.summaries ?? new Map()),
  });
  const text = (slot: string) => resolved.get(slot)?.chosen[0]?.text ?? null;
  const byId = new Map(tripData.photos.map((p) => [p.id, p]));

  // Every page's place in the play order (#460).
  const orderOf = new Map(
    skeleton.sequence.map((p, k) => [
      p.kind === "main" ? `main:${p.main}` : `ch:${p.chapter}:${p.page}`,
      k,
    ]),
  );
  const heroes = skeleton.mains.map((m, k) => {
    const photo = byId.get(m.photo_id)!;
    const captioned = !!photo.caption?.trim();
    return {
      photo_id: photo.id,
      label: text(`main${k + 1}.label`) ?? "",
      // A captioned page shows its caption, never the time (#458).
      taken_at: captioned ? null : photo.taken_at,
      note: text(`main${k + 1}.note`),
      order: orderOf.get(`main:${k}`)!,
    };
  });
  const chapters = skeleton.chapters.map((c, i) => ({
    title: text(`ch${i + 1}.title`) ??
      gvDayTitle(tripData, skeleton, i, language),
    line: gvChapterLine(c.photos, i, language, utcOffset),
    photo_ids: [...c.prints],
    layout: c.layout,
    pages: c.pages.map((pg, k) => ({
      photo_ids: [...pg.prints],
      layout: pg.layout,
      order: orderOf.get(`ch:${i}:${k}`)!,
      note: text(`ch${i + 1}.p${k + 1}.note`),
    })),
  }));
  const carouselTitle = text("carousel.title");
  const { start_date, end_date } = tripData.trip;
  const photos = gvPhotos(tripData);
  let content: GoldenVowsContent = {
    gv_version: GV_VERSION,
    occasion: skeleton.occasion,
    occasion_line: text("occasion") ?? "",
    names: tripData.trip.name,
    start_date,
    end_date,
    day_count: inclusiveDayCount(start_date, end_date) ?? 1,
    place: tripData.trip.destination?.trim() || null,
    packing: packingOf(tripData),
    heroes,
    chapters,
    carousel: skeleton.carousel.length > 0 && carouselTitle
      ? {
        title: carouselTitle,
        line: carouselLine(carouselTitle, language),
        photo_ids: [...skeleton.carousel],
      }
      : null,
    // Every photo of the film forms the heart, shown ones too (#434).
    heart_photo_ids: decorativePhotos(photos, new Set(), MAX_GV_HEART)
      .map((p) => p.id),
    moment_count: photos.length,
    end_line: text("finale") ?? "",
  };

  // A carousel of [ids] (#460: what a second page of prints gave up).
  const carouselOf = (ids: string[]) =>
    carouselTitle
      ? {
        title: carouselTitle,
        line: carouselLine(carouselTitle, language),
        photo_ids: ids,
      }
      : null;
  const fitted = fitToLongest(
    content,
    skeleton,
    slots,
    tripData,
    heroScores,
    carouselOf,
  );
  content = fitted.content;
  topUpFeatured(
    content,
    photos,
    carouselOf,
    fitted.trims,
    heroScores,
    tripData,
  );
  renumberPages(content);
  const shownIds = new Set([
    ...content.heroes.map((h) => h.photo_id),
    ...content.chapters.flatMap((c) => c.photo_ids),
    ...(content.carousel?.photo_ids ?? []),
  ]);
  return {
    content,
    skeleton,
    slots,
    report: slots.map((s) => {
      const r = resolved.get(s.slot)!;
      const pick = s.fixed ? undefined : picks?.[s.slot];
      // A trimmed note shows what plays now.
      const played = fitted.notes.get(s.slot);
      return {
        slot: s.slot,
        candidates: s.candidates.map((c) => ({
          id: c.id,
          text: c.text,
          score: c.score,
        })),
        pick: pick
          ? { ids: pick.ids, free_title: pick.free_title ?? null }
          : null,
        chosen: played === undefined
          ? r.chosen.map((c) => ({ id: c.id, text: c.text }))
          : played
          ? [{ id: played.id, text: played.text }]
          : [],
        source: r.source,
        reason: played === undefined
          ? r.reason
          : `${r.reason}; for length: ${
            played ? "a shorter clause" : "no note"
          }`,
      };
    }),
    trims: fitted.trims,
    shown: { pages: shownIds.size, photos: photos.length },
    unlisted: gvUnlistedNotes(tripData, skeleton, slots),
    trigger: skeleton.trigger,
  };
}

// The carousel's eyebrow: a neutral line, never its title.
function carouselLine(title: string, language: "ru" | "en"): string {
  const lines = language === "ru"
    ? ["Каждый момент", "Ещё немного нас"]
    : ["Every little moment", "A little more of us"];
  return lines.find((l) => !sameLine(l, title)) ?? lines[1];
}

// [content] held to the longest film at its quickest (#458's order).
function fitToLongest(
  start: GoldenVowsContent,
  skeleton: GvSkeleton,
  slots: readonly GvSlot[],
  tripData: TripData,
  heroScores: Readonly<Record<string, number>>,
  carouselOf: (ids: string[]) => GoldenVowsContent["carousel"],
): {
  content: GoldenVowsContent;
  trims: string[];
  // main slot → the note now played (null: none), for trimmed notes.
  notes: Map<string, { id: string; text: string } | null>;
} {
  // Never past 75 s, nor past ~4 s a film photo (#460: a small album
  // plays quick); only the 75 s limit takes the user's words.
  const longest = WRAP_UP_LIMITS.longestFilmSeconds -
    GV_ESTIMATE_MARGIN_SECONDS;
  let limit = gvLimitSeconds(gvPhotos(tripData).length) -
    GV_ESTIMATE_MARGIN_SECONDS;
  const content = structuredClone(start);
  const trims: string[] = [];
  const notes = new Map<string, { id: string; text: string } | null>();
  const fits = () => gvShortestSeconds(content) <= limit;
  const byId = new Map(tripData.photos.map((p) => [p.id, p]));
  const captioned = (id: string) => !!byId.get(id)?.caption?.trim();
  const slotOf = new Map(slots.map((s) => [s.slot, s]));
  const mainSlot = (photoId: string) =>
    `main${skeleton.mains.findIndex((m) => m.photo_id === photoId) + 1}.note`;
  // Uncaptioned notes, longest first.
  const trimmable = () =>
    content.heroes.filter((h) => h.note && !captioned(h.photo_id))
      .sort((a, b) => [...b.note!].length - [...a.note!].length);

  // 0. Second pages of prints (#460), the latest chapter first — those
  // without a line first; one with a line only past 75 s. Their chapter
  // keeps its first page; their photos go on the carousel, which shows up
  // to 12 on one page.
  const freed: string[] = [];
  for (const withLine of [false, true]) {
    for (const chapter of [...content.chapters].reverse()) {
      if (fits() || (withLine && gvShortestSeconds(content) <= longest)) break;
      const pages = chapter.pages ?? [];
      if (pages.length < 2 || !!pages[1].note !== withLine) continue;
      chapter.pages = pages.slice(0, 1);
      chapter.photo_ids = [...pages[0].photo_ids];
      freed.push(...pages.slice(1).flatMap((pg) => pg.photo_ids));
      trims.push(`${chapter.title}: one page of prints`);
    }
  }
  if (freed.length > 0) {
    const at = new Map(gvPhotos(tripData).map((p, k) => [p.id, k]));
    const pool = [
      ...new Set([...(content.carousel?.photo_ids ?? []), ...freed]),
    ]
      .sort((a, b) => (at.get(a) ?? 0) - (at.get(b) ?? 0))
      .slice(0, MAX_GV_CAROUSEL);
    const carousel = pool.length >= MIN_GV_CAROUSEL ? carouselOf(pool) : null;
    if (carousel) {
      content.carousel = carousel;
      trims.push(`their ${freed.length} prints on the carousel`);
    }
  }
  // 1. Past 75 s only: note lines → a shorter clause of the same note.
  const shortLimit = limit;
  limit = longest;
  for (const hero of trimmable()) {
    if (fits()) break;
    const slot = slotOf.get(mainSlot(hero.photo_id));
    const now = slot?.candidates.find((c) => c.text === hero.note);
    // Never words the album already shows (#454: no words twice).
    const shown = [
      content.occasion_line,
      content.end_line,
      ...content.heroes.flatMap((h) => [h.label, h.note ?? ""]),
      ...content.chapters.map((c) => c.title),
    ];
    // … nor a label's words inside it (#460).
    const labels = content.heroes.map((h) => h.label.toLowerCase())
      .filter(Boolean);
    const shorter = slot?.candidates.filter((c) =>
      c.note_id === now?.note_id &&
      [...c.text].length < [...hero.note!].length &&
      !shown.some((t) => sameLine(t, c.text)) &&
      !labels.some((l) => c.text.toLowerCase().includes(l))
    ).sort((a, b) => b.score - a.score)[0];
    if (!slot || !shorter) continue;
    trims.push(`${slot.slot}: a shorter clause of its note`);
    hero.note = shorter.text;
    notes.set(slot.slot, { id: shorter.id, text: shorter.text });
  }
  // 2. … then no note.
  for (const hero of trimmable()) {
    if (fits()) break;
    const slot = mainSlot(hero.photo_id);
    trims.push(`${slot}: no note`);
    hero.note = null;
    notes.set(slot, null);
  }
  // 3. The carousel; 4. the packing card.
  limit = shortLimit;
  if (!fits() && content.carousel) {
    content.carousel = null;
    trims.push("no carousel");
  }
  if (!fits() && content.packing) {
    content.packing = null;
    trims.push("no packing card");
  }
  // 5. Main pages down to 2: uncaptioned, not Always, weakest first —
  // one with a note only past 75 s.
  const droppable = content.heroes.filter((h) => !captioned(h.photo_id))
    .sort((a, b) =>
      Number(byId.get(a.photo_id)?.use_in_wrap_up === true) -
        Number(byId.get(b.photo_id)?.use_in_wrap_up === true) ||
      (heroScores[a.photo_id] ?? 0) - (heroScores[b.photo_id] ?? 0)
    );
  for (const hero of droppable) {
    if (fits() || content.heroes.length <= MIN_GV_HEROES) break;
    if (hero.note && gvShortestSeconds(content) <= longest) continue;
    content.heroes = content.heroes.filter((h) => h !== hero);
    trims.push(`${mainSlot(hero.photo_id).replace(".note", "")}: left out`);
  }
  // 6. The app shortens the chapter pages (GvFit).
  if (!fits()) trims.push("chapter pages shortened in the app");
  return { content, trims, notes };
}

// Featured coverage (#565): at least min(photos, 20) photos on a page that
// shows them big. The photos no page features go on the carousel (up to 12,
// two rows of big prints), the cheapest time per photo; when the film is
// then too long, the packing card, then the weakest main pages (down to 2)
// give way. Never enlarges the heart's tiles. When it can't be reached
// within the time, the film stays as it was.
function topUpFeatured(
  content: GoldenVowsContent,
  photos: readonly { id: string }[],
  carouselOf: (ids: string[]) => GoldenVowsContent["carousel"],
  trims: string[],
  heroScores: Readonly<Record<string, number>>,
  tripData: TripData,
) {
  const want = Math.min(photos.length, 20);
  const featured = () =>
    new Set([
      ...content.heroes.map((h) => h.photo_id),
      ...content.chapters.flatMap((c) => c.photo_ids),
      ...(content.carousel?.photo_ids ?? []),
    ]);
  const have = featured();
  if (have.size >= want) return;
  const at = new Map(photos.map((p, k) => [p.id, k]));
  const byId = new Map(tripData.photos.map((p) => [p.id, p]));
  const always = (id: string) => byId.get(id)?.use_in_wrap_up === true;
  const need = want - have.size;
  const current = content.carousel?.photo_ids ?? [];
  const room = MAX_GV_CAROUSEL - current.length;
  const add = photos.map((p) => p.id).filter((id) => !have.has(id))
    .sort((a, b) =>
      Number(always(b)) - Number(always(a)) || at.get(a)! - at.get(b)!
    )
    .slice(0, Math.min(room, need));
  if (add.length < need) return;
  const carousel = carouselOf(
    [...current, ...add].sort((a, b) => at.get(a)! - at.get(b)!),
  );
  if (!carousel) return;
  const before = structuredClone(content);
  content.carousel = carousel;
  // The ~4 s a photo of a small album (#460) gives way, the 75 s never.
  const limit = WRAP_UP_LIMITS.longestFilmSeconds - GV_ESTIMATE_MARGIN_SECONDS;
  const fits = () => gvShortestSeconds(content) <= limit;
  const mine = [`featured top-up: ${add.length} photos on the carousel`];
  if (!fits() && content.packing) {
    content.packing = null;
    mine.push("no packing card");
  }
  const droppable = content.heroes
    .filter((h) => !byId.get(h.photo_id)?.caption?.trim())
    .sort((a, b) =>
      Number(always(a.photo_id)) - Number(always(b.photo_id)) ||
      (heroScores[a.photo_id] ?? 0) - (heroScores[b.photo_id] ?? 0)
    );
  for (const hero of droppable) {
    if (fits() || content.heroes.length <= MIN_GV_HEROES) break;
    content.heroes = content.heroes.filter((h) => h !== hero);
    mine.push("a main page left out");
  }
  if (!fits() || featured().size < want) {
    Object.assign(content, before);
    return;
  }
  trims.push(...mine);
}

// Pages left after the trims play 0, 1, 2, … in their order (#460).
function renumberPages(content: GoldenVowsContent) {
  const pages: { order?: number }[] = [
    ...content.heroes,
    ...content.chapters.flatMap((c) => c.pages ?? []),
  ];
  pages.sort((a, b) => (a.order ?? 0) - (b.order ?? 0))
    .forEach((p, k) => p.order = k);
}
