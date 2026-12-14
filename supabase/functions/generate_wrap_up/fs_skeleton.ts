// First Snow cut by code (#508, the pattern of Field Notes' #495): the
// film's chapters, moments and scene types, decided before the director
// runs — it only picks the words (fs_slots.ts). A port of the planner in
// the design's engine.js (`plan` / `build`, FIRST_SNOW_SPEC.md §6), which
// is the source of truth for every number here, with the app's rules on
// top (where they disagree, the shared rules win):
//
// - Days are the Journal days of the film's photos (#468), never days
//   recomputed from times. Chapters are 1–4 of them in a row (the
//   planner tries every grouping, fs_film.ts keeps the best). A memory
//   whose photos are all on one day splits at its long breaks (≥ 2 h,
//   each part keeping FS_MIN_PART_PHOTOS, the longest first) — the
//   engine's "chapter titles' time ranges", which the user never writes.
// - Quality (0–1) is the photo analysis's hero score: (score − 1) / 4
//   (0.5 without one), as Field Notes' `photo_scores`.
// - A photo's place is the user's: its place text, else the memory's
//   picked place near its GPS (Field Notes' rules, placesOf); 2+ distinct
//   places make the footprints transition.
// - Scene choice is the engine's candidate list, then variety first
//   (scene_variety.ts, #503) among those passing the rules; the frosted
//   window and the note page are one family.
// - The note page's photo stands alone as its own moment: the photo the
//   strongest line belongs to (fs_film.ts resolves the `note` slot first).
//
// Lines, the length fit, the stretch and the rule checks are fs_film.ts's.

import type { TripData } from "./gather.ts";
import { localMs } from "./time_zones.ts";
import { tripLogicalDays } from "./logical_day.ts";
import { sortPhotosChronologically } from "./assemble.ts";
import { timeOf } from "./neon_night.ts";
import { noteAnchors, photoRank } from "./film_slots.ts";
import { dayNumberOf } from "./sky_story.ts";
import { placesOf } from "./fn_skeleton.ts";
import { pickVaried } from "./scene_variety.ts";

type Photo = TripData["photos"][number];

export type FsSceneType =
  | "opening"
  | "list"
  | "snowday"
  | "footprints"
  | "hero"
  | "frozen"
  | "pair"
  | "scattered"
  | "icicle"
  | "strip"
  | "window"
  | "warm"
  | "note"
  | "finale"
  | "ending";

export type FsMomentType =
  | "hero"
  | "frozen"
  | "pair"
  | "scattered"
  | "icicle"
  | "strip"
  | "window"
  | "warm";

export type FsTod = "dawn" | "noon" | "dusk" | "night";

// The reveals (spec §6.5): at most FS_MAX_REVEALS a film, never back to
// back.
export const FS_REVEALS: ReadonlySet<FsSceneType> = new Set([
  "hero",
  "frozen",
  "pair",
]);
export const FS_MAX_REVEALS = 3;

// Each photo scene's fewest and most photos (engine.js CAP).
export const FS_CAP: Readonly<Record<string, readonly [number, number]>> = {
  hero: [1, 1],
  frozen: [1, 1],
  pair: [2, 2],
  scattered: [4, 6],
  icicle: [3, 5],
  strip: [3, 15],
  window: [2, 6],
  warm: [2, 4],
  note: [1, 1],
};

// A single photo is a hero from this quality (spec §6.4).
export const FS_HERO_QUALITY = 0.85;
// A photo without an analysis.
export const FS_DEFAULT_QUALITY = 0.5;
// From this local time (hours) a moment is an evening one: warm evening.
export const FS_EVENING_HOUR = 17.5;
// A gap longer than this, or a moment longer than FS_MOMENT_SPAN, starts a
// new moment (minutes, spec §6.2).
export const FS_MOMENT_GAP = 45;
export const FS_MOMENT_SPAN = 75;
// A lone evening photo is no single (#512): it joins a neighbouring
// evening moment up to this many minutes away when together they make a
// warm evening (FS_CAP.warm) — the 18:30 sauna and the 19:30 cabin.
export const FS_EVENING_GAP = 120;
// Icicle line or film strip for a moment within this many minutes.
export const FS_QUICK_SPAN = 15;
// One moment per this many beats of the film's budget (spec §6.3).
export const FS_BEATS_PER_MOMENT = 7.6;
// Strong singles protected from merging so the reveals survive.
export const FS_PROTECTED_SINGLES = 3;
// Films below this many photos show every photo in a scene, bigger ones at
// least FS_MIN_SHOWN of them (spec §6.6); the finale holds every one.
export const FS_ALL_SHOWN_BELOW = 30;
export const FS_MIN_SHOWN = 0.7;
// A one-day memory's parts: a break this long (minutes), each part keeping
// this many photos, at most this many parts.
export const FS_PART_BREAK_MINUTES = 120;
export const FS_MIN_PART_PHOTOS = 4;
export const FS_MAX_PARTS = 3;
// The list writes at most this many quests (the timed ones first): the
// list is 3 + 1.5 beats a quest, and the film's budget is 75 s.
export const FS_MAX_QUESTS = 8;
// Neighbouring photo days per chapter the planner tries (spec §6.1); a
// long memory also tries chapters of ⌈days / FS_MAX_CHAPTERS⌉.
export const FS_MAX_CHAPTERS = 5;

