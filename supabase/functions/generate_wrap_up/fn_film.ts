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
import { sameLine } from "./neon_night.ts";

type Photo = TripData["photos"][number];
import type { WrapUpLanguage } from "./language.ts";
import { inclusiveDayCount } from "./assemble.ts";
import { namesOf, noteAnchors, type SlotPicks } from "./film_slots.ts";
import { WRAP_UP_LIMITS } from "./wrap_up_limits.ts";
import { dayNumberOf, firstNameOf } from "./sky_story.ts";
import { skyWordGuard } from "./sky_slots.ts";
import {
  buildFnSkeleton,
  FN_ALL_SHOWN_BELOW,
  FN_MAX_SINGLES_IN_A_ROW,
  FN_MIN_SHOWN,
  FN_PRIORITY,
  FN_STRIP_MAX,
  type FnSceneType,
  type FnSkeleton,
  type FnSkeletonScene,
  type FnTod,
  todOf,
} from "./fn_skeleton.ts";
import {
  buildFnSlots,
  FN_TITLE_CHARS,
  fnHoldsLine,
  fnLanguage,
  fnNoteGroups,
  fnNoteScenes,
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

// How many film photos a film of [photos] shows in scenes at least (#500):
// every one below FN_ALL_SHOWN_BELOW, else FN_MIN_SHOWN of them.
export function fnMustShow(photos: number): number {
  return photos < FN_ALL_SHOWN_BELOW
    ? photos
    : Math.ceil(photos * FN_MIN_SHOWN);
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
  // A clothesline's, a campfire's, the note page's and (#500) a hero's
  // without a caption line, or null.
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
  // Per moment scene: which types fitted its photos and why this one
  // (#503).
  variety: string[];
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
  // Its type as the cut chose it (#503), before the rhythm and length
  // rules.
  chosenType?: FnSceneType;
  // A hero that would hold its day's line but for the line rule (#503):
  // the trims keep it as if it did — the rule drops the line, not the
  // scene.
  heldLine?: boolean;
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

  // Scenes a note's line would go to but for the line rule (#503).
  const loose = new Set(
    [...fnNoteScenes(tripData, skeleton, false).values()].filter((
      i,
    ): i is number => i !== null),
  );

  // A day page is never blank (#505): with no usable title, the day's
  // place, then the memory's name — each the first time it would show
  // words the film doesn't show yet, else the place (the day's stamp tells
  // the pages apart).
  const fallbacks = new Map<string, string>();
  const usedWords = [...resolved.values()].flatMap((r) =>
    r.chosen.map((c) => c.text)
  );
  const fallbackTitle = (slot: string, group: number): string | null => {
    const place = skeleton.groups[group]?.stop.name?.trim() || null;
    const name = tripData.trip.name?.trim() || null;
    const fits = (t: string | null) => !!t && [...t].length <= FN_TITLE_CHARS;
    const fresh = (t: string | null) =>
      fits(t) && !usedWords.some((u) => sameLine(u, t!));
    const [t, why] = fresh(place)
      ? [place, "the day's place"]
      : fresh(name)
      ? [name, "the memory's name"]
      : fits(place) || !fits(name) && place
      ? [place, "the day's place, again"]
      : [name, "the memory's name, again"];
    if (!t) return null;
    usedWords.push(t);
    fallbacks.set(slot, `no usable title: ${why}`);
    return t;
  };

  // The skeleton's scenes with their words.
  let ch = 0;
  let cf = 0;
  let h = 0;
  let list: WorkScene[] = skeleton.scenes.map((s) => {
    const w: WorkScene = {
      ...s,
      beats: 0,
      title: null,
      line: null,
      slots: [],
      chosenType: s.type,
    };
    if (s.type === "daytrans") {
      const slot = `d${s.group + 1}.title`;
      w.title = wordOf(slot)?.text ?? fallbackTitle(slot, s.group);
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
    } else if (fnHoldsLine(s)) {
      const name = `h${++h}`;
      w.line = lineOf(`${name}.line`);
      w.slots = [`${name}.line`];
    }
    return w;
  });
  skeleton.scenes.forEach((s, i) => {
    if (fnHoldsLine(s) && !list[i].line && loose.has(i)) {
      list[i].heldLine = true;
    }
  });

  const trims: string[] = [];
  const dropped = new Map<string, string>();
  const drop = (s: WorkScene, why: string) => {
    for (const slot of s.slots) dropped.set(slot, why);
  };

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
      // After the group's first one or two moments — never next to a scene
      // showing its photo (#500): another place in the group, else a hero
      // of that photo gives way (the page shows it).
      const shows = (i: number) => list[i]?.photos.includes(photo) ?? false;
      const at = [
        Math.min(local, 2),
        ...Array.from(
          { length: local + 1 },
          (_, k) => k,
        ),
      ].map((k) => d + 1 + k).find((i) => !shows(i - 1) && !shows(i));
      // A hero carrying its day's line on that photo takes another now,
      // while the day's strips and boards are all there (#500).
      for (const x of list) {
        if (
          x.group === group && isSingle(x) && x.line && x.photos[0] === photo
        ) rephoto(list, x, photo);
      }
      let pos = at ?? d + 1 + Math.min(local, 2);
      if (at === undefined) {
        for (const i of [pos, pos - 1]) {
          const x = list[i];
          if (
            x && x.group === group &&
            (x.type === "hero" || x.type === "lake") &&
            x.photos[0] === photo
          ) {
            if (rephoto(list, x, photo)) {
              trims.push("a hero of the note page's photo takes another");
              continue;
            }
            drop(x, "its photo is the note page's");
            trims.push("a hero of the note page's photo gave way to it");
            list.splice(i, 1);
            if (i < pos) pos--;
          }
        }
      }
      list.splice(pos, 0, {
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
        const cap = s.photos[0].caption?.trim() || s.line?.text;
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
    for (let pass = 0; pass < 8; pass++) {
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
        const cap = a.type === "filmstrip"
          ? FN_STRIP_MAX
          : a.type === "campfire"
          ? 4
          : 8;
        // Two that would overflow when merged (#500: photos would leave
        // the scenes): the second moves to another place in its group.
        if (a.photos.length + b.photos.length > cap) {
          const from = l.findIndex((s) =>
            s.type === "daytrans" && s.group === b.group
          );
          const rest = l.filter((_, k) => k !== i);
          const slots: number[] = [];
          // Only when leaving doesn't make a pair of its own.
          const leaves = l[i + 1]?.type !== a.type;
          for (let k = from + 1; leaves && k <= rest.length; k++) {
            if (k > from + 1 && rest[k - 1].group !== b.group) break;
            if (
              rest[k - 1].type !== b.type &&
              (k >= rest.length || rest[k].type !== b.type)
            ) slots.push(k);
          }
          const to = slots.sort((x, y) => Math.abs(x - i) - Math.abs(y - i))[0];
          if (to !== undefined) {
            rest.splice(to, 0, b);
            l.splice(0, l.length, ...rest);
            i = 0;
            continue;
          }
          // Nowhere to move: one of them plays as the other kind of
          // photo scene (a board of 6 or fewer as a strip, a strip as a
          // board; never the blanket), else a board too big for a strip
          // splits into a board of 4 and a strip, the strip on the side of
          // the other (the blanket stays a board).
          const kindFor = (x: WorkScene): FnSceneType | null => {
            const k = l.indexOf(x);
            const kind: FnSceneType | null = x.must
              ? null
              : x.type === "specimen"
              ? (x.photos.length <= FN_STRIP_MAX ? "filmstrip" : null)
              : x.type === "filmstrip"
              ? "specimen"
              : null;
            return kind && l[k - 1]?.type !== kind && l[k + 1]?.type !== kind
              ? kind
              : null;
          };
          const retype = [b, a].find((x) => kindFor(x));
          if (retype) {
            const kind = kindFor(retype)!;
            trims.push(`a ${retype.type} plays as a ${kind}: two in a row`);
            retype.type = kind;
            retype.beats = durOf(retype);
            continue;
          }
          const split = [b, a].find((x) =>
            x.type === "specimen" && x.photos.length >= 7
          );
          if (split) {
            const k = l.indexOf(split);
            const board = split === b
              ? split.photos.slice(-4)
              : split.photos.slice(0, 4);
            const rest = split.photos.filter((p) => !board.includes(p));
            const strip: WorkScene = {
              ...split,
              type: "filmstrip",
              photos: rest,
              line: null,
              slots: [],
              must: false,
            };
            strip.beats = durOf(strip);
            split.photos = board;
            split.beats = durOf(split);
            l.splice(split === b ? k : k + 1, 0, strip);
            trims.push("a board split into a strip and a board: two in a row");
            continue;
          }
        }
        if (
          a.type === "filmstrip" || a.type === "specimen" ||
          a.type === "campfire"
        ) {
          a.photos = a.photos.concat(b.photos).slice(0, cap);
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

  // 2. The ceiling: the weakest optional scenes go — never below the
  // photos a film must show in scenes (#500: all under 30 photos, else
  // 70 %; a scene's photos fold into a strip or board of its day with room
  // instead), and never a day's only line besides the note page.
  const filmPhotos = skeleton.photos.length;
  const limit = fnLimitSeconds(filmPhotos);
  const mustShow = fnMustShow(filmPhotos);
  const shownBy = (l: readonly WorkScene[]) =>
    new Set(
      l.filter((s) => s.type !== "finale").flatMap((s) =>
        s.photos.map((p) => p.id)
      ),
    );
  const ROOM: Partial<Record<FnSceneType, number>> = {
    filmstrip: FN_STRIP_MAX,
    specimen: 8,
  };
  // Where [s]'s photos shown nowhere else could go instead, or null.
  const foldFor = (s: WorkScene) => {
    const others = shownBy(list.filter((x) => x !== s));
    const lost = s.photos.filter((p) => !others.has(p.id));
    if (lost.length === 0) return { into: null, lost };
    // Its day's strip or board with room, else the roll in place of
    // frames shown elsewhere.
    const roll = list.find((x) => x.type === "roll" && x !== s);
    const into =
      list.find((x) =>
        x !== s && x.group === s.group && x.group >= 0 &&
        ROOM[x.type] !== undefined &&
        x.photos.length + lost.length <= ROOM[x.type]!
      ) ??
        (roll &&
            roll.photos.filter((p) => others.has(p.id) && !rollOnly(p, roll))
                .length >= lost.length
          ? roll
          : null);
    return { into, lost };
  };
  // A roll frame no other scene shows.
  const rollOnly = (p: Photo, roll: WorkScene) =>
    !list.some((x) =>
      x !== roll && x.type !== "finale" && x.photos.includes(p)
    );
  const lined = (s: WorkScene) => !!s.line || !!s.heldLine;
  const soleLine = (s: WorkScene) =>
    s.type !== "note" && lined(s) &&
    !list.some((x) =>
      x !== s && x.type !== "note" && x.group === s.group && lined(x)
    );
  while (total(list) > limit + 1e-9) {
    const prioritized = (s: WorkScene) => FN_PRIORITY[s.type] !== undefined;
    const shownNow = shownBy(list).size;
    const optional = list.map((s, i) => ({ s, i })).filter((o) => {
      if (
        !prioritized(o.s) || o.s.type === "note" || o.s.must ||
        soleLine(o.s) ||
        list.filter((x) => x.group === o.s.group && prioritized(x)).length <= 1
      ) return false;
      if (makesSingleRun(list, o.i)) return false;
      const { into, lost } = foldFor(o.s);
      return into !== null || shownNow - lost.length >= mustShow;
    });
    if (optional.length === 0) {
      const dt = list.find((s) => s.type === "daytrans" && s.beats > 4) ??
        list.find((s) => s.type === "chapter" && s.beats > 7);
      if (!dt) {
        // The last resort (#561, as First Snow's): the plan, when every
        // other step is spent and the film still runs past 75 s.
        const plan = list.findIndex((s) => s.type === "plan");
        if (plan < 0) break;
        list.splice(plan, 1);
        trims.push("the plan left out: the film still ran past its limit");
        list = fixRepeats(list);
        continue;
      }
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
    const { into, lost } = foldFor(gone);
    drop(gone, "scene left out for length");
    if (into && lost.length > 0) {
      const out = into.type === "roll"
        ? new Set(
          into.photos.filter((p) => !rollOnly(p, into) && !lost.includes(p))
            .sort((a, b) => skeleton.rank(a) - skeleton.rank(b))
            .slice(0, lost.length),
        )
        : new Set<Photo>();
      into.photos = [...into.photos.filter((p) => !out.has(p)), ...lost]
        .sort((a, b) =>
          skeleton.photos.indexOf(a) - skeleton.photos.indexOf(b)
        );
      into.beats = durOf(into);
    }
    trims.push(
      `${gone.type}${
        gone.group >= 0 ? ` of day group ${gone.group + 1}` : ""
      } left out for length${
        into && lost.length > 0 ? `, its photos join the ${into.type}` : ""
      }`,
    );
    list.splice(optional[0].i, 1);
    list = fixRepeats(list);
  }

  // No photo in two scenes back to back (#500), after the moves above.
  unstick(list, skeleton, drop, trims, durOf);
  // The roll takes the photos no scene shows (#500), in place of frames
  // shown elsewhere — never next to their own scene.
  const roll = list.find((s) => s.type === "roll");
  if (roll) {
    const k = list.indexOf(roll);
    const near = new Set(
      [list[k - 1], list[k + 1]].flatMap((s) =>
        s && s.type !== "finale" && s.type !== "opening" ? s.photos : []
      ),
    );
    const elsewhere = shownBy(list.filter((s) => s !== roll));
    const missing = skeleton.photos.filter((p) =>
      !elsewhere.has(p.id) && !roll.photos.includes(p) && !near.has(p)
    );
    const swappable = roll.photos.filter((p) => elsewhere.has(p.id))
      .sort((a, b) => skeleton.rank(a) - skeleton.rank(b));
    const out = new Set(swappable.slice(0, missing.length));
    if (out.size > 0) {
      roll.photos = [
        ...roll.photos.filter((p) => !out.has(p)),
        ...missing.slice(0, out.size),
      ].sort((a, b) => skeleton.photos.indexOf(a) - skeleton.photos.indexOf(b));
      trims.push(`the roll shows ${out.size} photo(s) no scene shows`);
    }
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
  const checks = fnChecks(
    list,
    skeleton,
    seconds,
    fnNoteGroups(tripData, skeleton),
    slots.filter((s) => s.kind === "line").map((s) => ({
      group: s.group,
      chosen: (resolved.get(s.slot)?.chosen.length ?? 0) > 0,
    })),
  );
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
        ...(s.type === "chapter" || s.type === "campfire" ||
            s.type === "note" || (s.line && fnHoldsLine(s))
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
        reason: gone
          ? `${r.reason}; ${gone}: not shown`
          : fallbacks.has(s.slot)
          ? `${r.reason}; ${fallbacks.get(s.slot)}`
          : r.reason,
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
    variety: fnVariety(list),
    seconds,
    limit_seconds: limit,
  };
}

// A hero showing the note page's photo next to it: when it carries a line
// it takes another photo without a caption from a strip or board of its
// group with photos to spare (#500); false when there is none.
function rephoto(list: WorkScene[], hero: WorkScene, avoid: Photo): boolean {
  if (!hero.line) return false;
  const near = new Set(
    [list[list.indexOf(hero) - 1], list[list.indexOf(hero) + 1]].flatMap((
      s,
    ) => s?.type === "finale" ? [] : s?.photos ?? []),
  );
  for (const s of list) {
    if (s.group !== hero.group || s === hero) continue;
    if (s.photos.length <= (FEWEST[s.type] ?? Infinity)) continue;
    const p = s.photos.find((x) =>
      x !== avoid && !x.caption?.trim() && !near.has(x)
    );
    if (!p) continue;
    s.photos = s.photos.filter((x) => x !== p);
    hero.photos = [p];
    return true;
  }
  return false;
}

// The fewest photos a scene plays with.
const FEWEST: Partial<Record<FnSceneType, number>> = {
  chapter: 3,
  specimen: 3,
  filmstrip: 2,
  campfire: 2,
};

const isSingle = (s: { type: FnSceneType }) =>
  s.type === "hero" || s.type === "lake";

// Whether leaving out scene [i] puts more than FN_MAX_SINGLES_IN_A_ROW
// heroes in a row (#500).
function makesSingleRun(list: readonly WorkScene[], i: number): boolean {
  if (isSingle(list[i])) return false;
  let run = 0;
  for (let k = i - 1; k >= 0 && isSingle(list[k]); k--) run++;
  for (let k = i + 1; k < list.length && isSingle(list[k]); k++) run++;
  return run > FN_MAX_SINGLES_IN_A_ROW;
}

// Neighbours that share a photo (#500): the roll trades it for one shown
// elsewhere; the note page moves to another place in its group, else a hero
// of its photo gives way.
function unstick(
  list: WorkScene[],
  skeleton: FnSkeleton,
  drop: (s: WorkScene, why: string) => void,
  trims: string[],
  durOf: (s: WorkScene) => number,
) {
  const ends = new Set<FnSceneType>(["opening", "closing", "finale"]);
  const shares = (a?: WorkScene, b?: WorkScene) =>
    !!a && !!b && !ends.has(a.type) && !ends.has(b.type) &&
    a.photos.some((p) => b.photos.includes(p));
  for (let guard = 0; guard < 20; guard++) {
    const i = list.findIndex((s, k) => k > 0 && shares(list[k - 1], s));
    if (i < 0) return;
    const pair = [list[i - 1], list[i]];
    const roll = pair.find((s) => s.type === "roll");
    if (roll) {
      const k = list.indexOf(roll);
      const near = new Set(
        [list[k - 1], list[k + 1]].flatMap((s) =>
          s && !ends.has(s.type) ? s.photos : []
        ),
      );
      const spare = skeleton.photos.filter((p) =>
        !near.has(p) && !roll.photos.includes(p) && p !== skeleton.cover
      ).sort((a, b) => skeleton.rank(a) - skeleton.rank(b));
      roll.photos = roll.photos.flatMap((p) =>
        near.has(p) ? (spare.length ? [spare.shift()!] : []) : [p]
      ).sort((a, b) => skeleton.photos.indexOf(a) - skeleton.photos.indexOf(b));
      continue;
    }
    const note = pair.find((s) => s.type === "note");
    if (!note) return;
    const other = pair.find((s) => s !== note)!;
    const rest = list.filter((s) => s !== note);
    const from = rest.findIndex((s) =>
      s.type === "daytrans" && s.group === note.group
    );
    let to: number | undefined;
    // Only when leaving doesn't join its neighbours into a repeat or a run
    // of heroes.
    const at = list.indexOf(note);
    const leaves = list[at - 1]?.type !== list[at + 1]?.type &&
      !makesSingleRun(list, at);
    for (let k = from + 1; leaves && k <= rest.length; k++) {
      if (k > from + 1 && rest[k - 1].group !== note.group) break;
      if (
        !shares(rest[k - 1], note) && !shares(rest[k], note) &&
        rest[k - 1].type !== "note" && rest[k]?.type !== "note"
      ) {
        to = k;
        break;
      }
    }
    if (to !== undefined) {
      rest.splice(to, 0, note);
      list.splice(0, list.length, ...rest);
      continue;
    }
    if (isSingle(other) && other.photos.length === 1) {
      if (rephoto(list, other, note.photos[0])) {
        trims.push("a hero of the note page's photo takes another");
        continue;
      }
      drop(other, "its photo is the note page's");
      trims.push("a hero of the note page's photo gave way to it");
      list.splice(list.indexOf(other), 1);
      continue;
    }
    // Nowhere else to go: the scene beside it lets the note page show the
    // photo, when it keeps enough of its own.
    if (other.photos.length > (FEWEST[other.type] ?? Infinity)) {
      other.photos = other.photos.filter((p) => !note.photos.includes(p));
      other.beats = durOf(other);
      trims.push(`the note page's photo leaves the ${other.type} beside it`);
      continue;
    }
    // A strip or campfire of two: its other photo plays as a hero.
    if (
      (other.type === "filmstrip" || other.type === "campfire") &&
      other.photos.length === 2
    ) {
      trims.push(`the note page's photo leaves the ${other.type} beside it`);
      other.type = "hero";
      other.photos = other.photos.filter((p) => !note.photos.includes(p));
      // Its line stays under the print when the photo has no caption.
      if (!fnHoldsLine(other)) {
        drop(other, "its other photo plays as a hero");
        other.line = null;
        other.slots = [];
      }
      other.beats = durOf(other);
      continue;
    }
    // A chapter or specimen page already at its fewest photos holds the note
    // page's photo, and the day group has nowhere else for the note (#577:
    // with no Always picks restricting the photos, a short day group can be
    // just that chapter and the note). The rule wins: the note page gives way.
    if (other.photos.length <= (FEWEST[other.type] ?? Infinity)) {
      drop(note, "its photo is the only one its neighbour has");
      trims.push(`the note page gave way: its photo is the ${other.type}'s`);
      list.splice(list.indexOf(note), 1);
      continue;
    }
    return;
  }
}

// The spec's rule checks (the prototype's `checkRules`), for the inspector
// and the tests.
function fnChecks(
  list: readonly WorkScene[],
  skeleton: FnSkeleton,
  seconds: number,
  noteGroups: ReadonlyMap<string, number | null>,
  // Each line slot's group and whether it had a line to show.
  lineSlots: readonly { group: number | null; chosen: boolean }[],
): FnCheck[] {
  const out: FnCheck[] = [];
  out.push({
    rule: "No scene type twice in a row",
    ok: list.every((x, i) => !i || x.type !== list[i - 1].type),
  });
  const single = (x: WorkScene) => x.type === "hero" || x.type === "lake";
  out.push({
    rule: `At most ${FN_MAX_SINGLES_IN_A_ROW} single-photo scenes in a row`,
    ok: list.every((_, i) =>
      i < FN_MAX_SINGLES_IN_A_ROW ||
      !list.slice(i - FN_MAX_SINGLES_IN_A_ROW, i + 1).every(single)
    ),
  });
  out.push({
    rule: "No photo in two scenes back to back",
    ok: list.every((x, i) =>
      !i || x.type === "finale" || list[i - 1].type === "finale" ||
      !x.photos.some((p) => list[i - 1].photos.includes(p))
    ),
  });
  const shown = new Set(
    list.filter((x) => x.type !== "finale").flatMap((x) =>
      x.photos.map((p) => p.id)
    ),
  ).size;
  const must = fnMustShow(skeleton.photos.length);
  out.push({
    rule: skeleton.photos.length < FN_ALL_SHOWN_BELOW
      ? "Every photo in a scene"
      : `At least ${Math.round(FN_MIN_SHOWN * 100)} % of the photos in scenes`,
    ok: shown >= must,
    note: `${shown} / ${skeleton.photos.length}`,
  });
  // A day's line is lost when a slot of its group had one and no scene
  // shows a line now; a day whose notes have nothing left to show (every
  // line already in the film, or no photo without a caption) is noted.
  const withNotes = new Set(
    [...noteGroups.values()].filter((g): g is number => g !== null),
  );
  const lined = new Set(
    list.filter((x) => x.type !== "note" && x.line).map((x) => x.group),
  );
  // (A day whose one photo is the note page's has no other scene for it.)
  const lost = [...withNotes].filter((g) =>
    !lined.has(g) && lineSlots.some((s) => s.group === g && s.chosen) &&
    list.some((x) => x.group === g && x.type !== "note" && x.photos.length)
  );
  const quiet = [...withNotes].filter((g) =>
    !lined.has(g) && !lost.includes(g)
  );
  out.push({
    rule: "Every day group with notes shows a line besides the note page",
    ok: lost.length === 0,
    note: lost.length
      ? `lost on day group ${lost.map((g) => g + 1).join(", ")}`
      : quiet.length
      ? `nothing left to show on day group ${
        quiet.map((g) => g + 1).join(", ")
      }`
      : undefined,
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
    rule: "Single photo ≤ 3 s unless its caption or line needs reading time",
    ok: list.filter((x) => x.type === "hero" || x.type === "lake").every((x) =>
      x.beats * FN_BEAT <=
        Math.max(
            3,
            fnReadSeconds(x.photos[0].caption?.trim() || x.line?.text) + 0.4,
          ) +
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

const MOMENTS = new Set<FnSceneType>([
  "chapter",
  "specimen",
  "filmstrip",
  "campfire",
  "hero",
  "lake",
]);

// "specimen · day 2: fits chapter/specimen/filmstrip … → specimen: not
// used yet" for every moment scene, in film order (#503, Plan inspector).
export function fnVariety(list: readonly WorkScene[]): string[] {
  return list.filter((s) => MOMENTS.has(s.type)).map((s) => {
    const at = `${s.type} · day ${s.group + 1}`;
    const why = s.why ??
      (s.lineKeep
        ? "a hero for its day's note line"
        : "made by the rhythm or length rules");
    const changed = s.chosenType && s.chosenType !== s.type
      ? ` — was ${s.chosenType}, changed by the rhythm or length rules`
      : "";
    return `${at}: ${why}${changed}`;
  });
}
