// Field Notes cut by code (#495, the pattern of Sky's #463): the film's
// scenes and their photos, decided before the director runs — it only
// picks the words (fn_slots.ts). A port of the planner in the design's
// field-notes-engine.js (`planFilm`, FIELD_NOTES_SPEC.md §8), with the
// app's rules on top:
//
// - Days are the Journal days of the film's photos (#468). More than 5:
//   neighbouring days in pairs, at most 5 groups (evenly, as Sky). A day
//   is never dropped.
// - Each group: a day transition — the route variant when the memory's
//   stops (a group's place: the user's place text, else the memory's
//   picked place when its GPS is near it — or when no photo has a place or
//   GPS at all; unnamed GPS stops count too) hold 2 or more distinct
//   places, else the camp variant. Then a clothesline chapter
//   (8+ photos, the alternation rule), and its hours and bursts as
//   moments: specimen board, film strip, campfire, hero, lake hero — at
//   least one (a day of weak single photos: its best as a hero).
// - The blanket guarantee: the largest hour of 4+ photos (daytime first)
//   is reserved for a picnic blanket board the trims never drop.
// - A film roll for 40+ photos, before a day transition in the second
//   half; the mosaic finale holds every film photo.
// - Photos rank Always → captioned → with a note → hero score
//   (photoRank). "Quality" (0–1) is the hero score: (score − 1) / 4.
// - A lake hero: a landscape photo of quality ≥ 0.72 whose analysis
//   summary names water or mountains — a signal only, never words.
//
// The field notes page is placed by fn_film.ts once its line is picked;
// lengths, the rhythm rules and the trims are fn_film.ts's too.

import type { TripData } from "./gather.ts";
import { localMs } from "./time_zones.ts";
import { tripLogicalDays } from "./logical_day.ts";
import { sortPhotosChronologically } from "./assemble.ts";
import { timeOf } from "./neon_night.ts";
import {
  lineFitsHour,
  norm,
  noteAnchors,
  noteBelongsToPhoto,
  photoRank,
  placeOf,
} from "./film_slots.ts";
import { groupDaysEvenly } from "./sky_skeleton.ts";
import { dayNumberOf } from "./sky_story.ts";
import { fnHoldsLine, fnNoteGroups } from "./fn_slots.ts";
import { pickVaried, type VariedPick } from "./scene_variety.ts";

type Photo = TripData["photos"][number];

export type FnSceneType =
  | "opening"
  | "plan"
  | "daytrans"
  | "chapter"
  | "hero"
  | "lake"
  | "specimen"
  | "filmstrip"
  | "note"
  | "campfire"
  | "roll"
  | "finale"
  | "closing";

export type FnTod = "dawn" | "morning" | "noon" | "golden" | "fire" | "night";

// A day group as at most this many transitions (#495: 10 days → 5).
export const FN_MAX_GROUPS = 5;
// Days past which neighbouring days share a transition.
export const FN_PAIR_DAYS_PAST = 5;
// A group with this many photos opens with a clothesline chapter.
export const FN_CHAPTER_PHOTOS = 8;
// A clothesline holds 3 to this many prints; a film strip up to
// FN_STRIP_MAX frames.
export const FN_CHAPTER_MAX = 5;
export const FN_STRIP_MAX = 6;
// A picnic blanket board holds up to this many prints.
export const FN_BOARD_MAX = 8;
// A day of this many photos spread over its hours (2+ hour clusters over
// FN_SPREAD_HOURS or more) plays a clothesline below FN_CHAPTER_PHOTOS
// (#500).
export const FN_SPREAD_PHOTOS = 4;
export const FN_SPREAD_HOURS = 2;
// At most this many single-photo scenes (hero, lake hero) in a row (#500).
export const FN_MAX_SINGLES_IN_A_ROW = 2;
// Films below this many photos show every photo in a scene, bigger ones at
// least FN_MIN_SHOWN of them (#500); the mosaic holds every one anyway.
export const FN_ALL_SHOWN_BELOW = 30;
export const FN_MIN_SHOWN = 0.7;
// A roll of contact prints for memories with this many photos.
export const FN_ROLL_PHOTOS = 40;
export const FN_ROLL_FRAMES = 12;
// Gaps that cut an hour cluster and a burst, in minutes.
export const FN_HOUR_GAP = 60;
export const FN_BURST_GAP = 10;
// From this local hour a moment is an evening one (campfire).
export const FN_EVENING_HOUR = 19;
// A single photo plays as a hero with a caption or this quality.
export const FN_HERO_QUALITY = 0.8;
export const FN_LAKE_QUALITY = 0.72;
// Two stops this close (km) are one place.
export const FN_SAME_PLACE_KM = 10;
// The memory's picked place names a stop whose photos are this near (km).
export const FN_PICKED_PLACE_KM = 50;