// A scene's base length in beats (engine.js BEATS); [short]: the short day
// transitions.
export function fsBaseBeats(
  type: FsSceneType,
  photos: number,
  quests: number,
  short: boolean,
): number {
  switch (type) {
    case "opening":
      return 8;
    case "list":
      return 3 + 1.5 * quests;
    case "snowday":
      return short ? 3 : 4;
    case "footprints":
      return short ? 4 : 5;
    case "hero":
      return 7;
    case "frozen":
      return 6;
    case "pair":
      return 7;
    case "scattered":
      return 3 + photos;
    case "icicle":
      return 2.5 + 1.25 * photos;
    case "strip":
      // v2 motion (#544): the film advances one frame per step — 0.5 b
      // from 5 photos, 0.75 b for 3–4 (the design's 0.75 b up to 8 was
      // changed by Leo) — after 2 b in and 5 empty frames out:
      // 2 + (n + 5) · step.
      return 2 + (photos + 5) * (photos >= 5 ? 0.5 : 0.75);
    case "window":
      return 2.5 + 1.25 * photos;
    case "warm":
      return 3 + 1.4 * photos;
    case "note":
      return 7;
    case "finale":
      return 9;
    case "ending":
      return 7;
  }
}

// The beat a scene's line appears on (engine.js LINE_AT); scenes without
// one hold no line.
export const FS_LINE_AT: Partial<Record<FsSceneType, number>> = {
  hero: 4.5,
  frozen: 3.8,
  pair: 4.4,
  scattered: 5,
  icicle: 2,
  strip: 2,
  window: 1.6,
  note: 1.6,
  warm: 1.8,
};

export interface FsPhoto {
  photo: Photo;
  id: string;
  // Local minutes since the epoch (the photo's place clock, #461): its
  // time of day is t mod 1440.
  t: number;
  // Its Journal day and its number (1 = the memory's first day).
  dayKey: string;
  day: number;
  // 0–1 (spec: `q`).
  q: number;
  caption: string | null;
  // The user's name for where it was, or null.
  place: string | null;
  // Always → captioned → with a note → hero score (photoRank).
  rank: number;
}

export interface FsChapter {
  // Its day numbers (one, or 2–4 in a row) — a part of a one-day memory
  // has its day's number.
  days: number[];
  dayKeys: string[];
  // A part of a one-day memory, 1-based; null for day chapters.
  part: number | null;
  photos: FsPhoto[];
}

export interface FsScene {
  type: FsSceneType;
  // Its chapter (0-based), or null (opening, list, finale, ending).
  chapter: number | null;
  photos: FsPhoto[];
  // Pair: the photo frozen in ice (the higher quality).
  frozenIdx?: number;
  // Footprints: the previous place, then the chapter's (up to 4 in all;
  // the first null on the first chapter).
  places?: (string | null)[];
  // Snowfall: the sky (the chapter's first photo's time).
  tod?: FsTod;
  // Which types fitted its photos and why this one (#503, inspector).
  why?: string;
  // A film-strip montage of photos no other scene took (coverage).
  montage?: boolean;
}

export interface FsCut {
  group: number;
  short: boolean;
  chapters: FsChapter[];
  scenes: FsScene[];
  // Photos trimmed from their moment (spec §6.5): coverage takes them.
  overflow: FsPhoto[];
  showTransitions: boolean;
  multiPlace: boolean;
}

export interface FsBase {
  // Every film photo, in time order (the finale's).
  photos: FsPhoto[];
  // The memory's distinct places (placesOf): 2+ = footprints.
  places: number;
  variant: "footprints" | "snowfall";
  // Why footprints or snowfall (Plan inspector).
  variant_reason: string;
  // Its photo days in order, and whether there is more than one.
  dayKeys: string[];
  multiDay: boolean;
  // The quests the list writes (at most FS_MAX_QUESTS), else none.
  quests: number;
  byId: Map<string, FsPhoto>;
  // The photos a note belongs to (noteAnchors): trims keep them first.
  noted: Set<string>;
}

export interface FsBaseOptions {
  heroScores?: Readonly<Record<string, number>>;
}

export function todOf(minutes: number): FsTod {
  const h = (((minutes / 60) % 24) + 24) % 24;
  return h < 10 ? "dawn" : h < 15 ? "noon" : h < 18 ? "dusk" : "night";
}

// The hour of day of a local time in minutes.
export function hourOf(minutes: number): number {
  return (((minutes / 60) % 24) + 24) % 24;
}

// The memory's picked place as the user wrote it: its destination's first
// part ("Tallinn" of "Tallinn, Estonia").
function pickedPlaceName(tripData: TripData): string | null {
  const first = tripData.trip.destination?.split(",")[0]?.trim();
  return first ? first : null;
}

function km(
  a: { lat: number; lng: number },
  b: { lat: number; lng: number },
): number {
  const r = Math.PI / 180;
  const dLat = (b.lat - a.lat) * r;
  const dLng = (b.lng - a.lng) * r;
  const h = Math.sin(dLat / 2) ** 2 +
    Math.cos(a.lat * r) * Math.cos(b.lat * r) * Math.sin(dLng / 2) ** 2;
  return 12742 * Math.asin(Math.min(1, Math.sqrt(h)));
}

// The picked place names a photo this near it (km), as Field Notes.
const PICKED_PLACE_KM = 50;

