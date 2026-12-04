// Field Notes' film (#495): code's scenes (fn_skeleton.ts) with the words
// picked for them (fn_slots.ts), as content.field_notes — what the player
// (#494) plays.
//
// After the words: the field notes page goes into its note's day group,
// after the group's first one or two moments; every scene gets its beats
// at 96 bpm (FIELD_NOTES_SPEC.md §5); then the rhythm rules of §9, as the
// design's planner runs them:
// 1. never the same scene type twice in a row — swap with a later scene
//    of the group, else merge two strips, boards or campfires, turn the
//    second of two heroes into a lake hero, or drop the duplicate (never
//    the blanket);
// 2. the ceiling min(75 s, 40 s + 0.9 s a photo): the weakest scenes go
//    (a type shown often counts as weaker), never the note page, the
//    blanket or a group's last moment; then day transitions and
//    clotheslines lose a beat each;
// 3. the floor: with 20 photos or fewer, multi-photo scenes, the opening
//    and the closing gain a beat at a time up to 46 s.
// The player (#494) fits the film again on its own timeline (FnFit).

import type { TripData } from "./gather.ts";
import type { WrapUpLanguage } from "./language.ts";
import { inclusiveDayCount } from "./assemble.ts";
import { namesOf, noteAnchors, type SlotPicks } from "./film_slots.ts";
import { WRAP_UP_LIMITS } from "./wrap_up_limits.ts";
import { dayNumberOf, firstNameOf } from "./sky_story.ts";
import { skyWordGuard } from "./sky_slots.ts";
import {
  buildFnSkeleton,
  FN_PRIORITY,
  type FnSceneType,
  type FnSkeleton,
  type FnSkeletonScene,
  type FnTod,
  todOf,
} from "./fn_skeleton.ts";
import {
  buildFnSlots,
  fnLanguage,
  fnNoteGroups,
  type FnSlot,
  type FnSlotResult,
  fnUnshownNotes,
  resolveFnSlots,
} from "./fn_slots.ts";

export const FN_VERSION = 1;
export const FN_BPM = 96;
export const FN_BEAT = 60 / FN_BPM;
// Short memories make short films (spec §9.2).
export const FN_BASE_SECONDS = 40;
export const FN_SECONDS_PER_PHOTO = 0.9;
// The floor for small films (spec §9.3).
export const FN_FLOOR_SECONDS = 46;
export const FN_FLOOR_PHOTOS = 20;

const BEATS: Record<FnSceneType, number> = {
  opening: 6,
  plan: 6,
  daytrans: 5,
  chapter: 8,
  hero: 4,
  lake: 5,
  specimen: 6,
  filmstrip: 6,
  note: 8,
  campfire: 6,
  roll: 6,
  finale: 8,
  closing: 8,
};

// The film's ceiling for [photos] film photos.
export function fnLimitSeconds(photos: number): number {
  return Math.min(
    WRAP_UP_LIMITS.longestFilmSeconds,
    FN_BASE_SECONDS + FN_SECONDS_PER_PHOTO * photos,
  );
}

// The reading time of [text] (spec §5): 0.8 s + 1 s per 12 characters.
export function fnReadSeconds(text: string | null | undefined): number {
  return text ? 0.8 + [...text].length / 12 : 0;
}

const beatsFor = (seconds: number) => Math.ceil(seconds / FN_BEAT - 1e-9);

export interface FnLine {
  note_id: string;
  text: string;
}

export interface FnSceneContent {
  type: FnSceneType;
  // Its day group (0-based), or null.
  group: number | null;
  photo_ids: string[];
  tod: FnTod;
  beats: number;
  // A day transition's and a clothesline's title, or null.
  title?: string | null;
  // A clothesline's, a campfire's and the note page's line, or null.
  line?: FnLine | null;
  // The trims never drop it (the blanket board).
  must?: boolean;
}