// The scene priorities of the trims (spec §9): higher stays longer.
export const FN_PRIORITY: Partial<Record<FnSceneType, number>> = {
  chapter: 9,
  note: 8,
  hero: 6,
  lake: 6,
  specimen: 5,
  filmstrip: 4,
  campfire: 5.5,
  roll: 6.5,
};

// Words in a photo's analysis summary that make it a water or mountain
// landscape (a signal for the lake hero — never shown).
const SCENERY =
  /\b(lakes?|lakeside|sea|seaside|ocean|river|riverbank|fjord|bay|shore(line)?|coast(line)?|beach|waterfall|pond|reservoir|lagoon|water|mountains?|peaks?|summit|ridge|glacier|valley|alps|alpine|cliffs?|canyon|hills?)\b|озер|мор[еяю]|океан|рек[аиуе]|залив|берег|пляж|водопад|пруд|вод[аыу]|гор[аыу]?\b|вершин|хреб|ледник|долин|скал|каньон/iu;

export interface FnStop {
  // The user's words for it, or null (an unnamed dot on the map).
  name: string | null;
  lat: number | null;
  lng: number | null;
  source: "place_text" | "picked_place" | "gps" | "none";
  // Its distinct place's index (stops of the same place share it), or
  // null without a name or GPS.
  place: number | null;
}

export interface FnGroup {
  days: string[];
  // 1 = the memory's first day.
  first_day: number;
  last_day: number;
  // Its film photos, in time order.
  photos: Photo[];
  stop: FnStop;
}

export interface FnSkeletonScene {
  type: FnSceneType;
  // Its day group, or -1 (opening, plan, roll, finale, closing).
  group: number;
  photos: Photo[];
  tod: FnTod;
  // The trims never drop it (the blanket guarantee).
  must?: boolean;
  // Its priority for the trims.
  pr?: number;
  // A hero kept for its day's note line (#500): never merged into a strip.
  lineKeep?: boolean;
  // Which scene types fitted its photos and why this one (#503, Plan
  // inspector).
  why?: string;
}

export interface FnSkeleton {
  // Every film photo, in time order (the finale's).
  photos: Photo[];
  cover: Photo | null;
  groups: FnGroup[];
  scenes: FnSkeletonScene[];
  variant: "route" | "camp";
  // Why route or camp (Plan inspector).
  variant_reason: string;
  // Distinct places of the memory's photos (0 = unknown: hidden on the
  // opening and closing); the stops are for the route map only.
  places: number;
  // An hour of 4+ photos exists: a picnic blanket must play.
  needs_board: boolean;
  quality: (p: Photo) => number;
  hour: (p: Photo) => number;
  rank: (p: Photo) => number;
}

export interface FnSkeletonOptions {
  heroScores?: Readonly<Record<string, number>>;
  // id → the analysis's orientation.
  orientations?: Readonly<Record<string, string>>;
}

export function todOf(hour: number): FnTod {
  if (hour < 7) return "dawn";
  if (hour < 11) return "morning";
  if (hour < 16) return "noon";
  if (hour < 19) return "golden";
  if (hour < 21.5) return "fire";
  return "night";
}

function median(values: number[]): number {
  const s = [...values].sort((a, b) => a - b);
  return s[Math.floor(s.length / 2)] ?? 12;
}