// Each photo's place in the user's words (#495's rules): its place text,
// else the memory's picked place when its GPS is near it — or when no
// photo has a place or GPS at all. GPS alone never names a place.
function placeNames(
  tripData: TripData,
  photos: readonly Photo[],
): Map<string, string | null> {
  const picked = pickedPlaceName(tripData);
  const { place_lat, place_lng } = tripData.trip;
  const pickedAt = typeof place_lat === "number" &&
      typeof place_lng === "number"
    ? { lat: place_lat, lng: place_lng }
    : null;
  const bare = photos.every((p) =>
    !p.place_text?.trim() &&
    !(typeof p.lat === "number" && typeof p.lng === "number")
  );
  const out = new Map<string, string | null>();
  for (const p of photos) {
    const own = p.place_text?.trim();
    if (own) {
      out.set(p.id, own);
      continue;
    }
    const gps = typeof p.lat === "number" && typeof p.lng === "number"
      ? { lat: p.lat, lng: p.lng }
      : null;
    const near = picked &&
      (gps && pickedAt ? km(gps, pickedAt) <= PICKED_PLACE_KM : bare);
    out.set(p.id, near ? picked : null);
  }
  return out;
}

// The film's photos with what the planner reads of them (the film photos
// only: withFilmPhotos; never a photo left out).
export function buildFsBase(
  tripData: TripData,
  options: FsBaseOptions = {},
): FsBase {
  const heroScores = options.heroScores ?? {};
  const photos = sortPhotosChronologically(
    tripData.photos.filter((p) => p.use_in_wrap_up !== false && p.day_date),
  );
  const days = tripLogicalDays(tripData);
  const start = tripData.trip.start_date;
  const anchors = noteAnchors(tripData, photos);
  const noteCount = new Map<string, number>();
  for (const [noteId, photoId] of anchors) {
    const own = tripData.notes.find((n) => n.id === noteId)?.photo_id ===
      photoId;
    noteCount.set(photoId, (noteCount.get(photoId) ?? 0) + (own ? 2 : 1));
  }
  const places = placeNames(tripData, photos);
  const dayKeyOf = (p: Photo) => days.get(p.id) ?? p.day_date ?? "";
  const list: FsPhoto[] = photos.map((p) => {
    const dayKey = dayKeyOf(p);
    return {
      photo: p,
      id: p.id,
      t: localMs(tripData, p, p.taken_at ?? p.created_at) / 60_000,
      dayKey,
      day: start && dayKey ? dayNumberOf(start, dayKey) : 1,
      q: Math.max(
        0,
        Math.min(
          1,
          heroScores[p.id] !== undefined
            ? (heroScores[p.id] - 1) / 4
            : FS_DEFAULT_QUALITY,
        ),
      ),
      caption: p.caption?.trim() || null,
      place: places.get(p.id) ?? null,
      rank: photoRank(p, heroScores, noteCount),
    };
  });
  // The Journal day first (#468), then the time within it.
  list.sort((a, b) => a.dayKey.localeCompare(b.dayKey) || a.t - b.t);
  const dayKeys = [...new Set(list.map((p) => p.dayKey))];
  const placeCount = placesOf(tripData);
  const variant = placeCount >= 2 ? "footprints" : "snowfall";
  const variant_reason = variant === "footprints"
    ? `${placeCount} distinct places: footprints`
    : placeCount === 1
    ? "one place: snowfall"
    : "no place text, picked place or GPS on the photos: snowfall";
  return {
    photos: list,
    places: placeCount,
    variant,
    variant_reason,
    dayKeys,
    multiDay: dayKeys.length > 1,
    quests: Math.min((tripData.quests ?? []).length, FS_MAX_QUESTS),
    byId: new Map(list.map((p) => [p.id, p])),
    noted: new Set(anchors.values()),
  };
}

// The groupings the planner tries for a memory of [photoDays] photo days
// (spec §6.1: 1 → [1], ≤ 5 → [1, 2], else [2, 3, 4]; a long memory also
// one that keeps FS_MAX_CHAPTERS).
export function fsGroupings(photoDays: number): number[] {
  if (photoDays <= 1) return [1];
  if (photoDays <= 5) return [1, 2];
  const out = [2, 3, 4];
  const fit = Math.ceil(photoDays / FS_MAX_CHAPTERS);
  if (fit > 4) out.push(fit);
  return out;
}

// A one-day memory's parts: at its longest breaks of FS_PART_BREAK_MINUTES
// or more that leave FS_MIN_PART_PHOTOS on each side, up to FS_MAX_PARTS.
export function dayParts(photos: readonly FsPhoto[]): FsPhoto[][] {
  let parts: FsPhoto[][] = [[...photos]];
  while (parts.length < FS_MAX_PARTS) {
    let best: { part: number; at: number; gap: number } | null = null;
    parts.forEach((part, pi) => {
      for (
        let k = FS_MIN_PART_PHOTOS;
        k <= part.length - FS_MIN_PART_PHOTOS;
        k++
      ) {
        const gap = part[k].t - part[k - 1].t;
        if (
          gap >= FS_PART_BREAK_MINUTES && (!best || gap > best.gap)
        ) best = { part: pi, at: k, gap };
      }
    });
    if (!best) break;
    const { part, at } = best as { part: number; at: number; gap: number };
    const p = parts[part];
    parts = [
      ...parts.slice(0, part),
      p.slice(0, at),
      p.slice(at),
      ...parts.slice(part + 1),
    ];
  }
  return parts;
}