export interface FieldNotesContent {
  fn_version: number;
  source: "director" | "code";
  bpm: number;
  // The memory's name, exactly.
  title: string;
  first_name: string | null;
  // The fixed labels' language ("The plan" / "План").
  language: "ru" | "en";
  start_date: string | null;
  end_date: string | null;
  variant: "route" | "camp";
  cover_photo_id: string;
  // 0 = hidden on the closing.
  counts: { days: number; photos: number; notes: number; places: number };
  // Each day group: its days and its stop on the route.
  groups: {
    first_day: number;
    last_day: number;
    days: string[];
    place: string | null;
    lat: number | null;
    lng: number | null;
  }[];
  // Timed quests by day and time, then untimed ones in the user's order
  // (#494); `day` is the quest's day number (1 = start_date), or null.
  quests: {
    text: string;
    time: string | null;
    done: boolean;
    day: number | null;
  }[];
  scenes: FnSceneContent[];
  // Every film photo, in time order: the mosaic finale.
  finale_photo_ids: string[];
  // Each film photo's hero score, 1–5 (3 without an analysis): the film
  // roll circles its strongest frame (#494).
  photo_scores: Record<string, number>;
  // The estimated length (s).
  seconds: number;
}

export interface FnSlotReport {
  slot: string;
  candidates: { id: string; text: string; score: number }[];
  pick: { ids: string[]; free_title: string | null } | null;
  chosen: { id: string; text: string }[];
  source: FnSlotResult["source"];
  reason: string;
}

export interface FnCheck {
  rule: string;
  ok: boolean;
  note?: string;
}

export interface FieldNotesFilm {
  // null: no film photo — the classic film plays.
  content: FieldNotesContent | null;
  skeleton: FnSkeleton;
  slots: FnSlot[];
  report: FnSlotReport[];
  // What the film gave up for its rhythm and length, in order.
  trims: string[];
  // "N / M photos shown in scenes" (the mosaic holds every one).
  shown: { scenes: number; photos: number };
  // Notes shown nowhere, and why.
  unlisted: { note_id: string; text: string; reason: string }[];
  // Route or camp, and why.
  variant: { variant: "route" | "camp"; reason: string };
  // The spec's rule checks (the prototype's list).
  checks: FnCheck[];
  seconds: number;
  limit_seconds: number;
}

export interface FnFilmOptions {
  heroScores?: Readonly<Record<string, number>>;
  orientations?: Readonly<Record<string, string>>;
  // Photo summaries (photo_analysis): words the director may not use.
  summaries?: ReadonlyMap<string, string>;
  language?: WrapUpLanguage;
}

interface WorkScene extends FnSkeletonScene {
  beats: number;
  title: string | null;
  line: FnLine | null;
  // The slots whose words it shows.
  slots: string[];
  stretched?: number;
}

const NO_PRIORITY = new Set<FnSceneType>([
  "opening",
  "plan",
  "daytrans",
  "finale",
  "closing",
]);

