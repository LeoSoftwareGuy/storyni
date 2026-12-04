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
import { norm, noteAnchors, photoRank, placeOf } from "./film_slots.ts";
import { groupDaysEvenly } from "./sky_skeleton.ts";
import { dayNumberOf } from "./sky_story.ts";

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
  groups.forEach((g, gi) => {
    const gp = g.photos;
    scenes.push({
      type: "daytrans",
      group: gi,
      photos: [],
      tod: todOf(gp.length ? hour(gp[0]) : 8),
    });
    const local: FnSkeletonScene[] = [];
    const clusters = clusterize(gp, FN_HOUR_GAP).map((c) =>
      clusterize(c, FN_BURST_GAP)
    );
    // A clothesline for a day with many photos (spec §7.4): never two in
    // a row, unless the second day is much fuller.
    const prevChapter = scenes.some((s) =>
      s.type === "chapter" && s.group === gi - 1
    );
    const free = gp.filter((p) => !reserved.has(p.id) && !used.has(p.id));
    if (
      gp.length >= FN_CHAPTER_PHOTOS && free.length >= 3 &&
      (!prevChapter || gp.length >= avg * 1.5)
    ) {
      const pick: Photo[] = [];
      for (const cl of clusters) {
        const best = cl.flat().filter((p) => free.includes(p)).sort(byRank)[0];
        if (best) pick.push(best);
      }
      for (const p of [...free].sort(byRank)) {
        if (pick.length < 5 && !pick.includes(p)) pick.push(p);
      }
      // The best of each hour first (the earliest hours when more than 5),
      // topped up by rank; shown in time order.
      const chosen = pick.slice(0, Math.max(3, Math.min(5, pick.length)))
        .sort(byTime);
      chosen.forEach((p) => used.add(p.id));
      local.push({
        type: "chapter",
        group: gi,
        photos: chosen,
        tod: todFor(chosen),
        pr: FN_PRIORITY.chapter,
      });
    }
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
          });
        } else {
          local.push({
            type: evening && ph.length <= 4 ? "campfire" : "specimen",
            group: gi,
            photos: ph,
            tod: todFor(ph),
            pr: evening && ph.length <= 4
              ? FN_PRIORITY.campfire
              : FN_PRIORITY.specimen! + ph.length / 10,
          });
        }
        continue;
      }
      for (const burst of hourCl) {
        const b = burst.filter((p) => !used.has(p.id));
        if (!b.length) continue;
        if (b.length >= 2) {
          b.forEach((p) => used.add(p.id));
          if (evening) {
            const ph = b.slice(0, 4);
            local.push({
              type: "campfire",
              group: gi,
              photos: ph,
              tod: todFor(ph),
              pr: FN_PRIORITY.campfire,
            });
          } else {
            const ph = b.slice(0, 6);
            local.push({
              type: "filmstrip",
              group: gi,
              photos: ph,
              tod: todFor(ph),
              pr: FN_PRIORITY.filmstrip! + b.length / 10,
            });
          }
          continue;
        }
        const p = b[0];
        const captioned = !!p.caption?.trim();
        if (captioned || quality(p) >= FN_HERO_QUALITY) {
          used.add(p.id);
          local.push({
            type: isLake(p, quality, orientations) ? "lake" : "hero",
            group: gi,
            photos: [p],
            tod: todFor([p]),
            pr: (captioned ? FN_PRIORITY.hero! : FN_PRIORITY.hero! - 2) +
              quality(p),
          });
        }
        // Other single photos play only in the finale's mosaic.
      }
    }
    // Every day group shows a moment (#495: a day of weak single photos
    // would leave two day transitions back to back): its best photo.
    if (local.length === 0 && gp.length > 0) {
      const p = [...gp].sort(byRank).find((x) => !used.has(x.id)) ??
        [...gp].sort(byRank)[0];
      used.add(p.id);
      local.push({
        type: isLake(p, quality, orientations) ? "lake" : "hero",
        group: gi,
        photos: [p],
        tod: todFor([p]),
        pr: FN_PRIORITY.hero! + quality(p),
      });
    }
    scenes.push(...local);
  });

  // A roll of contact prints for big films (spec §8.4): the photos shown
  // nowhere else, then the weakest shown ones; before a day transition in
  // the second half.
  if (photos.length >= FN_ROLL_PHOTOS) {
    const rollPool = [
      ...photos.filter((p) => !used.has(p.id)).sort(byRank),
      ...photos.filter((p) => used.has(p.id) && p.id !== cover.id)
        .sort((a, b) => -byRank(a, b)),
    ];
    const roll = rollPool.slice(0, FN_ROLL_FRAMES).sort(byTime);
    const at = scenes.findIndex((s, i) =>
      i > scenes.length * 0.45 && s.type === "daytrans"
    );
    scenes.splice(at > 0 ? at : scenes.length, 0, {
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