// The chapters for [group] photo days a chapter (spec §6.1).
export function fsChapters(base: FsBase, group: number): FsChapter[] {
  if (!base.multiDay) {
    const parts = dayParts(base.photos);
    return parts.map((ph, i) => ({
      days: [ph[0]?.day ?? 1],
      dayKeys: [base.dayKeys[0]],
      part: parts.length > 1 ? i + 1 : null,
      photos: ph,
    }));
  }
  const out: FsChapter[] = [];
  for (let i = 0; i < base.dayKeys.length; i += group) {
    const keys = base.dayKeys.slice(i, i + group);
    const photos = base.photos.filter((p) => keys.includes(p.dayKey));
    const days = [...new Set(photos.map((p) => p.day))];
    out.push({ days, dayKeys: keys, part: null, photos });
  }
  return out.filter((c) => c.photos.length > 0);
}

interface Moment {
  photos: FsPhoto[];
  note?: boolean;
  // Two lone evening photos joined: a warm evening (#512), never merged.
  evening?: boolean;
  prot?: boolean;
  prot2?: boolean;
}

// The scene types a moment fits, in the template's preference order
// (engine.js `candidates`).
export function fsCandidates(photos: readonly FsPhoto[]): FsMomentType[] {
  const n = photos.length;
  const span = photos[n - 1].t - photos[0].t;
  const evening = hourOf(photos[0].t) >= FS_EVENING_HOUR;
  if (n === 1) {
    return photos[0].q >= FS_HERO_QUALITY
      ? ["hero", "frozen"]
      : ["frozen", "hero"];
  }
  if (n === 2) return evening ? ["warm", "pair"] : ["pair", "warm"];
  const c: FsMomentType[] = [];
  if (evening && n <= 4) c.push("warm");
  if (n <= 3 || span <= FS_QUICK_SPAN) c.push("icicle", "strip");
  if (n >= 4 && span <= FS_MOMENT_SPAN) c.push("scattered");
  c.push("window");
  if (n >= 6) c.push("strip");
  if (!c.includes("icicle")) c.push("icicle");
  if (!c.includes("strip")) c.push("strip");
  if (!c.includes("scattered") && n >= 4) c.push("scattered");
  return c.filter((x) => FS_CAP[x][0] <= n || (x === "scattered" && n >= 4))
    .filter((x, i, all) => all.indexOf(x) === i);
}

// The frosted window and the note page are one family: never one after
// the other.
export const fsFamily = (t: FsSceneType): FsSceneType =>
  t === "note" ? "window" : t;

// The film's photos shown in scenes (never the finale's).
export function fsShown(scenes: readonly FsScene[]): Set<string> {
  const out = new Set<string>();
  for (const s of scenes) {
    if (s.type === "finale") continue;
    for (const p of s.photos) out.add(p.id);
  }
  return out;
}

// How many photos a film of [photos] must show in scenes.
export function fsMustShow(photos: number): number {
  return photos < FS_ALL_SHOWN_BELOW
    ? photos
    : Math.ceil(photos * FS_MIN_SHOWN);
}