export function fieldNotesFilm(
  tripData: TripData,
  picks: SlotPicks | null,
  options: FnFilmOptions = {},
): FieldNotesFilm {
  const skeleton = buildFnSkeleton(tripData, {
    heroScores: options.heroScores,
    orientations: options.orientations,
  });
  const appLanguage = options.language ?? "en";
  const language = fnLanguage(tripData, appLanguage);
  const slots = buildFnSlots(tripData, skeleton, appLanguage);
  // Words the film shows anyway: the memory's name, the labelled prints'
  // captions, the route's place names.
  const labelled = new Set(
    skeleton.scenes.filter((s) =>
      s.type !== "finale" && s.type !== "opening" && s.type !== "closing"
    ).flatMap((s) => s.photos.map((p) => p.id)),
  );
  const resolved = resolveFnSlots(slots, picks, {
    language,
    names: namesOf(tripData),
    guard: skyWordGuard(tripData, options.summaries ?? new Map()),
    shown: [
      tripData.trip.name,
      ...skeleton.photos.filter((p) => labelled.has(p.id)).map((p) =>
        p.caption?.trim() ?? ""
      ),
      ...(skeleton.variant === "route"
        ? skeleton.groups.map((g) => g.stop.name ?? "")
        : []),
    ],
  });
  const wordOf = (slot: string) => resolved.get(slot)?.chosen[0] ?? null;
  const lineOf = (slot: string): FnLine | null => {
    const c = wordOf(slot);
    return c?.note_id ? { note_id: c.note_id, text: c.text } : null;
  };

  // The skeleton's scenes with their words.
  let ch = 0;
  let cf = 0;
  let list: WorkScene[] = skeleton.scenes.map((s) => {
    const w: WorkScene = { ...s, beats: 0, title: null, line: null, slots: [] };
    if (s.type === "daytrans") {
      const slot = `d${s.group + 1}.title`;
      w.title = wordOf(slot)?.text ?? null;
      w.slots = [slot];
    } else if (s.type === "chapter") {
      const name = `ch${++ch}`;
      w.title = wordOf(`${name}.title`)?.text ?? null;
      w.line = lineOf(`${name}.line`);
      w.slots = [`${name}.title`, `${name}.line`];
    } else if (s.type === "campfire") {
      const name = `cf${++cf}`;
      w.line = lineOf(`${name}.line`);
      w.slots = [`${name}.line`];
    }
    return w;
  });

  // The field notes page: in its note's group, after the group's first one
  // or two moments, on the note's photo.
  const heart = lineOf("note");
  if (heart) {
    const group = fnNoteGroups(tripData, skeleton).get(heart.note_id) ?? null;
    if (group !== null) {
      const gp = skeleton.groups[group].photos;
      const note = tripData.notes.find((n) => n.id === heart.note_id);
      const anchor = noteAnchors(tripData, gp).get(heart.note_id);
      const photo = gp.find((p) => p.id === note?.photo_id) ??
        gp.find((p) => p.id === anchor) ??
        [...gp].sort((a, b) => skeleton.rank(b) - skeleton.rank(a))[0];
      const d = list.findIndex((s) =>
        s.type === "daytrans" && s.group === group
      );
      const local = list.filter((s, i) => i > d && s.group === group).length;
      list.splice(d + 1 + Math.min(local, 2), 0, {
        type: "note",
        group,
        photos: [photo],
        tod: todOf(skeleton.hour(photo)),
        pr: FN_PRIORITY.note,
        beats: 0,
        title: null,
        line: heart,
        slots: ["note"],
      });
    }
  }

  const trims: string[] = [];
  const dropped = new Map<string, string>();
  const drop = (s: WorkScene, why: string) => {
    for (const slot of s.slots) dropped.set(slot, why);
  };
  const groupCount = skeleton.groups.length;
  const durOf = (s: WorkScene): number => {
    switch (s.type) {
      case "plan":
        return Math.max(
          6,
          3 + Math.min((tripData.quests ?? []).length, 8),
        );
      case "daytrans":
        return Math.max(
          groupCount > 4 ? 4 : BEATS.daytrans,
          beatsFor(fnReadSeconds(s.title) * 0.8 + 0.6),
        );
      case "hero":
      case "lake": {
        const cap = s.photos[0].caption?.trim();
        return beatsFor(
          Math.max(
            s.type === "lake" ? 2.8 : 2.4,
            cap ? fnReadSeconds(cap) + 0.4 : 0,
          ),
        );
      }
      case "note":
        return Math.max(8, beatsFor(fnReadSeconds(s.line?.text) + 1.0));
      case "chapter":
        return Math.max(8, beatsFor(fnReadSeconds(s.line?.text) + 0.8));
      case "specimen":
        return 4 + Math.ceil(s.photos.length / 2);
      case "filmstrip":
        return s.photos.length <= 3 ? 5 : 6;
      case "campfire":
        return Math.max(6, beatsFor(fnReadSeconds(s.line?.text) + 1));
      default:
        return BEATS[s.type];
    }
  };
  list.forEach((s) => s.beats = durOf(s));
  const total = (l: WorkScene[]) =>
    l.reduce((a, s) => a + s.beats, 0) * FN_BEAT;

  // 1. Never the same scene type twice in a row.
  const fixRepeats = (l: WorkScene[]) => {
    for (let pass = 0; pass < 4; pass++) {
      for (let i = 1; i < l.length; i++) {
        if (l[i].type !== l[i - 1].type) continue;
        // A day transition is never dropped (one per day group).
        if (l[i].type === "daytrans") continue;
        const j = l.findIndex((s, k) =>
          k > i && s.group === l[i].group && s.type !== l[i].type &&
          !NO_PRIORITY.has(s.type) &&
          (k + 1 >= l.length || l[k + 1].type !== l[i].type)
        );
        if (j > 0) {
          [l[i], l[j]] = [l[j], l[i]];
          continue;
        }
        const a = l[i - 1];
        const b = l[i];
        if (
          a.type === "filmstrip" || a.type === "specimen" ||
          a.type === "campfire"
        ) {
          a.photos = a.photos.concat(b.photos).slice(
            0,
            a.type === "filmstrip" ? 6 : a.type === "campfire" ? 4 : 8,
          );
          a.must = a.must || b.must;
          if (!a.line && b.line) {
            a.line = b.line;
            a.slots = [...a.slots, ...b.slots];
          } else drop(b, "merged into the scene before it");
          a.beats = durOf(a);
          trims.push(`two ${a.type} scenes in a row merged`);
          l.splice(i, 1);
          i--;
          continue;
        }
        if (a.type === "hero" && b.type === "hero") {
          b.type = "lake";
          b.beats = durOf(b);
          trims.push("the second of two heroes in a row plays as a lake hero");
          continue;
        }
        if (b.must && !a.must) {
          drop(a, "a repeated scene type left out");
          trims.push(`a repeated ${a.type} left out`);
          l.splice(i - 1, 1);
          i--;
          continue;
        }
        drop(b, "a repeated scene type left out");
        trims.push(`a repeated ${b.type} left out`);
        l.splice(i, 1);
        i--;
      }
    }
    return l;
  };
  list = fixRepeats(list);

  // 2. The ceiling: the weakest optional scenes go.
  const filmPhotos = skeleton.photos.length;
  const limit = fnLimitSeconds(filmPhotos);
  while (total(list) > limit + 1e-9) {
    const prioritized = (s: WorkScene) => FN_PRIORITY[s.type] !== undefined;
    const optional = list.map((s, i) => ({ s, i })).filter((o) =>
      prioritized(o.s) && o.s.type !== "note" && !o.s.must &&
      list.filter((x) => x.group === o.s.group && prioritized(x)).length > 1
    );
    if (optional.length === 0) {
      const dt = list.find((s) => s.type === "daytrans" && s.beats > 4) ??
        list.find((s) => s.type === "chapter" && s.beats > 7);
      if (!dt) break;
      dt.beats -= 1;
      trims.push(`a ${dt.type} a beat shorter`);
      continue;
    }
    const count: Partial<Record<FnSceneType, number>> = {};
    for (const x of list) count[x.type] = (count[x.type] ?? 0) + 1;
    const score = (o: { s: WorkScene }) =>
      (o.s.pr ?? 0) - 1.5 * ((count[o.s.type] ?? 1) - 1);
    optional.sort((a, b) => score(a) - score(b));
    const gone = list[optional[0].i];
    drop(gone, "scene left out for length");
    trims.push(
      `${gone.type}${
        gone.group >= 0 ? ` of day group ${gone.group + 1}` : ""
      } left out for length`,
    );
    list.splice(optional[0].i, 1);
    list = fixRepeats(list);
  }

  // 3. The floor for small films.
  const floor = filmPhotos <= FN_FLOOR_PHOTOS ? FN_FLOOR_SECONDS : 0;
  const stretchy = new Set<FnSceneType>([
    "chapter",
    "specimen",
    "filmstrip",
    "campfire",
    "note",
    "opening",
    "closing",
  ]);
  for (let guard = 0; total(list) < floor && guard < 40; guard++) {
    const s = list.filter((x) => stretchy.has(x.type))
      .sort((a, b) => a.beats - b.beats)[0];
    if (!s) break;
    s.beats += 1;
    s.stretched = (s.stretched ?? 0) + 1;
  }

  const seconds = Math.round(total(list) * 100) / 100;
  const checks = fnChecks(list, skeleton, seconds);
  const photosById = new Map(skeleton.photos.map((p) => [p.id, p]));
  const shownIds = new Set(
    list.filter((s) => s.type !== "finale").flatMap((s) =>
      s.photos.map((p) => p.id)
    ),
  );
  const shownNotes = new Set(
    list.flatMap((s) => s.line ? [s.line.note_id] : []),
  );
  // gather.ts reads them by day, time, then the user's position: a stable
  // sort keeps that order within each key.
  const start = tripData.trip.start_date;
  const quests = [...(tripData.quests ?? [])].sort((a, b) =>
    Number(!a.time) - Number(!b.time) ||
    (a.time
      ? a.day_date.localeCompare(b.day_date) || a.time.localeCompare(b.time!)
      : 0)
  ).map((q) => ({
    text: q.title,
    time: q.time ? q.time.slice(0, 5) : null,
    done: !!q.completed_at,
    day: start && q.day_date ? dayNumberOf(start, q.day_date) : null,
  }));
  const content: FieldNotesContent | null = skeleton.cover
    ? {
      fn_version: FN_VERSION,
      source: picks ? "director" : "code",
      bpm: FN_BPM,
      title: tripData.trip.name,
      first_name: firstNameOf(tripData.username),
      language,
      start_date: tripData.trip.start_date,
      end_date: tripData.trip.end_date,
      variant: skeleton.variant,
      cover_photo_id: skeleton.cover.id,
      counts: {
        days: inclusiveDayCount(
          tripData.trip.start_date,
          tripData.trip.end_date,
        ) ?? skeleton.groups.reduce((n, g) => n + g.days.length, 0),
        photos: tripData.photos.length,
        notes: tripData.notes.filter((n) => n.content.trim()).length,
        places: skeleton.places,
      },
      groups: skeleton.groups.map((g) => ({
        first_day: g.first_day,
        last_day: g.last_day,
        days: g.days,
        place: g.stop.name,
        lat: g.stop.lat,
        lng: g.stop.lng,
      })),
      quests,
      scenes: list.map((s) => ({
        type: s.type,
        group: s.group >= 0 ? s.group : null,
        photo_ids: s.type === "finale" ? [] : s.photos.map((p) => p.id),
        tod: s.tod,
        beats: s.beats,
        ...(s.type === "daytrans" || s.type === "chapter"
          ? { title: s.title }
          : {}),
        ...(s.type === "chapter" || s.type === "campfire" || s.type === "note"
          ? { line: s.line }
          : {}),
        ...(s.must ? { must: true } : {}),
      })),
      finale_photo_ids: skeleton.photos.map((p) => p.id),
      photo_scores: Object.fromEntries(
        skeleton.photos.map((p) => [p.id, options.heroScores?.[p.id] ?? 3]),
      ),
      seconds,
    }
    : null;
  return {
    content,
    skeleton,
    slots,
    report: slots.map((s) => {
      const r = resolved.get(s.slot)!;
      const pick = picks?.[s.slot];
      const gone = dropped.get(s.slot);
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
        chosen: gone ? [] : r.chosen.map((c) => ({ id: c.id, text: c.text })),
        source: r.source,
        reason: gone ? `${r.reason}; ${gone}: not shown` : r.reason,
      };
    }),
    trims,
    shown: {
      scenes: [...shownIds].filter((id) => photosById.has(id)).length,
      photos: skeleton.photos.length,
    },
    unlisted: fnUnshownNotes(tripData, skeleton, slots, shownNotes),
    variant: { variant: skeleton.variant, reason: skeleton.variant_reason },
    checks,
    seconds,
    limit_seconds: limit,
  };
}

