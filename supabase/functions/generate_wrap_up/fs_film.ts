// First Snow's film (#508): code's cut (fs_skeleton.ts) with the words
// picked for it (fs_slots.ts), as content.first_snow — what the player
// plays. A port of engine.js `plan` / `build` / `finish` / `validate`
// (FIRST_SNOW_SPEC.md §6):
//
// 1. The note page's line is resolved first; its photo stands alone in the
//    cut (fsNotePhoto).
// 2. Every chapter grouping (fsGroupings) is cut with full and short day
//    transitions; each cut gets its slots and words, then the engine's fit:
//    while over the limit (≤ 55.5 s up to 20 photos, else ≤ 75 s, less
//    0.6 s), the line that lengthens its scene most goes (never the note
//    page's), then — 30+ photos only, never below coverage — the
//    multi-photo scenes lose their weakest photo toward their minimum.
// 3. Each cut is scored on staying in the limit, variety, reveals, lines
//    and finer chapters (engine.js `plan`); the best plays.
// 4. Short films stretch toward 45 / 55 / 62 s, by up to ×1.35.
// The beats are the track's (first_snow.json, a silent 92 bpm clock until
// the licensed track arrives); a different track rescales the film.

import type { TripData } from "./gather.ts";
import type { WrapUpLanguage } from "./language.ts";
import { inclusiveDayCount } from "./assemble.ts";
import {
  namesOf,
  partStretches,
  type SlotPicks,
  type Stretch,
} from "./film_slots.ts";
import { firstNameOf } from "./sky_story.ts";
import { skyWordGuard } from "./sky_slots.ts";
import { type FnSlotResult, resolveFnSlots } from "./fn_slots.ts";
import config from "./first_snow.json" with { type: "json" };
import {
  buildFsBase,
  cutFsFilm,
  FS_CAP,
  FS_LINE_AT,
  FS_MAX_REVEALS,
  FS_REVEALS,
  type FsBase,
  fsBaseBeats,
  type FsCut,
  fsFamily,
  fsGroupings,
  fsMustShow,
  fsNotePhoto,
  type FsPhoto,
  type FsScene,
  type FsSceneType,
  fsShown,
  type FsTod,
} from "./fs_skeleton.ts";
import {
  buildFsNoteSlot,
  buildFsSlots,
  fsLanguage,
  fsSceneSlotNames,
  type FsSlot,
  fsUnshownNotes,
} from "./fs_slots.ts";

export const FS_VERSION = 1;
// The film's tempo (spec §4: 80–100 bpm): 86 since #557, a film that
// can't keep every rule at it plays the next of FS_TEMPOS that can.
export const FS_BPM: number = config.bpm;
// The tempos a film tries, slowest first; the last is the tempo of the
// track (FS_TRACK_BPM), which the app plays at film bpm / track bpm.
export const FS_TEMPOS: readonly number[] = config.tempos;
export const FS_TRACK_BPM: number = config.trackBpm;
export const FS_MAX_SECONDS: number = config.maxSeconds;
// Films of up to this many photos aim at FS_SHORT_FILM_SECONDS.
export const FS_SHORT_FILM_PHOTOS: number = config.shortFilmPhotos;
export const FS_SHORT_FILM_SECONDS: number = config.shortFilmSeconds;
export const FS_MAX_STRETCH: number = config.maxStretch;
// The fit stops this far under the limit (engine.js: maxSec − 0.6).
const FIT_MARGIN = 0.6;

// A short film may run this much past its limit when that lets every photo
// scene type play once (#544).
export const FS_VARIETY_RESCUE_SECONDS: number = config.varietyRescueSeconds;

// The film's limit for [photos] film photos (spec §6.8).
export function fsLimitSeconds(photos: number): number {
  return photos <= FS_SHORT_FILM_PHOTOS
    ? FS_SHORT_FILM_SECONDS
    : FS_MAX_SECONDS;
}