// One cut of the film (engine.js `build`, steps 1–6): chapters of [group]
// photo days, the short transitions or not, the note page on
// [notePhotoId]. [beat] in seconds and [maxSec] set the moments' budget.
export function cutFsFilm(
  base: FsBase,
  group: number,
  short: boolean,
  notePhotoId: string | null,
  beat: number,
  maxSec: number,
): FsCut {
  const N = base.photos.length;
  const multiPlace = base.variant === "footprints";
  const chapters = fsChapters(base, group);
  const showTransitions = base.multiDay || chapters.length > 1;
  // 2. The fixed beats and the moments' budget.
  const trBeats = multiPlace ? (short ? 4 : 5) : (short ? 3 : 4);
  const fixed = 8 + (base.quests ? 3 + 1.5 * base.quests : 0) +
    (showTransitions ? chapters.length * trBeats : 0) + 9 + 7;
  const avail = maxSec / beat - fixed;
  const K = Math.max(
    chapters.length,
    Math.floor(avail / FS_BEATS_PER_MOMENT),
  );
  // 3. Moments: cut at gaps and long spans; the note page's photo stands
  // alone.
  const moments: Moment[][] = chapters.map((ch) => {
    const out: Moment[] = [];
    let cur: Moment | null = null;
    for (const p of ch.photos) {
      if (p.id === notePhotoId) {
        out.push({ photos: [p], note: true });
        cur = null;
        continue;
      }
      if (
        !cur ||
        p.t - cur.photos[cur.photos.length - 1].t > FS_MOMENT_GAP ||
        p.t - cur.photos[0].t > FS_MOMENT_SPAN
      ) {
        cur = { photos: [] };
        out.push(cur);
      }
      cur.photos.push(p);
    }
    return out;
  });
  // Two lone evening photos are one warm evening (#512: the 18:30 sauna
  // and the 19:30 cabin), never merged into the day — in a film that shows
  // every photo (a bigger one has moments to spare).
  if (N < FS_ALL_SHOWN_BELOW) {
    moments.forEach((cls, ch) => moments[ch] = pairLoneEvenings(cls));
  }
  // Up to 3 strong singles stay singles, so the reveals survive merging;
  // one pair too.
  const strength = (m: Moment) =>
    m.photos[0].q + (m.photos[0].caption ? 0.2 : 0);
  moments.flat().filter((m) => !m.note && m.photos.length === 1)
    .sort((a, b) => strength(b) - strength(a))
    .slice(0, FS_PROTECTED_SINGLES)
    .forEach((m) => m.prot = true);
  const pair = moments.flat().find((m) => !m.note && m.photos.length === 2);
  if (pair) pair.prot2 = true;
  // 4. The closest neighbours merge until the film has at most K moments.
  // A warm evening pair isn't counted (#512): it never merges into the
  // day for the budget; the length fit trims lines for it instead.
  const count = () =>
    moments.reduce((a, c) => a + c.filter((m) => !m.evening).length, 0);
  while (count() > K) {
    let best: { ch: number; i: number; cost: number } | null = null;
    moments.forEach((cls, ch) => {
      for (let i = 0; i < cls.length - 1; i++) {
        const a = cls[i];
        const b = cls[i + 1];
        if (a.note || b.note || a.evening || b.evening) continue;
        const prot = (c: Moment) =>
          (c.photos.length === 1 && c.prot) ||
            (c.photos.length === 2 && c.prot2)
            ? 1e4
            : 0;
        const cost = (b.photos[0].t - a.photos[a.photos.length - 1].t) +
          6 * (a.photos.length + b.photos.length) + prot(a) + prot(b);
        if (!best || cost < best.cost) best = { ch, i, cost };
      }
    });
    if (!best) break;
    const { ch, i } = best as { ch: number; i: number; cost: number };
    moments[ch].splice(i, 2, {
      photos: moments[ch][i].photos.concat(moments[ch][i + 1].photos),
    });
  }

  // A lone evening photo joins its evening neighbour: a warm evening.
  moments.forEach((cls, ch) => moments[ch] = joinLoneEvenings(cls));

  // 5. Scene choice with the rhythm rules.
  const scenes: FsScene[] = [];
  const overflow: FsPhoto[] = [];
  let prev: FsSceneType | null = null;
  let reveals = 0;
  let lastPlace: string | null = null;
  scenes.push({ type: "opening", chapter: null, photos: [] });
  if (base.quests > 0) scenes.push({ type: "list", chapter: null, photos: [] });
  chapters.forEach((ch, ci) => {
    if (multiPlace) {
      const pl: string[] = [];
      for (const p of ch.photos) {
        if (p.place && pl[pl.length - 1] !== p.place) pl.push(p.place);
      }
      const places = [lastPlace, ...pl.filter((x) => x !== lastPlace)]
        .slice(-4);
      lastPlace = pl[pl.length - 1] ?? lastPlace;
      scenes.push({ type: "footprints", chapter: ci, photos: [], places });
      prev = "footprints";
    } else if (showTransitions) {
      scenes.push({
        type: "snowday",
        chapter: ci,
        photos: [],
        tod: todOf(ch.photos[0].t),
      });
      prev = "snowday";
    }
    const cls = moments[ci];
    for (let k = 0; k < cls.length; k++) {
      const cl = cls[k];
      if (cl.note) {
        scenes.push({
          type: "note",
          chapter: ci,
          photos: cl.photos,
          why: "the photo of the film's strongest line",
        });
        prev = "note";
        continue;
      }
      const nextNote = !!cls[k + 1]?.note;
      const ok = (t: FsSceneType) =>
        fsFamily(t) !== (prev ? fsFamily(prev) : null) &&
        !(nextNote && t === "window") &&
        !(FS_REVEALS.has(t) &&
          ((prev !== null && FS_REVEALS.has(prev)) ||
            reveals >= FS_MAX_REVEALS));
      let pool: FsMomentType[] = fsCandidates(cl.photos).filter(ok);
      if (!pool.length && cl.photos.length === 1) {
        // A single that can't be a reveal joins its neighbour.
        const nx = cls[k + 1];
        if (nx && !nx.note) {
          nx.photos = cl.photos.concat(nx.photos);
          continue;
        }
        const pv = scenes[scenes.length - 1];
        const cap = FS_CAP[pv.type];
        if (
          pv.photos.length && cap && pv.photos.length < cap[1] &&
          !FS_REVEALS.has(pv.type) && pv.type !== "note"
        ) {
          pv.photos.push(cl.photos[0]);
          continue;
        }
        // A film that shows every photo rebalances it with the reveal
        // before it (#512): together, a scene they both fit, in time order,
        // where its own neighbour allows. (Bigger films leave it to the
        // finale.)
        if (
          N < FS_ALL_SHOWN_BELOW && pv.chapter === ci &&
          FS_REVEALS.has(pv.type)
        ) {
          const both = pv.photos.concat(cl.photos).sort((a, b) => a.t - b.t);
          const before = scenes[scenes.length - 2]?.type ?? null;
          const fits = fsCandidates(both).filter((t) =>
            FS_CAP[t][0] <= both.length && both.length <= FS_CAP[t][1] &&
            (!before || fsFamily(t) !== fsFamily(before)) &&
            !(nextNote && t === "window") &&
            !(FS_REVEALS.has(t) &&
              ((before !== null && FS_REVEALS.has(before)) ||
                reveals - 1 >= FS_MAX_REVEALS))
          );
          if (fits.length) {
            const pick = pickVaried(
              fits,
              scenes.slice(0, -1).filter((s) => s.type !== "note")
                .map((s) => s.type),
            );
            const s: FsScene = {
              type: pick.type,
              chapter: ci,
              photos: both,
              why: `${pick.why} (a single rebalanced with the scene before)`,
            };
            if (pick.type === "pair") {
              s.frozenIdx = both[1].q >= both[0].q ? 1 : 0;
            }
            scenes[scenes.length - 1] = s;
            reveals += (FS_REVEALS.has(pick.type) ? 1 : 0) - 1;
            prev = pick.type;
            continue;
          }
        }
        if (N >= FS_ALL_SHOWN_BELOW) {
          overflow.push(cl.photos[0]);
          continue;
        }
        if (
          pv.photos.length && !FS_REVEALS.has(pv.type) && pv.type !== "note"
        ) {
          pv.photos.push(cl.photos[0]);
          continue;
        }
        if (nextNote) {
          // A window here would sit beside the note page (one family): the
          // photo waits for the coverage step's montage.
          overflow.push(cl.photos[0]);
          continue;
        }
        pool = ["window"];
      }
      if (!pool.length) {
        pool = (["icicle", "window", "warm", "scattered", "strip"] as const)
          .filter((t) => ok(t) && FS_CAP[t][0] <= cl.photos.length);
      }
      if (!pool.length) pool = ["window"];
      // A film that shows every photo prefers a type that holds the whole
      // moment (#512): a photo cut off a full window ended up in the next
      // scene.
      if (N < FS_ALL_SHOWN_BELOW) {
        const holds = pool.filter((t) => cl.photos.length <= FS_CAP[t][1]);
        if (holds.length) pool = holds;
      }
      // Variety first (#503): the least used of the fitting types.
      const pick = pickVaried(
        pool,
        scenes.filter((s) => s.type !== "note").map((s) => s.type),
      );
      const type = pick.type;
      let ps = cl.photos.slice();
      const cap = FS_CAP[type];
      if (ps.length > cap[1]) {
        // The photos with notes first, then the highest quality.
        const noted = base.noted;
        const keep = ps.slice().sort((a, b) =>
          ((noted.has(b.id) ? 0.5 : 0) + b.q) -
          ((noted.has(a.id) ? 0.5 : 0) + a.q)
        ).slice(0, cap[1]);
        overflow.push(...ps.filter((p) => !keep.includes(p)));
        ps = ps.filter((p) => keep.includes(p));
      }
      const s: FsScene = { type, chapter: ci, photos: ps, why: pick.why };
      if (type === "pair") s.frozenIdx = ps[1].q >= ps[0].q ? 1 : 0;
      scenes.push(s);
      if (FS_REVEALS.has(type)) reveals++;
      prev = type;
    }
  });

  // 6. Coverage: under 30 photos every photo, else ≥ 70 % — the overflow
  // grows its own chapter's film strips first, then makes montages at the
  // end of its chapter: a scene only ever shows its chapter's photos.
  const need = fsMustShow(N);
  if (fsShown(scenes).size < need && overflow.length) {
    const chapterOf = new Map<string, number>();
    chapters.forEach((ch, ci) =>
      ch.photos.forEach((p) => chapterOf.set(p.id, ci))
    );
    overflow.sort((a, b) => b.q - a.q);
    const take = (ci: number, max: number) => {
      const out: FsPhoto[] = [];
      for (let i = 0; i < overflow.length && out.length < max;) {
        if (chapterOf.get(overflow[i].id) === ci) {
          out.push(...overflow.splice(i, 1));
        } else i++;
      }
      return out;
    };
    for (const g of scenes.filter((s) => s.type === "strip")) {
      const room = Math.min(
        FS_CAP.strip[1] - g.photos.length,
        need - fsShown(scenes).size,
      );
      if (room <= 0) continue;
      g.photos.push(...take(g.chapter!, room));
      g.photos.sort((a, b) => a.t - b.t);
    }
    while (fsShown(scenes).size < need && overflow.length) {
      // The chapter of the best photo left.
      const ci = chapterOf.get(overflow[0].id)!;
      const room = Math.min(
        10,
        Math.max(5, Math.ceil((need - fsShown(scenes).size) / 5) * 5),
      );
      const chunk = take(ci, room).sort((a, b) => a.t - b.t);
      const own = scenes.flatMap((s, i) => s.chapter === ci ? [i] : []);
      // Its chapter's end first, then earlier: never beside a strip, never
      // before its chapter's transition.
      let at = -1;
      for (let j = own[own.length - 1] + 1; at < 0 && j > own[0]; j--) {
        const a = scenes[j - 1];
        const b = scenes[j];
        if (
          a.chapter === ci && a.type !== "strip" && b?.type !== "strip" &&
          a.type !== "opening" && a.type !== "list"
        ) at = j;
      }
      if (at < 0) {
        // Only strips in the chapter: the photos join its last one.
        const last = own.findLast((i) => scenes[i].type === "strip");
        if (last === undefined) {
          // Nowhere in its chapter (never seen): they stay unshown.
          overflow.push(...chunk);
          break;
        }
        const g = scenes[last];
        g.photos.push(...chunk);
        g.photos.sort((a, b) => a.t - b.t);
        continue;
      }
      scenes.splice(at, 0, {
        type: "strip",
        chapter: ci,
        photos: chunk,
        montage: true,
        why: "a montage of photos no other scene shows (coverage)",
      });
    }
  }
  // 7. Every scene within its photo limits (#512).
  fitFsCaps(scenes, overflow, need);
  return {
    group,
    short,
    chapters,
    scenes,
    overflow,
    showTransitions,
    multiPlace,
  };
}