// The spec's rule checks (the prototype's `checkRules`), for the inspector
// and the tests.
function fnChecks(
  list: readonly WorkScene[],
  skeleton: FnSkeleton,
  seconds: number,
): FnCheck[] {
  const out: FnCheck[] = [];
  out.push({
    rule: "No scene type twice in a row",
    ok: list.every((x, i) => !i || x.type !== list[i - 1].type),
  });
  let at = 0;
  const starts = list.map((s) => {
    const t = at;
    at += s.beats * FN_BEAT;
    return t;
  });
  const tail = list.filter((x, i) =>
    starts[i] >= seconds * 0.7 && x.type !== "finale" && x.type !== "closing"
  );
  const count: Record<string, number> = {};
  for (const x of tail) count[x.type] = (count[x.type] ?? 0) + 1;
  out.push({
    rule: "Never 3 scenes of one kind in the last 30 %",
    ok: Object.values(count).every((v) => v < 3),
  });
  out.push({
    rule: "One day transition per day / group of days",
    ok: list.filter((x) => x.type === "daytrans").length ===
      skeleton.groups.length,
  });
  out.push({
    rule: "Picnic blanket at least once when an hour holds 4+ photos",
    ok: !skeleton.needs_board || list.some((x) => x.type === "specimen"),
  });
  out.push({
    rule: "Note page at most once",
    ok: list.filter((x) => x.type === "note").length <= 1,
  });
  out.push({
    rule: "Single photo ≤ 3 s unless its caption needs reading time",
    ok: list.filter((x) => x.type === "hero" || x.type === "lake").every((x) =>
      x.beats * FN_BEAT <=
        Math.max(3, fnReadSeconds(x.photos[0].caption?.trim()) + 0.4) +
          FN_BEAT + 1e-9
    ),
  });
  out.push({
    rule: "Total ≤ 75 s",
    ok: seconds <= WRAP_UP_LIMITS.longestFilmSeconds + 0.01,
    note: `${seconds.toFixed(1)} s`,
  });
  if (skeleton.photos.length <= FN_FLOOR_PHOTOS) {
    out.push({
      rule: "15–20 photos land in 45–55 s",
      ok: seconds >= 44.5 && seconds <= 55.5,
      note: `${seconds.toFixed(1)} s`,
    });
  }
  return out;
}