// The length a short film stretches toward (engine.js `finish`).
export function fsFloorSeconds(photos: number): number {
  return photos <= 20 ? 45 : photos <= 40 ? 55 : 62;
}

// The reading time of [text] (spec §5): 0.8 s + 1 s per 12 characters.
export function fsReadSeconds(text: string | null | undefined): number {
  return text ? 0.8 + [...text].length / 12 : 0;
}

export interface FsLine {
  note_id: string;
  text: string;
}

export interface FsSceneContent {
  type: FsSceneType;
  // Its chapter (0-based), or null.
  chapter: number | null;
  beats: number;
  photo_ids: string[];
  // A photo scene's line, the note page's line.
  line?: FsLine | null;
  // Footprints: the previous place, then the chapter's (the first may be
  // null).
  places?: (string | null)[];
  // Snowfall: its sky.
  tod?: FsTod;
  // Pair: the photo frozen in ice.
  frozen_idx?: number;
  // Hero: "03 / 05" (chapter / chapters).
  counter?: string;
  // A film-strip montage of photos no other scene shows.
  montage?: true;
}

export interface FirstSnowContent {
  fs_version: number;
  source: "director" | "code";
  bpm: number;
  // The memory's name, exactly.
  title: string;
  first_name: string | null;
  // The fixed labels' language ("Day 3" / "День 3", counts, months).
  language: "ru" | "en";
  start_date: string | null;
  end_date: string | null;
  // Footprints with 2+ places, else snowfall.
  variant: "footprints" | "snowfall";
  // More than one photo day: transitions say "Day N"; else they press the
  // chapter's title large.
  multi_day: boolean;
  // Zero counts are hidden on the ending; places show from 2.
  counts: { days: number; photos: number; notes: number; places: number };
  // Each chapter: its day numbers, its part of a one-day memory, its title.
  chapters: {
    first_day: number;
    last_day: number;
    part: number | null;
    // A part's time of day (#561: "Day 1 · morning"), null for days.
    stretch: Stretch | null;
    title: string | null;
  }[];
  // Timed quests by day and time, then untimed ones in the user's order;
  // at most FS_MAX_QUESTS. `day`: the quest's day number, or null.
  quests: {
    text: string;
    time: string | null;
    done: boolean;
    day: number | null;
  }[];
  scenes: FsSceneContent[];
  // Every film photo, in time order: the snowflake.
  finale_photo_ids: string[];
  // Each film photo's hero score, 1–5 (3 without an analysis).
  photo_scores: Record<string, number>;
  seconds: number;
}

export interface FsSlotReport {
  slot: string;
  candidates: { id: string; text: string; score: number }[];
  pick: { ids: string[]; free_title: string | null } | null;
  chosen: { id: string; text: string }[];
  source: FnSlotResult["source"];
  reason: string;
}

export interface FsCheck {
  rule: string;
  ok: boolean;
  note?: string;
}

export interface FsRunReport {
  group: number;
  short: boolean;
  seconds: number;
  score: number;
  chosen: boolean;
}

export interface FirstSnowFilm {
  // null: no film photo.
  content: FirstSnowContent | null;
  base: FsBase;
  cut: FsCut | null;
  slots: FsSlot[];
  report: FsSlotReport[];
  // What the film gave up for its length, and how it stretched.
  trims: string[];
  shown: { scenes: number; photos: number };
  unlisted: { note_id: string; text: string; reason: string }[];
  // Footprints or snowfall, and why.
  variant: { variant: "footprints" | "snowfall"; reason: string };
  checks: FsCheck[];
  // Per photo scene: which types fitted and why this one (#503).
  variety: string[];
  // The reveals (hero, frozen photo, pair) the film plays.
  reveals: number;
  // Every cut the planner tried and which plays.
  runs: FsRunReport[];
  // Set only when no cut fit and the last resort played.
  fallback: FsFallback | null;
  seconds: number;
  limit_seconds: number;
  // The tempos tried, slowest first, and why each failed (#557); empty
  // when the caller gave the tempo.
  tempos: FsTempoTry[];
}