// A local time's day (minutes since the epoch → days).
const dayOfMinutes = (t: number) => Math.floor(t / 1440);

const isEvening = (p: FsPhoto) => hourOf(p.t) >= FS_EVENING_HOUR;

// [moments] with each two lone evening photos in a row — the same day,
// at most FS_EVENING_GAP apart, not the note page's — as one moment.
function pairLoneEvenings(moments: Moment[]): Moment[] {
  const out = moments.slice();
  for (let i = 0; i < out.length - 1; i++) {
    const a = out[i];
    const b = out[i + 1];
    if (
      a.note || b.note || a.photos.length !== 1 || b.photos.length !== 1 ||
      !isEvening(a.photos[0]) || !isEvening(b.photos[0]) ||
      dayOfMinutes(a.photos[0].t) !== dayOfMinutes(b.photos[0].t) ||
      b.photos[0].t - a.photos[0].t > FS_EVENING_GAP
    ) continue;
    out.splice(i, 2, { photos: [a.photos[0], b.photos[0]], evening: true });
  }
  return out;
}

// [moments] with each lone evening photo joined to its evening neighbour
// (#512): a single from FS_EVENING_HOUR on, and the moment before or after
// it — evening too, the same day, at most FS_EVENING_GAP away, not the
// note page's — become one moment when together they fit a warm evening.
function joinLoneEvenings(moments: Moment[]): Moment[] {
  const out = moments.slice();
  const joins = (a: Moment, b: Moment) => {
    const last = a.photos[a.photos.length - 1];
    const first = b.photos[0];
    return !a.note && !b.note && (a.photos.length === 1 ||
      b.photos.length === 1) &&
      a.photos.every(isEvening) && b.photos.every(isEvening) &&
      dayOfMinutes(last.t) === dayOfMinutes(first.t) &&
      first.t - last.t <= FS_EVENING_GAP &&
      a.photos.length + b.photos.length <= FS_CAP.warm[1];
  };
  for (let i = 0; i < out.length - 1;) {
    if (joins(out[i], out[i + 1])) {
      out.splice(i, 2, { photos: out[i].photos.concat(out[i + 1].photos) });
    } else i++;
  }
  return out;
}

