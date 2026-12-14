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
  // "Day N" of its first fresh photo (a day page), else 1.
  day: number;
  // Local hours of its photos (the day page's sky).
  hours: number[];
}

export interface SkInputs {
  tripData: TripData;
  // The beats of each note page's line, in order (empty = no note page; a
  // second one plays when it fits, #557).
  noteReadBeats: readonly number[];
  // The note page's photo (carried in), when the line has one.
  heroScores?: Readonly<Record<string, number>>;
}

export interface SkCut {
  base: FsBase;
  scenes: SkScene[];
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

interface Layout {
  types: SkType[];
  counts: number[];
  carried: boolean[];
}

// Which cuts carry a photo, for [types] with [counts]: A's last fresh photo
// into B (never one that was itself carried in, so a photo crosses once).
// With [freshRepeats] (a film of 30+ photos, #557), a day page after the
// first of its kind starts with fresh photos: one more photo shown each.
function carries(
  types: readonly SkType[],
  counts: readonly number[],
  freshRepeats = false,
) {
  const carried = types.map(() => false);
  for (let i = 1; i < types.length; i++) {
    if (
      freshRepeats && SK_REPEATABLE.has(types[i]) &&
      types.slice(0, i).includes(types[i])
    ) continue;
    const a = i - 1;
    const freshInA = counts[a] - (carried[a] ? 1 : 0);
    if (
      counts[a] > 0 && freshInA >= 1 && TAKES_CARRY.has(types[i]) &&
      (counts[i] > 0 || types[i] === "note")
    ) carried[i] = true;
  }
  return carried;
}

const freshDemand = (l: Layout) =>
  l.types.reduce(
    (sum, t, i) =>
      t === "finale" ? sum : sum + l.counts[i] - (l.carried[i] ? 1 : 0),
    0,
  );

// Counts for [types]: minima, a note page of 1 only when carried into, a
// pair of 3 when it gets a 3rd print, then grown one photo at a time.
function layoutFor(
  types: SkType[],
  n: number,
  limits: { water: number; night: number },
  hasNote: boolean,
): Layout {
  const counts = types.map((t) => SK_RANGE[t][0]);
  const fin = types.indexOf("finale");
  if (fin >= 0) counts[fin] = finaleCount(n);
  const fresh = n >= SK_ALL_SHOWN_BELOW;
  let carried = carries(types, counts, fresh);
  const settle = () => {
    for (let k = 0; k < 4; k++) {
      carried = carries(types, counts, fresh);
      types.forEach((t, i) => {
        if (t === "note") counts[i] = hasNote && carried[i] ? 1 : 0;
        if (t === "pair") counts[i] = Math.max(counts[i], carried[i] ? 3 : 2);
      });
    }
  };
  settle();
  const target = n < SK_ALL_SHOWN_BELOW ? n : Math.round(n * config.freshShare);
  // A scene's room: its range's maximum (#557: water and night were dealt
  // every water / evening photo, past their 4 and 3), and no more photos
  // than the memory has for them.
  const room = (t: SkType) =>
    t === "water"
      ? Math.min(SK_RANGE.water[1], limits.water)
      : t === "night"
      ? Math.min(SK_RANGE.night[1], limits.night)
      : SK_RANGE[t][1];
  for (;;) {
    if (freshDemand({ types, counts, carried }) >= target) break;
    let grew = false;
    for (const t of GROW_ORDER) {
      for (let i = 0; i < types.length; i++) {
        if (types[i] !== t || counts[i] >= room(t)) continue;
        counts[i] += 1;
        grew = true;
        if (freshDemand({ types, counts, carried }) >= target) break;
      }
      if (freshDemand({ types, counts, carried }) >= target) break;
    }
    settle();
    if (!grew) break;
  }
  return { types, counts, carried };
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

function rescale(
  layout: Layout,
  noteBeats: readonly number[],
): { beats: number[]; total: number } {
  let page = 0;
  const beats = layout.types.map((t, i) =>
    sceneBeats(
      t,
      layout.counts[i],
      t === "note" ? noteBeats[page++] ?? SK_RANGE.note[3] : 0,
    )
  );
  return { beats, total: beats.reduce((a, b) => a + b, 0) };
}

// The cut of [tripData] (its film photos).
export function cutSunkissed(input: SkInputs): SkCut {
  const { tripData } = input;
  const base = buildFsBase(tripData, { heroScores: input.heroScores });
  const photos = base.photos;
  const n = photos.length;
  const features: Record<string, string> = {};
  const waterSet = new Set(waterPhotoIds(tripData));
  const water = photos.filter((p) => waterSet.has(p.id)).map((p) => p.id);
  const evening = photos.filter((p) => hourOf(p.t) >= SK_EVENING_HOUR)
    .map((p) => p.id);
  const hasNote = input.noteReadBeats.length > 0;

  const mid = template(n).filter((t) => {
    if (t === "water") {
      const ok = water.length >= 2;
      features.water = ok
        ? `${water.length} photos show water`
        : `${water.length} photos show water, 2 needed: no water scene`;
      return ok;
    }
    if (t === "night") {
      const ok = evening.length >= 2;
      features.night = ok
        ? `${evening.length} photos from ${SK_EVENING_HOUR}:00`
        : `${evening.length} evening photos, 2 needed: no night scene`;
      return ok;
    }
    if (t === "note") {
      features.note = hasNote
        ? "a note line fits the page"
        : "no note line fits the page: no note scene";
      return hasNote;
    }
    if (t === "route") {
      const ok = base.places >= 2;
      features.route = ok
        ? `${base.places} places: route page`
        : `${base.places} place(s): a one-place day page`;
      // One place: the day page of one place plays (the route page needs
      // 2+).
      return ok;
    }
    return true;
  });
  if (n >= 25 && !mid.includes("route")) mid.splice(1, 0, "day");
  const quests = Math.min((tripData.quests ?? []).length, SK_MAX_QUESTS);
  let types: SkType[] = [
    "opening",
    ...(quests > 0 ? ["quest" as SkType] : []),
    "day",
    ...mid.filter((t, i, a) => !(t === "day" && a[i - 1] === "day")),
    "finale",
    "ending",
  ];
  // Repair a template the filters broke (two of a kind in a row).
  types = types.filter((t, i) => !(i > 0 && types[i - 1] === t));
  const limits = { water: water.length, night: evening.length };
  const noteBeats = input.noteReadBeats;
  const limitBeats = Math.floor(SK_MAX_SECONDS / SK_BEAT);
  const lows = (ts: readonly SkType[]) =>
    ts.reduce((a, t) => a + SK_RANGE[t][2], 0) +
    // A note page is never shorter than its line's reading time.
    ts.filter((t) => t === "note").reduce(
      (a, _t, k) => a + Math.max(0, (noteBeats[k] ?? 0) - SK_RANGE.note[2]),
      0,
    );
  // A second note page (#557), with at least SK_NOTE_PAGE_GAP scenes
  // between the two: the latest place after the first, else the latest
  // before it; never next to the opening, the quest list, the finale or
  // the ending (it takes a carried photo from the scene before).
  if (noteBeats.length >= 2 && SK_MAX_NOTE_PAGES >= 2) {
    const first = types.indexOf("note");
    const fits = (at: number) => {
      const before = types[at - 1];
      if (
        !before || ["opening", "quest", "finale", "ending"].includes(before)
      ) {
        return false;
      }
      if (types[at] === "ending") return false;
      const next = [...types];
      next.splice(at, 0, "note");
      const a = next.indexOf("note");
      const b = next.lastIndexOf("note");
      return b - a - 1 >= SK_NOTE_PAGE_GAP && legal(next) &&
        lows(next) <= limitBeats;
    };
    const places = types.map((_, i) => i).reverse();
    const at = first < 0 ? -1 : places.find((i) => i > first && fits(i)) ??
      places.find((i) => i <= first && fits(i)) ?? -1;
    if (at >= 0) {
      types.splice(at, 0, "note");
      features.note = "two note lines fit: two note pages";
    } else {
      features.note = "a second note line fits, but no place 3 scenes away " +
        "or no time for it: one note page";
    }
  }
  let layout = layoutFor(types, n, limits, hasNote);
  const target = n < SK_ALL_SHOWN_BELOW ? n : Math.round(n * config.freshShare);
  // Past the maximum photos of every scene: more day pages (#557: never a
  // second rack, hero, water… — each of those plays once), a route page
  // when the memory has 2+ places, while the film has time.
  let repeats = 0;
  const extra: SkType[] = base.places >= 2
    ? ["day", "route", "day", "route", "day"]
    : ["day", "day", "day"];
  for (const t of extra) {
    if (freshDemand(layout) >= target) break;
    for (let at = 2; at < layout.types.length - 2; at++) {
      const next = [...layout.types];
      next.splice(at, 0, t);
      if (next[at - 1] === t || next[at + 1] === t || !legal(next)) continue;
      const l = layoutFor(next, n, limits, hasNote);
      if (lows(l.types) > limitBeats) continue;
      layout = l;
      repeats++;
      break;
    }
  }
  types = layout.types;
  const { beats } = rescale(layout, noteBeats);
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
      ? Math.max(SK_RANGE.note[2], noteBeats[page++] ?? 0)
      : SK_RANGE[t][2]
  );
  for (let guard = 0; sum() > limitBeats && guard < 400; guard++) {
    let shrank = false;
    for (let i = beats.length - 1; i >= 0 && sum() > limitBeats; i--) {
      if (beats[i] > floors[i]) {
        beats[i] -= 1;
        shrank = true;
      }
    }
    if (!shrank) break;
  }

  // Photos: the opening's the earliest; the hero the best; water from the
  // water photos, night from the evening ones; the rest in time order.
  const byId = base.byId;
  const reserved = new Set<string>();
  if (types.includes("water")) water.forEach((id) => reserved.add(id));
  if (types.includes("night")) evening.forEach((id) => reserved.add(id));
  // Photos the film leaves out when 75 s can't hold them all: near-
  // duplicates first (within 3 minutes of a photo at least as good), then
  // the weakest; each day keeps its best photo, and the photos the water
  // and night scenes need stay.
  const protectedIds = new Set<string>(reserved);
  for (const day of base.dayKeys) {
    const best = photos.filter((p) =>
      p.dayKey === day
    ).sort((x, y) => y.q - x.q || x.t - y.t)[0];
    if (best) {
      protectedIds.add(best.id);
    }
  }
  const isDup = (p: FsPhoto) =>
    photos.some((o) =>
      o.id !== p.id && o.dayKey === p.dayKey &&
      Math.abs(o.t - p.t) <= 3 && (o.q > p.q || (o.q === p.q && o.t < p.t))
    );
  const droppable = photos.filter((p) => !protectedIds.has(p.id)).map((p) => ({
    p,
    dup: isDup(p),
  })).sort((x, y) =>
    Number(y.dup) - Number(x.dup) || x.p.q - y.p.q || y.p.t - x.p.t
  ).map((o) => o.p.id);
  const assign = (dropped: ReadonlySet<string>) => {
    const used = new Set<string>();
    const takeFrom = (
      pool: readonly FsPhoto[],
      count: number,
      order: (a: FsPhoto, b: FsPhoto) => number,
    ): string[] => {
      const out = pool.filter((p) => !used.has(p.id) && !dropped.has(p.id))
        .sort(order).slice(
          0,
          count,
        );
      out.forEach((p) => used.add(p.id));
      return out.map((p) => p.id);
    };
    const byTime = (a: FsPhoto, b: FsPhoto) =>
      a.dayKey.localeCompare(b.dayKey) || a.t - b.t;
    const byQuality = (a: FsPhoto, b: FsPhoto) => b.q - a.q || byTime(a, b);
    const generic = photos.filter((p) => !reserved.has(p.id));
    const scenes: SkScene[] = [];
    let prevFresh: string | null = null;
    const lastFreshOf = (ids: readonly string[], carry: string | null) =>
      [...ids].reverse().find((id) => id !== carry) ?? null;
    types.forEach((type, i) => {
      const count = layout.counts[i];
      const carry = layout.carried[i] && prevFresh ? prevFresh : null;
      const need = Math.max(0, count - (carry ? 1 : 0));
      let fresh: string[] = [];
      if (type === "finale") fresh = [];
      else if (type === "opening") fresh = takeFrom(photos, need, byTime);
      else if (type === "hero") {
        fresh = takeFrom(generic, need, byQuality);
        if (fresh.length < need) {
          fresh.push(...takeFrom(photos, need - fresh.length, byQuality));
        }
      } else if (type === "water") {
        fresh = takeFrom(
          photos.filter((p) => waterSet.has(p.id)),
          need,
          byTime,
        );
      } else if (type === "night") {
        fresh = takeFrom(
          photos.filter((p) => hourOf(p.t) >= SK_EVENING_HOUR),
          need,
          byTime,
        );
      } else {
        fresh = takeFrom(generic, need, byTime);
        // The generic pool ran out: take what is left.
        if (fresh.length < need) {
          fresh.push(...takeFrom(photos, need - fresh.length, byTime));
        }
      }
      const ids = carry ? [carry, ...fresh] : fresh;
      const first = byId.get(fresh[0] ?? ids[0] ?? "");
      scenes.push({
        type,
        photo_ids: ids,
        carry_in: carry,
        beats: beats[i],
        balloon: BALLOON_SCENES.has(type),
        balloon_carry: type === "ending",
        transition_in: null,
        day: first?.day ?? 1,
        hours: ids.map((id) => hourOf(byId.get(id)?.t ?? 13 * 60)),
      });
      prevFresh = type === "finale" ? null : lastFreshOf(fresh, null);
      if (type === "ending") prevFresh = null;
    });

    // The finale's ring: the carried photo first, then photos no scene
    // showed (best first), then the best shown ones.
    const fin = scenes.find((s) => s.type === "finale");
    if (fin) {
      const count = layout.counts[types.indexOf("finale")];
      const ring: string[] = fin.carry_in ? [fin.carry_in] : [];
      const unshown = photos.filter((p) =>
        !used.has(p.id) && !dropped.has(p.id)
      )
        .sort(byQuality);
      for (const p of unshown) {
        if (ring.length < count) ring.push(p.id);
      }
      const shownBest = photos.filter((p) =>
        used.has(p.id) && !ring.includes(p.id)
      )
        .sort(byQuality);
      for (const p of shownBest) {
        if (ring.length < count) ring.push(p.id);
      }
      for (let k = 0; ring.length < count && photos.length; k++) {
        ring.push(photos[k % photos.length].id);
      }
      fin.photo_ids = ring;
      fin.hours = ring.map((id) => hourOf(byId.get(id)?.t ?? 13 * 60));
    }
    return { scenes, used };
  };
  let result = assign(new Set());
  const shownFirst = new Set(result.scenes.flatMap((x) => x.photo_ids));
  if (shownFirst.size < n) {
    result = assign(new Set(droppable.slice(0, n - shownFirst.size)));
  }
  const scenes = result.scenes;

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
      // Only leak / flare alternation can repeat: the other one.
      t = t === "leak" ? "flare" : t === "flare" ? "leak" : t;
    }
    s.transition_in = t;
    prev = t;
  });

  const shown = new Set(scenes.flatMap((s) => s.photo_ids));
  const seconds = beatsToSeconds(scenes.reduce((a, s) => a + s.beats, 0));
  const freshCount = freshDemand(layout);
  const checks = skChecks(scenes, n, shown, seconds, freshCount);
  return {
    base,
    scenes,
    water,
    evening,
    fresh: freshCount,
    shown,
    seconds,
    limit_seconds: SK_MAX_SECONDS,
    repeats,
    features,
    checks,
  };
}

// The rule checks of a cut (Plan inspector).
export function skChecks(
  scenes: readonly SkScene[],
  n: number,
  shown: ReadonlySet<string>,
  seconds: number,
  _fresh: number,
): SkCut["checks"] {
  const types = scenes.map((s) => s.type);
  const out: SkCut["checks"] = [];
  const add = (rule: string, ok: boolean, note?: string) =>
    out.push(note === undefined ? { rule, ok } : { rule, ok, note });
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
  const cuts = scenes.length - 1;
  const carried = scenes.filter((s) => s.carry_in).length +
    scenes.filter((s) => s.balloon_carry).length;
  add(
    "at least half the cuts carried",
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