// [list] (time order) cut wherever the gap passes [gapMinutes].
export function clusterize<T extends Photo>(
  list: readonly T[],
  gapMinutes: number,
): T[][] {
  const out: T[][] = [];
  let cur: T[] = [];
  list.forEach((p, i) => {
    if (i && (timeOf(p) - timeOf(list[i - 1])) / 60_000 > gapMinutes) {
      out.push(cur);
      cur = [];
    }
    cur.push(p);
  });
  if (cur.length) out.push(cur);
  return out;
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

function centroid(
  photos: readonly Photo[],
): { lat: number; lng: number } | null {
  const gps = photos.filter((p) =>
    typeof p.lat === "number" && typeof p.lng === "number"
  );
  if (gps.length === 0) return null;
  return {
    lat: gps.reduce((s, p) => s + p.lat!, 0) / gps.length,
    lng: gps.reduce((s, p) => s + p.lng!, 0) / gps.length,
  };
}

// The memory's picked place as the user wrote it: its destination's first
// part ("Tallinn" of "Tallinn, Estonia").
function pickedPlaceName(tripData: TripData): string | null {
  const first = tripData.trip.destination?.split(",")[0]?.trim();
  return first ? first : null;
}

// Each group's stop for the route map, and which of them are the same
// place (#495: names only the user's — their place text, the picked
// place — never one made up from GPS).
function stopsOf(
  tripData: TripData,
  groups: readonly { photos: Photo[] }[],
): FnStop[] {
  const picked = pickedPlaceName(tripData);
  const { place_lat, place_lng } = tripData.trip;
  const pickedAt = typeof place_lat === "number" &&
      typeof place_lng === "number"
    ? { lat: place_lat, lng: place_lng }
    : null;
  // Without the photos' own places or GPS anywhere, the picked place is
  // the memory's one place; else it names only a stop its GPS confirms (a
  // country name never becomes a stop next to "Centraal").
  const bare = groups.every(({ photos }) =>
    !placeOf(photos) && !centroid(photos)
  );
  const stops: FnStop[] = groups.map(({ photos }) => {
    const at = centroid(photos);
    const own = placeOf(photos);
    const named = own
      ? photos.filter((p) => p.place_text?.trim() === own)
      : photos;
    const where = centroid(named) ?? at;
    if (own) {
      return {
        name: own,
        lat: where?.lat ?? null,
        lng: where?.lng ?? null,
        source: "place_text",
        place: null,
      };
    }
    const nearPicked = picked &&
      (at && pickedAt ? km(at, pickedAt) <= FN_PICKED_PLACE_KM : bare);
    if (nearPicked) {
      return {
        name: picked,
        lat: at?.lat ?? pickedAt?.lat ?? null,
        lng: at?.lng ?? pickedAt?.lng ?? null,
        source: "picked_place",
        place: null,
      };
    }
    return at
      ? { name: null, lat: at.lat, lng: at.lng, source: "gps", place: null }
      : { name: null, lat: null, lng: null, source: "none", place: null };
  });
  // Distinct places: the same name, else GPS within FN_SAME_PLACE_KM (two
  // different names are two places).
  const reps: FnStop[] = [];
  for (const s of stops) {
    if (s.source === "none") continue;
    const same = reps.findIndex((r) => {
      if (s.name && r.name) return norm(s.name) === norm(r.name);
      return s.lat !== null && r.lat !== null &&
        km(
            { lat: s.lat, lng: s.lng! },
            { lat: r.lat, lng: r.lng! },
          ) <= FN_SAME_PLACE_KM;
    });
    if (same >= 0) s.place = same;
    else {
      s.place = reps.length;
      reps.push(s);
    }
  }
  return stops;
}

// The memory's distinct places (#494), from the same sources as the
// Countries count (#487): every photo's typed place, else its GPS — near
// the picked place (FN_PICKED_PLACE_KM) it is that place; else GPS within
// FN_SAME_PLACE_KM of another place is that place, and two different names
// are two places. Without a place or GPS on any photo the picked place is
// the memory's one place; nothing at all is 0.
export function placesOf(tripData: TripData): number {
  const picked = pickedPlaceName(tripData);
  const { place_lat, place_lng } = tripData.trip;
  const pickedAt = typeof place_lat === "number" &&
      typeof place_lng === "number"
    ? { lat: place_lat, lng: place_lng }
    : null;
  const gpsOf = (p: Photo) =>
    typeof p.lat === "number" && typeof p.lng === "number"
      ? { lat: p.lat, lng: p.lng }
      : null;
  type Place = { name: string | null; at: { lat: number; lng: number }[] };
  const places: Place[] = [];
  const near = (place: Place, at: { lat: number; lng: number }) =>
    place.at.some((a) => km(a, at) <= FN_SAME_PLACE_KM);
  const add = (
    name: string | null,
    at: { lat: number; lng: number } | null,
  ) => {
    const same = name
      ? places.find((pl) => pl.name !== null && norm(pl.name) === norm(name)) ??
        (at ? places.find((pl) => pl.name === null && near(pl, at)) : undefined)
      : at
      ? places.find((pl) => near(pl, at))
      : undefined;
    if (same) {
      if (name && same.name === null) same.name = name;
      if (at) same.at.push(at);
    } else places.push({ name, at: at ? [at] : [] });
  };
  // Named photos first, so a photo with only GPS joins the name it is at.
  const photos = tripData.photos;
  for (const p of photos) {
    const name = p.place_text?.trim();
    if (name) add(name, gpsOf(p));
  }
  for (const p of photos) {
    if (p.place_text?.trim()) continue;
    const at = gpsOf(p);
    if (!at) continue;
    if (picked && pickedAt && km(at, pickedAt) <= FN_PICKED_PLACE_KM) {
      add(picked, at);
    } else add(null, at);
  }
  if (places.length === 0 && picked) return 1;
  return places.length;
}

// The film's photos on their Journal days, grouped (#468, spec §8.1).
function groupsOf(
  tripData: TripData,
  photos: readonly Photo[],
): { days: string[]; photos: Photo[] }[] {
  const days = tripLogicalDays(tripData);
  const dayOf = (p: Photo) => days.get(p.id) ?? p.day_date ?? "";
  const byDay: Photo[][] = [];
  const sorted = [...photos].sort((a, b) =>
    dayOf(a).localeCompare(dayOf(b)) || timeOf(a) - timeOf(b)
  );
  for (const p of sorted) {
    const last = byDay[byDay.length - 1];
    if (last && dayOf(last[0]) === dayOf(p)) last.push(p);
    else byDay.push([p]);
  }
  const count = byDay.length <= FN_PAIR_DAYS_PAST
    ? byDay.length
    : Math.min(FN_MAX_GROUPS, Math.ceil(byDay.length / 2));
  return groupDaysEvenly(byDay, count).map((g) => ({
    days: g.map((d) => dayOf(d[0])),
    photos: g.flat(),
  }));
}

// Field Notes' scenes for [tripData] (its film photos only: withFilmPhotos).
export function buildFnSkeleton(
  tripData: TripData,
  options: FnSkeletonOptions = {},
): FnSkeleton {
  const heroScores = options.heroScores ?? {};
  const orientations = options.orientations ?? {};
  const photos = sortPhotosChronologically(
    tripData.photos.filter((p) => p.use_in_wrap_up !== false && p.day_date),
  );
  const anchors = noteAnchors(tripData, photos);
  const noteCount = new Map<string, number>();
  for (const [noteId, photoId] of anchors) {
    const own = tripData.notes.find((n) => n.id === noteId)?.photo_id ===
      photoId;
    noteCount.set(photoId, (noteCount.get(photoId) ?? 0) + (own ? 2 : 1));
  }
  const rank = (p: Photo) => photoRank(p, heroScores, noteCount);
  const quality = (p: Photo) =>
    Math.max(0, Math.min(1, ((heroScores[p.id] ?? 3) - 1) / 4));
  const hour = (p: Photo) => {
    const iso = p.taken_at ?? p.created_at;
    const d = new Date(localMs(tripData, p, iso));
    return d.getUTCHours() + d.getUTCMinutes() / 60;
  };
  const byRank = (a: Photo, b: Photo) =>
    rank(b) - rank(a) || timeOf(a) - timeOf(b);
  const byTime = (a: Photo, b: Photo) => timeOf(a) - timeOf(b);
  const todFor = (list: readonly Photo[]) => todOf(median(list.map(hour)));
  const strip = (
    group: number,
    ph: Photo[],
    why?: string,
  ): FnSkeletonScene => ({
    type: "filmstrip",
    group,
    photos: ph,
    tod: todFor(ph),
    pr: FN_PRIORITY.filmstrip! + ph.length / 10,
    why,
  });
  const board = (
    group: number,
    ph: Photo[],
    why?: string,
  ): FnSkeletonScene => ({
    type: "specimen",
    group,
    photos: ph,
    tod: todFor(ph),
    pr: FN_PRIORITY.specimen! + ph.length / 10,
    why,
  });
  // Variety first (#503): the types the film plays so far — the scenes
  // pushed, then the day's own.
  let local: FnSkeletonScene[] = [];
  const shown = () => [...scenes, ...local].map((s) => s.type);
  // A single photo: a hero, or a lake hero when it is a strong water or
  // mountain landscape — the one the film has used less (a lake on a tie).
  const single = (group: number, p: Photo): FnSkeletonScene => {
    const fits: ("lake" | "hero")[] = isLake(p, quality, orientations)
      ? ["lake", "hero"]
      : ["hero"];
    const pick = pickVaried(fits, shown());
    return {
      type: pick.type,
      group,
      photos: [p],
      tod: todFor([p]),
      pr: (p.caption?.trim() ? FN_PRIORITY.hero! : FN_PRIORITY.hero! - 2) +
        quality(p),
      why: pick.why,
    };
  };
  const isSingle = (s: FnSkeletonScene) =>
    s.type === "hero" || s.type === "lake";
  // At most FN_MAX_SINGLES_IN_A_ROW heroes in a row (#500): the weakest of
  // a longer run joins the day's strip with room, else it and its weaker
  // neighbour become a strip of two.
  const limitSingles = (local: FnSkeletonScene[]) => {
    for (let guard = 0; guard < 40; guard++) {
      let run: number[] = [];
      let found: number[] | null = null;
      local.forEach((s, i) => {
        run = isSingle(s) ? [...run, i] : [];
        if (!found && run.length > FN_MAX_SINGLES_IN_A_ROW) found = run;
      });
      if (!found) return;
      const ids: number[] = found;
      // Keep the whole run in view: extend it to its end.
      for (let k = ids[ids.length - 1] + 1; k < local.length; k++) {
        if (!isSingle(local[k])) break;
        ids.push(k);
      }
      const weak = (i: number) =>
        (local[i].photos[0].caption?.trim() ? 1000 : 0) +
        rank(local[i].photos[0]);
      const movable = ids.filter((i) => !local[i].lineKeep)
        .sort((a, b) => weak(a) - weak(b));
      if (!movable.length) return;
      const v = movable[0];
      const p = local[v].photos[0];
      const room = local.filter((s) =>
        s.type === "filmstrip" && s.photos.length < FN_STRIP_MAX
      ).sort((a, b) =>
        Math.abs(timeOf(a.photos[0]) - timeOf(p)) -
        Math.abs(timeOf(b.photos[0]) - timeOf(p))
      )[0];
      if (room) {
        room.photos = [...room.photos, p].sort(byTime);
        room.pr = FN_PRIORITY.filmstrip! + room.photos.length / 10;
        local.splice(v, 1);
        continue;
      }
      const next = [v - 1, v + 1].filter((i) =>
        ids.includes(i) && !local[i].lineKeep
      ).sort((a, b) =>
        weak(a) - weak(b)
      )[0];
      if (next === undefined) return;
      const a = Math.min(v, next);
      local.splice(
        a,
        2,
        strip(
          local[a].group,
          [local[a].photos[0], local[a + 1].photos[0]],
          "two heroes as one strip: never 3 single photos in a row",
        ),
      );
    }
  };

  const cover = [...photos].sort(byRank)[0] ?? null;
  const rawGroups = groupsOf(tripData, photos);
  const stops = stopsOf(tripData, rawGroups);
  const places = placesOf(tripData);
  const start = tripData.trip.start_date;
  const groups: FnGroup[] = rawGroups.map((g, gi) => ({
    days: g.days,
    first_day: start ? dayNumberOf(start, g.days[0]) : gi + 1,
    last_day: start ? dayNumberOf(start, g.days[g.days.length - 1]) : gi + 1,
    photos: g.photos,
    stop: stops[gi],
  }));
  const distinctStops = new Set(
    stops.map((s) => s.place).filter((p) => p !== null),
  ).size;
  const variant = distinctStops >= 2 ? "route" : "camp";
  const named = stops.filter((s) => s.name).length;
  const variant_reason = variant === "route"
    ? `${distinctStops} distinct places over ${groups.length} day group(s) (${named} named)`
    : groups.length < 2
    ? "one day group: camp"
    : distinctStops === 1
    ? "every day at one place: camp"
    : "no place text, picked place or GPS on the photos: camp";

  const scenes: FnSkeletonScene[] = [];
  const empty: FnSkeleton = {
    photos,
    cover,
    groups,
    scenes,
    variant,
    variant_reason,
    places,
    needs_board: false,
    quality,
    hour,
    rank,
  };
  if (!cover) return empty;

  scenes.push({
    type: "opening",
    group: -1,
    photos: [cover],
    tod: todFor([cover]),
  });
  if ((tripData.quests ?? []).length > 0) {
    scenes.push({ type: "plan", group: -1, photos: [], tod: "morning" });
  }
  const used = new Set<string>([cover.id]);

  // The blanket guarantee (spec §8.3.3): the largest hour of 4+ photos,
  // daytime first, ties to the higher mean quality.
  const hourGroups: { c: Photo[]; eve: boolean; q: number }[] = [];
  for (const g of groups) {
    for (const c of clusterize(g.photos, FN_HOUR_GAP)) {
      const own = c.filter((p) => p.id !== cover.id);
      if (own.length >= 4) {
        hourGroups.push({
          c: own,
          eve: hour(own[0]) >= FN_EVENING_HOUR,
          q: own.reduce((a, p) => a + quality(p), 0) / own.length,
        });
      }
    }
  }
  const pool = hourGroups.some((h) => !h.eve)
    ? hourGroups.filter((h) => !h.eve)
    : hourGroups;
  const reserve =
    [...pool].sort((a, b) => b.c.length - a.c.length || b.q - a.q)[0] ?? null;
  const reserved = new Set(reserve ? reserve.c.map((p) => p.id) : []);

  const avg = photos.length / Math.max(1, groups.length);
  // Each note's day group (#500: a day with notes keeps a scene for a line).
  const noteGroups = fnNoteGroups(tripData, { groups });
  const anchorsAll = noteAnchors(tripData, photos);
  groups.forEach((g, gi) => {
    const gp = g.photos;
    scenes.push({
      type: "daytrans",
      group: gi,
      photos: [],
      tod: todOf(gp.length ? hour(gp[0]) : 8),
    });
    local = [];
    const hours = clusterize(gp, FN_HOUR_GAP);
    const clusters = hours.map((c) => clusterize(c, FN_BURST_GAP));
    // A clothesline for a day with many photos (spec §7.4), or (#500) one
    // whose photos are spread over its hours — the day's progression: never
    // two in a row, unless the second day is much fuller.
    const prevChapter = scenes.some((s) =>
      s.type === "chapter" && s.group === gi - 1
    );
    const free = gp.filter((p) => !reserved.has(p.id) && !used.has(p.id));
    const chapterOk = free.length >= 3 &&
      (!prevChapter || gp.length >= avg * 1.5);
    // Variety first (#503): a day of 4–6 lone photos spread over its hours
    // fits a clothesline, a picnic blanket or a film strip alike — the
    // film's least used plays.
    // A day of 8+ photos always opens with a clothesline (spec §7.4).
    let dayPick: { type: FnSceneType; why: string } | null = null;
    if (gp.length >= FN_CHAPTER_PHOTOS && chapterOk) {
      dayPick = {
        type: "chapter",
        why: `only chapter fits: ${gp.length} photos (8+)`,
      };
    } else if (
      isSpread(gp, hours) && free.length >= FN_SPREAD_PHOTOS &&
      free.length <= FN_STRIP_MAX &&
      clusters.every((h) => h.every((b) => b.length === 1))
    ) {
      // Lone photos over the day (Thorofare): by the hour they'd be heroes
      // and leftovers, so the day plays as one scene.
      const fits: FnSceneType[] = [
        ...(chapterOk ? ["chapter" as const] : []),
        "specimen",
        "filmstrip",
      ];
      const pick = pickVaried(fits, shown());
      dayPick = {
        type: pick.type,
        why:
          `a day of ${free.length} photos spread over its hours: ${pick.why}` +
          (chapterOk ? "" : " (no clothesline two days in a row)"),
      };
    } else if (isSpread(gp, hours) && chapterOk) {
      // A fuller spread day (#500): its progression on a clothesline; its
      // other photos play by the hour.
      dayPick = {
        type: "chapter",
        why: `only chapter fits: ${free.length} photos spread over the day`,
      };
    }
    if (dayPick?.type === "chapter") {
      const best: Photo[] = [];
      for (const cl of clusters) {
        const b = cl.flat().filter((p) => free.includes(p)).sort(byRank)[0];
        if (b) best.push(b);
      }
      // The best of each hour, spread evenly over the day when more than
      // 5, topped up by rank; shown in time order.
      const pick = best.length > FN_CHAPTER_MAX
        ? Array.from(
          { length: FN_CHAPTER_MAX },
          (_, i) =>
            best[Math.round(i * (best.length - 1) / (FN_CHAPTER_MAX - 1))],
        )
        : best;
      for (const p of [...free].sort(byRank)) {
        if (pick.length < FN_CHAPTER_MAX && !pick.includes(p)) pick.push(p);
      }
      const chosen = pick.sort(byTime);
      chosen.forEach((p) => used.add(p.id));
      local.push({
        type: "chapter",
        group: gi,
        photos: chosen,
        tod: todFor(chosen),
        pr: FN_PRIORITY.chapter,
        why: dayPick.why,
      });
    } else if (dayPick) {
      const ph = [...free].sort(byTime);
      ph.forEach((p) => used.add(p.id));
      local.push(
        dayPick.type === "specimen"
          ? board(gi, ph, dayPick.why)
          : strip(gi, ph, dayPick.why),
      );
    }
    // Single photos no hero takes: grouped into film strips by day (#500).
    const loose: Photo[] = [];
    for (const hourCl of clusters) {
      const flat = hourCl.flat().filter((p) => !used.has(p.id));
      if (!flat.length) continue;
      const evening = hour(flat[0]) >= FN_EVENING_HOUR;
      const must = flat.some((p) => reserved.has(p.id));
      if (flat.length >= 4) {
        const ph = [...flat].sort(byRank).slice(0, 8).sort(byTime);
        ph.forEach((p) => used.add(p.id));
        if (must) {
          local.push({
            type: "specimen",
            group: gi,
            photos: ph,
            tod: todFor(ph),
            pr: 20,
            must: true,
            why:
              "only specimen fits: the film's largest hour of 4+ photos (the blanket guarantee)",
          });
        } else if (evening && ph.length <= 4) {
          local.push({
            type: "campfire",
            group: gi,
            photos: ph,
            tod: todFor(ph),
            pr: FN_PRIORITY.campfire,
            why: "only campfire fits: an evening hour of up to 4 photos",
          });
        } else {
          // An hour of 4+ photos: a blanket or a strip (#503).
          const pick = pickVaried<FnSceneType>(
            ph.length <= FN_STRIP_MAX ? ["specimen", "filmstrip"] : [
              "specimen",
            ],
            shown(),
          );
          local.push(
            pick.type === "specimen"
              ? board(gi, ph, `an hour of photos: ${pick.why}`)
              : strip(gi, ph, `an hour of photos: ${pick.why}`),
          );
        }
        // The hour's photos past the board's 8 join the day's strip.
        loose.push(...flat.filter((p) => !used.has(p.id)));
        continue;
      }
      for (const burst of hourCl) {
        const b = burst.filter((p) => !used.has(p.id));
        if (!b.length) continue;
        if (b.length >= 2) {
          if (evening) {
            const ph = b.slice(0, 4);
            ph.forEach((p) => used.add(p.id));
            local.push({
              type: "campfire",
              group: gi,
              photos: ph,
              tod: todFor(ph),
              pr: FN_PRIORITY.campfire,
              why: "only campfire fits: an evening burst",
            });
            loose.push(...b.slice(4));
          } else {
            const ph = b.slice(0, FN_STRIP_MAX);
            ph.forEach((p) => used.add(p.id));
            local.push(
              strip(gi, ph, "only filmstrip fits: a burst of up to 3 photos"),
            );
            loose.push(...b.slice(FN_STRIP_MAX));
          }
          continue;
        }
        const p = b[0];
        if (p.caption?.trim() || quality(p) >= FN_HERO_QUALITY) {
          used.add(p.id);
          local.push(single(gi, p));
        } else loose.push(p);
      }
    }
    // The day's loose photos fill its strips, then make strips of their own
    // (a lone one is a hero).
    loose.sort(byTime);
    for (const s of local) {
      if (s.type !== "filmstrip") continue;
      while (s.photos.length < FN_STRIP_MAX && loose.length) {
        s.photos = [...s.photos, loose.shift()!].sort(byTime);
      }
      s.pr = FN_PRIORITY.filmstrip! + s.photos.length / 10;
    }
    if (loose.length === 1) local.push(single(gi, loose[0]));
    else if (loose.length > 1) {
      // Strips and boards (up to FN_BOARD_MAX), the film's less used first
      // (#503), taking turns so the day never plays two of a kind back to
      // back.
      let prev: FnSceneType | null = null;
      for (let i = 0; i < loose.length;) {
        const left = loose.length - i;
        const pick: VariedPick<FnSceneType> = pickVaried<FnSceneType>(
          left >= 3 ? ["filmstrip", "specimen"] : ["filmstrip"],
          shown(),
          prev,
        );
        const room = pick.type === "specimen" ? FN_BOARD_MAX : FN_STRIP_MAX;
        // Never leave a single photo for the next one.
        const take = left - room === 1 ? room - 1 : Math.min(room, left);
        const ph = loose.slice(i, i + take);
        i += take;
        const why = `the day's loose photos: ${pick.why}`;
        local.push(
          pick.type === "specimen" ? board(gi, ph, why) : strip(gi, ph, why),
        );
        prev = pick.type;
      }
    }
    for (const sc of local) sc.photos.forEach((p) => used.add(p.id));
    // The clothesline opens the day; the rest in time order, the earliest
    // of another kind first when the next would repeat the one before.
    const waiting = [...local].sort((a, b) =>
      Number(b.type === "chapter") - Number(a.type === "chapter") ||
      timeOf(a.photos[0]) - timeOf(b.photos[0])
    );
    local.length = 0;
    while (waiting.length) {
      const prev = local[local.length - 1]?.type;
      const k = Math.max(0, waiting.findIndex((x) => x.type !== prev));
      local.push(...waiting.splice(k, 1));
    }
    // Every day group shows a moment (#495: a day of weak single photos
    // would leave two day transitions back to back): its best photo.
    if (local.length === 0 && gp.length > 0) {
      const p = [...gp].sort(byRank).find((x) => !used.has(x.id)) ??
        [...gp].sort(byRank)[0];
      used.add(p.id);
      local.push({ ...single(gi, p), pr: FN_PRIORITY.hero! + quality(p) });
    }
    // A day with notes keeps a scene for a line besides the note page
    // (#500): a clothesline, a campfire, else a hero without a caption —
    // taken out of a strip of 3 or more, the note's own photo first.
    const hasNotes = [...noteGroups.values()].includes(gi);
    const holdsLine = (s: FnSkeletonScene) =>
      s.type === "chapter" || s.type === "campfire" || fnHoldsLine(s);
    if (hasNotes && !local.some(holdsLine)) {
      const dayNotes = tripData.notes.filter((n) =>
        noteGroups.get(n.id!) === gi
      );
      const own = dayNotes.flatMap((n) => [n.photo_id, anchorsAll.get(n.id!)]);
      // Only a photo a note of the day belongs to, at a time of day its
      // words allow (#503): else the line has nowhere to go.
      const belongs = (p: Photo) =>
        dayNotes.some((n) =>
          noteBelongsToPhoto(n, p) && lineFitsHour(n.content, hour(p))
        );
      // From the day's photos no scene shows, a strip of 3+ or a board of
      // 5+ (never the blanket below 5).
      const spare = (s: FnSkeletonScene) =>
        (s.type === "filmstrip" && s.photos.length >= 3) ||
        (s.type === "specimen" && s.photos.length >= 5);
      const options = [
        ...gp.filter((p) => !used.has(p.id)).map((p) => ({ s: null, p })),
        ...local.filter(spare).flatMap((s) =>
          s.photos.map((p) => ({ s: s as FnSkeletonScene | null, p }))
        ),
      ].filter((o) => !o.p.caption?.trim() && belongs(o.p)).sort((a, b) =>
        Number(own.includes(b.p.id)) - Number(own.includes(a.p.id)) ||
        Number(a.s !== null) - Number(b.s !== null) || byRank(a.p, b.p)
      );
      const take = options[0];
      if (take) {
        used.add(take.p.id);
        const one = single(gi, take.p);
        const hero = {
          ...one,
          lineKeep: true,
          why: `a single photo for the day's note line; ${one.why}`,
        };
        if (take.s) {
          const from = take.s;
          from.photos = from.photos.filter((p) => p !== take.p);
          from.pr = from.type === "filmstrip"
            ? FN_PRIORITY.filmstrip! + from.photos.length / 10
            : from.pr;
          const at = local.indexOf(from);
          local.splice(
            timeOf(take.p) < timeOf(from.photos[0]) ? at : at + 1,
            0,
            hero,
          );
        } else {
          const at = local.findIndex((s, i) =>
            i > 0 && timeOf(s.photos[0]) > timeOf(take.p)
          );
          local.splice(at < 0 ? local.length : at, 0, hero);
        }
      }
    }
    limitSingles(local);
    scenes.push(...local);
  });

  // A roll of contact prints for big films (spec §8.4): the photos shown
  // nowhere else, then the weakest shown ones; before a day transition in
  // the second half.
  if (photos.length >= FN_ROLL_PHOTOS) {
    const found = scenes.findIndex((s, i) =>
      i > scenes.length * 0.45 && s.type === "daytrans"
    );
    const at = found > 0 ? found : scenes.length;
    // Never the photos of the scenes either side of it (#500).
    const near = new Set(
      [scenes[at - 1], scenes[at]].flatMap((s) =>
        s && s.type !== "opening" ? s.photos : []
      ),
    );
    const rollPool = [
      ...photos.filter((p) => !used.has(p.id)).sort(byRank),
      ...photos.filter((p) =>
        used.has(p.id) && p.id !== cover.id && !near.has(p)
      ).sort((a, b) => -byRank(a, b)),
    ];
    const roll = rollPool.slice(0, FN_ROLL_FRAMES).sort(byTime);
    scenes.splice(at, 0, {
      type: "roll",
      group: -1,
      photos: roll,
      tod: "noon",
      pr: FN_PRIORITY.roll,
    });
  }
  scenes.push({ type: "finale", group: -1, photos, tod: "golden" });
  scenes.push({ type: "closing", group: -1, photos: [cover], tod: "golden" });
  return { ...empty, scenes, needs_board: !!reserve };
}

// A day whose photos are spread over its hours (#500): FN_SPREAD_PHOTOS or
// more in 2+ hour clusters, FN_SPREAD_HOURS or more apart, first to last.
function isSpread(photos: readonly Photo[], hours: readonly Photo[][]) {
  if (photos.length < FN_SPREAD_PHOTOS || hours.length < 2) return false;
  const span = timeOf(photos[photos.length - 1]) - timeOf(photos[0]);
  return span >= FN_SPREAD_HOURS * 3_600_000;
}

// A strong landscape of water or mountains (spec §7 5b): landscape,
// quality ≥ FN_LAKE_QUALITY and the analysis summary names one.
export function isLake(
  p: Photo,
  quality: (p: Photo) => number,
  orientations: Readonly<Record<string, string>>,
): boolean {
  return orientations[p.id] === "landscape" &&
    quality(p) >= FN_LAKE_QUALITY && SCENERY.test(p.summary ?? "");
}