// Whether scene type [t] may play at [i] of [scenes] between its
// neighbours: never one family twice in a row, never two reveals in a
// row, at most FS_MAX_REVEALS (a scene at [i] itself is not counted;
// [skip] are indexes that leave with it).
function fitsAt(
  scenes: readonly FsScene[],
  t: FsSceneType,
  i: number,
  skip: readonly number[] = [],
): boolean {
  const around = (d: -1 | 1) => {
    let j = i + d;
    while (skip.includes(j)) j += d;
    return scenes[j]?.type ?? null;
  };
  const prev = around(-1);
  const next = around(1);
  const fam = fsFamily(t);
  if (prev && fsFamily(prev) === fam) return false;
  if (next && fsFamily(next) === fam) return false;
  if (!FS_REVEALS.has(t)) return true;
  if ((prev && FS_REVEALS.has(prev)) || (next && FS_REVEALS.has(next))) {
    return false;
  }
  const reveals =
    scenes.filter((s, k) =>
      k !== i && !skip.includes(k) && FS_REVEALS.has(s.type)
    ).length;
  return reveals < FS_MAX_REVEALS;
}

const isPhotoScene = (s: FsScene | undefined): s is FsScene =>
  !!s && s.type !== "note" && FS_CAP[s.type] !== undefined;

// Scene [s] as [type] for its photos (time order), with the variety pick's
// reason.
function retype(
  s: FsScene,
  type: FsSceneType,
  why: string,
): FsScene {
  const photos = s.photos.slice().sort((a, b) => a.t - b.t);
  const out: FsScene = { type, chapter: s.chapter, photos, why };
  if (type === "strip" && s.montage) out.montage = true;
  if (type === "pair") out.frozenIdx = photos[1].q >= photos[0].q ? 1 : 0;
  return out;
}

// The types [photos] fits at [i] (fsCandidates, then the rhythm rules),
// the least used first (variety first, #503).
function typeAt(
  scenes: readonly FsScene[],
  photos: readonly FsPhoto[],
  i: number,
  skip: readonly number[] = [],
): { type: FsSceneType; why: string } | null {
  const sorted = photos.slice().sort((a, b) => a.t - b.t);
  const n = sorted.length;
  const fits = fsCandidates(sorted).filter((t) =>
    FS_CAP[t][0] <= n && n <= FS_CAP[t][1] && fitsAt(scenes, t, i, skip)
  );
  if (!fits.length) return null;
  const pick = pickVaried(
    fits,
    scenes.filter((s, k) => k !== i && !skip.includes(k) && s.type !== "note")
      .map((s) => s.type),
  );
  return { type: pick.type, why: `${pick.why} (photo limits)` };
}