// The last resort when no cut fits the limit (Plan inspector): the
// quests the plan left out (or the whole plan), and how many photos it
// showed below the coverage rule.
export interface FsFallback {
  // Quests the list left out, and whether it went altogether.
  quests_removed: number;
  plan_dropped: boolean;
  photos_below_coverage: number;
}

export interface FsFilmOptions {
  heroScores?: Readonly<Record<string, number>>;
  // Photo summaries (photo_analysis): words the director may not use.
  summaries?: ReadonlyMap<string, string>;
  language?: WrapUpLanguage;
  // The track's tempo; the spec's examples use their own.
  bpm?: number;
}

interface WorkScene extends FsScene {
  line: FsLine | null;
  slot: string | null;
  beats: number;
}

interface Run {
  cut: FsCut;
  scenes: WorkScene[];
  slots: FsSlot[];
  resolved: Map<string, FnSlotResult>;
  dropped: Map<string, string>;
  trims: string[];
  dur: number;
  score: number;
  group: number;
  short: boolean;
  fallback: FsFallback | null;
  // The quests its list writes.
  kept: NonNullable<TripData["quests"]>;
}

// A scene's beats with its line's reading time (engine.js `sceneBeats`).
function sceneBeats(
  s: WorkScene,
  short: boolean,
  quests: number,
  beat: number,
): number {
  let b = fsBaseBeats(s.type, s.photos.length, quests, short);
  const at = FS_LINE_AT[s.type];
  if (s.line && at !== undefined) {
    const need = at + fsReadSeconds(s.line.text) / beat + 0.5;
    b = Math.max(b, Math.ceil(need * 2) / 2);
  }
  return b;
}

// One tempo tried for a film (#557): whether every rule held at it.
export interface FsTempoTry {
  bpm: number;
  ok: boolean;
  // The rules it broke (failed checks, or the last resort).
  why: string[];
}

// The film at the slowest of FS_TEMPOS where every rule holds — its rule
// checks pass and no last resort was needed (#557: 86 bpm by default,
// else 88, 90, then 92, the tempo before). The tempo is the content's
// `bpm`, so the phone and an MP4 export play the same film. Given
// `options.bpm` (the spec's examples), that tempo alone.
export function firstSnowFilm(
  tripData: TripData,
  picks: SlotPicks | null,
  options: FsFilmOptions = {},
): FirstSnowFilm {
  if (options.bpm !== undefined) {
    return firstSnowFilmAt(tripData, picks, options);
  }
  const tried: FsTempoTry[] = [];
  let film: FirstSnowFilm | null = null;
  for (const bpm of FS_TEMPOS) {
    film = firstSnowFilmAt(tripData, picks, { ...options, bpm });
    if (!film.content) return { ...film, tempos: tried };
    const why = [
      ...film.checks.filter((c) => !c.ok).map((c) =>
        c.note ? `${c.rule}: ${c.note}` : c.rule
      ),
      ...(film.fallback ? ["last resort"] : []),
    ];
    tried.push({ bpm, ok: why.length === 0, why });
    if (why.length === 0) break;
  }
  return { ...film!, tempos: tried };
}