// Every photo scene within its photo limits (FS_CAP, #512): never a film
// strip of one photo (four empty frames), never a frosted window of one.
// A scene below its minimum joins a neighbour of its chapter with room,
// else plays as a type its photos fit, else merges with a neighbour single
// into a scene both fit, else joins a neighbour past its maximum; a scene
// past its maximum plays as a type that holds it, else splits in two.
// A film that may leave photos out of its scenes ([need] below every
// photo) lets an under-filled scene's photos go to [overflow] first, while
// coverage holds. Otherwise photos never leave the scenes.
export function fitFsCaps(
  scenes: FsScene[],
  overflow: FsPhoto[] = [],
  need = Infinity,
): void {
  for (let guard = 0; guard < 200; guard++) {
    const i = scenes.findIndex((s) =>
      isPhotoScene(s) &&
      (s.photos.length < FS_CAP[s.type][0] ||
        s.photos.length > FS_CAP[s.type][1])
    );
    if (i < 0) return;
    const s = scenes[i];
    const [min, max] = FS_CAP[s.type];
    const n = s.photos.length;
    const sameChapter = (j: number) =>
      isPhotoScene(scenes[j]) && scenes[j].chapter === s.chapter;
    const gap = (j: number) => {
      const o = scenes[j].photos;
      return j < i
        ? s.photos[0].t - o[o.length - 1].t
        : o[0].t - s.photos[n - 1].t;
    };
    const near = [i - 1, i + 1].filter(sameChapter)
      .sort((a, b) => gap(a) - gap(b));
    const join = (j: number) => {
      const o = scenes[j];
      o.photos = o.photos.concat(s.photos).sort((a, b) => a.t - b.t);
      if (o.type === "pair") {
        o.frozenIdx = o.photos[1].q >= o.photos[0].q ? 1 : 0;
      }
      scenes.splice(i, 1);
    };
    if (n < min) {
      // 0. Photos the film may leave to the finale.
      if (fsShown(scenes).size - n >= need) {
        overflow.push(...s.photos);
        scenes.splice(i, 1);
        continue;
      }
      // 1–3, the one that lengthens the film least: a neighbour (not a
      // reveal) with room takes the photos; a type its photos fit here;
      // with a neighbour single (a reveal), one scene both fit.
      const beats = (t: FsSceneType, k: number) => fsBaseBeats(t, k, 0, false);
      const options: { cost: number; apply: () => void }[] = [];
      for (const j of near) {
        const o = scenes[j];
        const k = o.photos.length + n;
        if (FS_REVEALS.has(o.type) || k > FS_CAP[o.type][1]) continue;
        options.push({
          cost: beats(o.type, k) - beats(o.type, o.photos.length),
          apply: () => join(j),
        });
      }
      const own = typeAt(scenes, s.photos, i);
      if (own) {
        options.push({
          cost: beats(own.type, n),
          apply: () => scenes[i] = retype(s, own.type, own.why),
        });
      }
      for (const j of near) {
        const o = scenes[j];
        if (o.photos.length !== 1) continue;
        const at = Math.min(i, j);
        const both = { ...s, photos: s.photos.concat(o.photos) };
        const t = typeAt(scenes, both.photos, at, [Math.max(i, j)]);
        if (!t) continue;
        options.push({
          cost: beats(t.type, n + 1) - beats(o.type, 1),
          apply: () => scenes.splice(at, 2, retype(both, t.type, t.why)),
        });
      }
      if (options.length) {
        options.reduce((a, b) => b.cost < a.cost ? b : a).apply();
        continue;
      }
      // 4. Into a neighbour past its maximum (the next pass re-types it).
      if (near.length) {
        join(near[0]);
        continue;
      }
      // 5. Its chapter's nearest photo scene past the note page: one with
      // room (not a reveal) first.
      const own2 = scenes.flatMap((_o, j) =>
        j !== i && sameChapter(j) ? [j] : []
      ).sort((a, b) => Math.abs(a - i) - Math.abs(b - i));
      const far = own2.find((j) =>
        !FS_REVEALS.has(scenes[j].type) &&
        scenes[j].photos.length + n <= FS_CAP[scenes[j].type][1]
      ) ?? own2[0];
      if (far !== undefined) {
        join(far);
        continue;
      }
      // 6. Alone in its chapter: as a single, or any type its count fits.
      const fallback = (Object.keys(FS_CAP) as FsMomentType[]).find((t) =>
        t !== ("note" as string) && FS_CAP[t][0] <= n && n <= FS_CAP[t][1]
      )!;
      scenes[i] = retype(
        s,
        fallback,
        `only ${fallback} holds ${n} photo(s) (photo limits)`,
      );
      continue;
    }
    // Past its maximum: a type that holds it, else two scenes.
    const own = typeAt(scenes, s.photos, i);
    if (own) {
      scenes[i] = retype(s, own.type, own.why);
      continue;
    }
    const photos = s.photos.slice().sort((a, b) => a.t - b.t);
    const half = Math.max(min, Math.ceil(n / 2));
    const first = { ...s, photos: photos.slice(0, Math.min(max, half)) };
    const second = { ...s, photos: photos.slice(first.photos.length) };
    scenes.splice(i, 1, first, second);
    const t = typeAt(scenes, second.photos, i + 1);
    if (t) scenes[i + 1] = retype(second, t.type, t.why);
  }
}

// The note page's photo for note [noteId]: its own photo, else the photo
// it was written among, else the best photo of its Journal day; null when
// the film has none of them.
export function fsNotePhoto(
  tripData: TripData,
  base: FsBase,
  noteId: string,
): string | null {
  const note = tripData.notes.find((n) => n.id === noteId);
  if (!note) return null;
  if (note.photo_id && base.byId.has(note.photo_id)) return note.photo_id;
  const anchor = noteAnchors(tripData, base.photos.map((p) => p.photo))
    .get(noteId);
  if (anchor && base.byId.has(anchor)) return anchor;
  const day = tripLogicalDays(tripData).get(`note:${noteId}`) ??
    note.day_date;
  const own = base.photos.filter((p) => p.dayKey === day);
  return [...(own.length ? own : base.photos)].sort((a, b) =>
    b.rank - a.rank || a.t - b.t
  )[0]?.id ?? null;
}

// When two photos were taken, for ordering (UTC instants).
export const instantOf = (p: FsPhoto) => timeOf(p.photo);