function firstSnowFilmAt(
  tripData: TripData,
  picks: SlotPicks | null,
  options: FsFilmOptions = {},
): FirstSnowFilm {
  const bpm = options.bpm ?? FS_BPM;
  const beat = 60 / bpm;
  const base = buildFsBase(tripData, { heroScores: options.heroScores });
  const N = base.photos.length;
  let maxSec = fsLimitSeconds(N);
  const appLanguage = options.language ?? "en";
  const language = fsLanguage(tripData, appLanguage);
  const resolveOptions = (cut: FsCut | null) => ({
    language,
    names: namesOf(tripData),
    guard: skyWordGuard(tripData, options.summaries ?? new Map()),
    // Words the film shows anyway: the memory's name, the captions, the
    // footprints' places.
    shown: [
      tripData.trip.name,
      ...base.photos.map((p) => p.caption ?? ""),
      ...(cut?.multiPlace
        ? cut.scenes.flatMap((s) => s.places ?? []).map((p) => p ?? "")
        : []),
    ],
  });
  const empty: FirstSnowFilm = {
    content: null,
    base,
    cut: null,
    slots: [],
    report: [],
    trims: [],
    shown: { scenes: 0, photos: 0 },
    unlisted: [],
    variant: { variant: base.variant, reason: base.variant_reason },
    checks: [],
    variety: [],
    reveals: 0,
    runs: [],
    fallback: null,
    seconds: 0,
    limit_seconds: maxSec,
    tempos: [],
  };
  if (N === 0) return empty;

  // 1. The note page's line first: its photo stands alone in every cut.
  const noteSlot = buildFsNoteSlot(tripData, base);
  const heartOf = (resolved: Map<string, FnSlotResult>): FsLine | null => {
    const c = resolved.get("note")?.chosen[0];
    return c?.note_id ? { note_id: c.note_id, text: c.text } : null;
  };
  const heart = noteSlot
    ? heartOf(resolveFnSlots([noteSlot], picks, resolveOptions(null)))
    : null;
  const notePhotoId = heart ? fsNotePhoto(tripData, base, heart.note_id) : null;

  // 2. Every grouping, full and short transitions.
  // The plan in the order the list writes it: timed quests by day and
  // time, then the untimed ones in the user's order (at most FS_MAX_QUESTS).
  const planOrder = [...(tripData.quests ?? [])].sort((a, b) =>
    Number(!a.time) - Number(!b.time) ||
    (a.time
      ? a.day_date.localeCompare(b.day_date) || a.time.localeCompare(b.time!)
      : 0)
  ).slice(0, base.quests);
  const runFor = (group: number, short: boolean, hard = false): Run => {
    let kept = planOrder.slice();
    const cut = cutFsFilm(base, group, short, notePhotoId, beat, maxSec);
    const slots = [
      ...(noteSlot ? [noteSlot] : []),
      ...buildFsSlots(tripData, cut, heart?.note_id ?? null, appLanguage),
    ];
    const resolved = resolveFnSlots(slots, picks, resolveOptions(cut));
    const names = fsSceneSlotNames(cut);
    const scenes: WorkScene[] = cut.scenes.map((s, i) => {
      const slot = names.has(i) ? `${names.get(i)}.line` : null;
      const c = slot ? resolved.get(slot)?.chosen[0] : undefined;
      return {
        ...s,
        line: s.type === "note"
          ? heart
          : c?.note_id
          ? { note_id: c.note_id, text: c.text }
          : null,
        slot: s.type === "note" ? "note" : slot,
        beats: 0,
      };
    });
    scenes.push({
      type: "finale",
      chapter: null,
      photos: base.photos.slice(),
      line: null,
      slot: null,
      beats: 0,
    });
    scenes.push({
      type: "ending",
      chapter: null,
      photos: [],
      line: null,
      slot: null,
      beats: 0,
    });
    const trims: string[] = [];
    const dropped = new Map<string, string>();
    const beatsOf = (s: WorkScene) => sceneBeats(s, short, kept.length, beat);
    const total = () => scenes.reduce((a, s) => a + beatsOf(s), 0) * beat;
    // The fit: the costliest lines go first (never the note page's).
    while (total() > maxSec - FIT_MARGIN) {
      let worst: { s: WorkScene; extra: number } | null = null;
      for (const s of scenes) {
        if (!s.line || s.type === "note") continue;
        const extra = beatsOf(s) -
          fsBaseBeats(s.type, s.photos.length, base.quests, short);
        if (extra > 0 && (!worst || extra > worst.extra)) worst = { s, extra };
      }
      if (!worst) break;
      trims.push(`${worst.s.slot}: its line gave way for length`);
      dropped.set(worst.s.slot!, "its line gave way for length");
      worst.s.line = null;
    }
    // Then multi-photo scenes toward their minimum (30+ photos, never below
    // coverage, never the photo its line belongs to).
    const need = fsMustShow(N);
    while (total() > maxSec - FIT_MARGIN) {
      if (N < 30) break;
      const cand = scenes.filter((s) =>
        FS_CAP[s.type] && s.photos.length > FS_CAP[s.type][0] &&
        s.type !== "finale"
      ).sort((a, b) =>
        b.photos.length - a.photos.length
      )[0];
      if (!cand || fsShown(scenes).size - 1 < need) break;
      const keep = (p: FsPhoto) =>
        cand.line !== null &&
        tripData.notes.find((n) => n.id === cand.line!.note_id)?.photo_id ===
          p.id;
      const weakest = cand.photos.filter((p) => !keep(p))
        .sort((a, b) => a.q - b.q)[0];
      if (!weakest) break;
      cand.photos = cand.photos.filter((p) => p !== weakest);
      trims.push(`a ${cand.type} shows one photo fewer for length`);
    }
    // 75 s is a hard limit: the plan shortens a quest at a time — not
    // done ones first, then done ones, the latest first — and goes only
    // when one quest still doesn't fit; then photos below coverage.
    const fallback: FsFallback = {
      quests_removed: 0,
      plan_dropped: false,
      photos_below_coverage: 0,
    };
    // First the cheapest cut: two strips of one chapter become one (no photo
    // is lost; the second strip's lead-in and tail beats go). A strip that
    // carries a line is kept as the first; neighbours never end up as the
    // same type twice in a row.
    while (hard && total() > maxSec - FIT_MARGIN) {
      const strips = scenes.filter((s) => s.type === "strip");
      let pair: [WorkScene, WorkScene] | null = null;
      for (let i = 0; i < strips.length && !pair; i++) {
        for (let j = i + 1; j < strips.length; j++) {
          const a = strips[i], b = strips[j];
          if (a.chapter !== b.chapter) continue;
          if (a.photos.length + b.photos.length > FS_CAP.strip[1]) continue;
          if (a.line && b.line) continue;
          pair = [a, b];
          break;
        }
      }
      if (!pair) break;
      const [a, b] = pair;
      a.photos = [...a.photos, ...b.photos].sort((x, y) => x.t - y.t);
      a.line = a.line ?? b.line;
      a.slot = a.line === b.line && b.line ? b.slot : a.slot;
      scenes.splice(scenes.indexOf(b), 1);
      trims.push("two film strips of one chapter became one for length");
    }
    const list = scenes.find((s) => s.type === "list");
    if (hard && list) {
      const order = [
        ...kept.filter((q) => !q.completed_at).reverse(),
        ...kept.filter((q) => q.completed_at).reverse(),
      ];
      while (total() > maxSec - FIT_MARGIN && kept.length > 1) {
        const q = order.shift()!;
        kept = kept.filter((k) => k !== q);
        fallback.quests_removed++;
        trims.push(`the plan's quest "${q.title}" gave way for length`);
      }
      if (total() > maxSec - FIT_MARGIN) {
        scenes.splice(scenes.indexOf(list), 1);
        kept = [];
        fallback.plan_dropped = true;
        trims.push("the plan gave way for length (no cut fits)");
      }
    }
    while (hard && total() > maxSec - FIT_MARGIN) {
      const cand = scenes.filter((s) =>
        FS_CAP[s.type] && s.photos.length > FS_CAP[s.type][0]
      ).sort((a, b) =>
        b.photos.length - a.photos.length
      )[0];
      if (!cand) break;
      const weakest = cand.photos.slice().sort((a, b) => a.q - b.q)[0];
      cand.photos = cand.photos.filter((p) => p !== weakest);
      if (fsShown(scenes).size < need) fallback.photos_below_coverage++;
      trims.push(
        `a ${cand.type} shows one photo fewer for length (below coverage)`,
      );
    }
    scenes.forEach((s) => s.beats = beatsOf(s));
    const dur = total();
    const types = new Set(scenes.map((s) => s.type));
    const rev = scenes.filter((s) => FS_REVEALS.has(s.type)).length;
    const lines = scenes.filter((s) => s.line).length;
    const score = (dur <= maxSec ? 100 : -dur) + types.size * 2 +
      Math.min(rev, FS_MAX_REVEALS) * 2.5 + lines * 0.5 - group * 1.2 -
      (short ? 1 : 0);
    return {
      cut,
      scenes,
      slots,
      resolved,
      dropped,
      trims,
      dur,
      score,
      group,
      short,
      fallback: hard ? fallback : null,
      kept,
    };
  };
  let runs: Run[] = [];
  const tryAll = () => {
    runs = [];
    for (const group of fsGroupings(base.dayKeys.length)) {
      for (const short of [false, true]) runs.push(runFor(group, short));
    }
    // The best; the first tried on a tie (engine.js sorts stably).
    return runs.reduce((a, b) => (b.score > a.score ? b : a));
  };
  let best = tryAll();
  // Variety rescue (#544): a short film that fits but repeats a photo scene
  // type may run up to FS_VARIETY_RESCUE_SECONDS longer when that is what
  // lets every type play once (the v2 strip is longer). The longer limit is
  // used only when it removes every repeat.
  const repeats = (r: Run) => {
    const types = r.scenes.filter((s) => FS_CAP[s.type] && s.type !== "note")
      .map((s) => s.type);
    return types.length - new Set(types).size;
  };
  if (
    N <= FS_SHORT_FILM_PHOTOS && best.dur <= maxSec && repeats(best) > 0
  ) {
    const baseLimit = maxSec;
    const keep = { best, runs };
    maxSec = baseLimit + FS_VARIETY_RESCUE_SECONDS;
    const wider = tryAll();
    if (wider.dur <= maxSec && repeats(wider) === 0) {
      best = wider;
      best.trims.push(
        `the limit is ${maxSec} s so that every scene type plays once`,
      );
    } else {
      maxSec = baseLimit;
      best = keep.best;
      runs = keep.runs;
    }
  }
  // No cut fits: 75 s is a hard limit, so the best one gives up the plan,
  // then photos below coverage.
  if (best.dur > maxSec) {
    // Every cut gives up the least it can; the one that loses the fewest
    // photos below coverage, then the least plan, wins (the score breaks ties).
    const loss = (r: Run) =>
      (r.fallback?.photos_below_coverage ?? 0) * 1000 +
      (r.fallback?.plan_dropped ? 100 : 0) +
      (r.fallback?.quests_removed ?? 0);
    const hards = runs.map((r) => runFor(r.group, r.short, true));
    best = hards.reduce((a, b) =>
      loss(b) < loss(a) || (loss(b) === loss(a) && b.score > a.score) ? b : a
    );
  }

  // 4. Short films stretch toward their floor.
  const floor = fsFloorSeconds(N);
  let stretch = 1;
  if (best.dur < floor) stretch = Math.min(FS_MAX_STRETCH, floor / best.dur);
  const fixed = new Set<FsSceneType>(["opening", "ending", "finale", "list"]);
  // Every scene is whole or half beats (engine.js `finish`).
  const raw = best.scenes.map((s) => s.beats * stretch);
  best.scenes.forEach((s, i) => {
    if (!fixed.has(s.type)) s.beats = Math.round(raw[i] * 2) / 2;
  });
  // Rounding up never takes the film past its limit.
  if (best.scenes.reduce((a, s) => a + s.beats, 0) * beat > maxSec) {
    best.scenes.forEach((s, i) => {
      if (!fixed.has(s.type)) s.beats = Math.floor(raw[i] * 2) / 2;
    });
  }
  if (stretch > 1) {
    best.trims.push(
      `stretched ×${stretch.toFixed(2)} toward ${floor} s (a short film)`,
    );
  }
  const scenes = best.scenes;
  const seconds = Math.round(
    scenes.reduce((a, s) => a + s.beats, 0) * beat * 100,
  ) / 100;
  const chapters = best.cut.chapters;
  // Each part's time of day (#561), from its photos' local hours.
  const fsPhotoById = new Map(tripData.photos.map((p) => [p.id, p]));
  const fsStretches = partStretches(
    tripData,
    chapters.map((c) => ({
      days: c.part === null ? c.dayKeys : [c.dayKeys[0]],
      photos: c.photos.flatMap((p) => fsPhotoById.get(p.id) ?? []),
    })),
  );
  const counter = (ch: number) =>
    `${String(ch + 1).padStart(2, "0")} / ${
      String(Math.max(1, chapters.length)).padStart(2, "0")
    }`;
  const titleOf = (k: number) =>
    best.resolved.get(`ch${k + 1}.title`)?.chosen[0]?.text ?? null;

  const start = tripData.trip.start_date;
  const quests = best.kept.map((q) => ({
    text: q.title,
    time: q.time ? q.time.slice(0, 5) : null,
    done: !!q.completed_at,
    day: start && q.day_date ? dayNumber(start, q.day_date) : null,
  }));
  const checks = fsChecks(scenes, base, seconds, beat, best.fallback);
  const reveals = scenes.filter((s) => FS_REVEALS.has(s.type)).length;
  const content: FirstSnowContent = {
    fs_version: FS_VERSION,
    source: picks ? "director" : "code",
    bpm,
    title: tripData.trip.name,
    first_name: firstNameOf(tripData.username),
    language,
    start_date: tripData.trip.start_date,
    end_date: tripData.trip.end_date,
    variant: base.variant,
    multi_day: base.multiDay,
    counts: {
      days: inclusiveDayCount(
        tripData.trip.start_date,
        tripData.trip.end_date,
      ) ?? base.dayKeys.length,
      photos: tripData.photos.length,
      notes: tripData.notes.filter((n) => n.content.trim()).length,
      places: base.places,
    },
    chapters: chapters.map((c, k) => ({
      first_day: c.days[0],
      last_day: c.days[c.days.length - 1],
      part: c.part,
      stretch: c.part === null ? null : fsStretches[k] ?? null,
      title: best.cut.showTransitions ? titleOf(k) : null,
    })),
    quests,
    scenes: scenes.map((s) => ({
      type: s.type,
      chapter: s.chapter,
      beats: s.beats,
      photo_ids: s.type === "finale" ? [] : s.photos.map((p) => p.id),
      ...(FS_LINE_AT[s.type] !== undefined ? { line: s.line } : {}),
      ...(s.places ? { places: s.places } : {}),
      ...(s.tod ? { tod: s.tod } : {}),
      ...(s.frozenIdx !== undefined ? { frozen_idx: s.frozenIdx } : {}),
      ...(s.type === "hero" && s.chapter !== null
        ? { counter: counter(s.chapter) }
        : {}),
      ...(s.montage ? { montage: true as const } : {}),
    })),
    finale_photo_ids: base.photos.map((p) => p.id),
    photo_scores: Object.fromEntries(
      base.photos.map((p) => [p.id, options.heroScores?.[p.id] ?? 3]),
    ),
    seconds,
  };
  const shownIds = fsShown(scenes);
  const shownNotes = new Set(
    scenes.flatMap((s) => s.line ? [s.line.note_id] : []),
  );
  return {
    content,
    base,
    cut: best.cut,
    slots: best.slots,
    report: best.slots.map((s) => {
      const r = best.resolved.get(s.slot)!;
      const pick = picks?.[s.slot];
      const gone = best.dropped.get(s.slot);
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
    trims: best.trims,
    shown: { scenes: shownIds.size, photos: N },
    unlisted: fsUnshownNotes(tripData, best.cut, best.slots, shownNotes),
    variant: { variant: base.variant, reason: base.variant_reason },
    checks,
    variety: fsVariety(scenes),
    reveals,
    runs: runs.map((r) => ({
      group: r.cut.group,
      short: r.cut.short,
      seconds: Math.round(r.dur * 100) / 100,
      score: Math.round(r.score * 100) / 100,
      // The last resort re-cuts the best run: still that run.
      chosen: r.group === best.group && r.short === best.short,
    })),
    fallback: best.fallback,
    seconds,
    limit_seconds: maxSec,
    tempos: [],
  };
}

function dayNumber(start: string, date: string): number {
  const ms = Date.parse(`${date}T00:00:00Z`) -
    Date.parse(`${start}T00:00:00Z`);
  return Math.round(ms / 86_400_000) + 1;
}

// The spec's rule checks (engine.js `validate`), plus the issue's: no
// repeated photo in a montage, every photo in the finale.
export function fsChecks(
  scenes: readonly (FsScene & { beats: number })[],
  base: FsBase,
  seconds: number,
  _beat: number,
  fallback: FsFallback | null = null,
): FsCheck[] {
  const out: FsCheck[] = [];
  out.push({
    rule: "No scene type twice in a row",
    ok: scenes.every((s, i) =>
      !i || fsFamily(s.type) !== fsFamily(scenes[i - 1].type)
    ),
  });
  const reveals = scenes.filter((s) => FS_REVEALS.has(s.type)).length;
  out.push({
    rule: `Reveals: ${reveals} (≤ ${FS_MAX_REVEALS}, never back to back)`,
    ok: reveals <= FS_MAX_REVEALS &&
      scenes.every((s, i) =>
        !i || !(FS_REVEALS.has(s.type) && FS_REVEALS.has(scenes[i - 1].type))
      ),
  });
  const N = base.photos.length;
  const shown = fsShown(scenes).size;
  const finale = scenes.find((s) => s.type === "finale");
  out.push({
    rule: N < 30
      ? "Every photo in a scene"
      : "At least 70 % of the photos in scenes",
    ok: shown >= fsMustShow(N),
    // The last resort says so: "Coverage below rule: 26/30, film too long".
    note: shown < fsMustShow(N) && fallback?.photos_below_coverage
      ? `Coverage below rule: ${shown}/${fsMustShow(N)}, film too long`
      : `${shown} / ${N}`,
  });
  out.push({
    rule: "Every photo in the finale",
    ok: !!finale && base.photos.every((p) => finale.photos.includes(p)),
    note: `${finale?.photos.length ?? 0} / ${N}`,
  });
  out.push({
    rule: "No photo twice in a film strip or montage",
    ok: scenes.filter((s) => s.type === "strip").every((s) =>
      new Set(s.photos.map((p) => p.id)).size === s.photos.length
    ),
  });
  out.push({
    rule: `Length ≤ ${FS_MAX_SECONDS} s`,
    ok: seconds <= FS_MAX_SECONDS + 0.01,
    note: `${seconds.toFixed(1)} s`,
  });
  out.push({
    rule: "Note page at most once",
    ok: scenes.filter((s) => s.type === "note").length <= 1,
  });
  return out;
}

const MOMENTS = new Set<FsSceneType>([
  "hero",
  "frozen",
  "pair",
  "scattered",
  "icicle",
  "strip",
  "window",
  "warm",
]);

// "icicle · chapter 2: fits icicle/strip/window … → icicle: not used yet"
// for every photo scene, in film order (#503, Plan inspector).
export function fsVariety(scenes: readonly FsScene[]): string[] {
  return scenes.filter((s) => MOMENTS.has(s.type)).map((s) =>
    `${s.type} · chapter ${(s.chapter ?? 0) + 1}: ${
      s.why ?? "made by the rhythm rules"
    }`
  );
}
