// Field Notes' words, picked from code's candidates (#495, as Sky's #463,
// Neon's #454 and Golden Vows' #458).
//
// The scenes are cut by code (fn_skeleton.ts). Each place that shows words
// is a slot with up to MAX_SLOT_CANDIDATES candidates, each with a stable
// id; the director only picks ids (pick_field_notes_lines) and may write a
// day or chapter title of its own. Anything else takes the slot's top
// candidate; nothing is rewritten.
//
// Slots:
// - note: the field notes page, once a film — a line of any note (one line
//   of every note stays listed). The page plays in that note's day group,
//   on the note's photo (fn_film.ts).
// - dK.title (≤ 32): day group K's transition — names the day: its place
//   (camp variant only: the route map already writes it), a caption that
//   names something, a name or phrase of its notes its photos show. Never
//   the memory's name, a clock time or "Day N"; nothing fits → none (the
//   DAY stamp alone).
// - chK.title (≤ 32): clothesline K's title, as a day title, from its
//   photos.
// - chK.line: a line of a note that belongs to clothesline K — the note's
//   own photo's scene, else the scene of its group whose photos it was
//   written among (#456, a hard filter).
// - cfK.line (≤ 70): a campfire's line, by the same rule.
// - hK.line (≤ 64): a line under hero K whose photo has no caption (#500),
//   by the same rule — so a day of single photos still shows its notes.
// Captions are the user's as written: a hero, a print or a frame shows its
// own (never its time), so they're no slots. The opening and the closing
// show the memory's name, dates and counts: no slots.

import type { TripData } from "./gather.ts";
import type { ToolDefinition } from "./anthropic_tool.ts";
import type { WrapUpLanguage } from "./language.ts";
import {
  excerptScore,
  isCleanClause,
  isDrugReference,
  isGeneric,
  isMeasurement,
  lineThemeFor,
  sentencesOf,
} from "./excerpts.ts";
import {
  choose,
  freeTextProblem,
  hash,
  isBackfilled,
  isNameOnly,
  lineFitsHour,
  linesOf,
  matchesPhotos,
  namePhrases,
  namesOf,
  nearestDayChapter,
  norm,
  notAName,
  noteAboutDay,
  noteBelongsToPhoto,
  noteLineId,
  notePhrases,
  noteScene,
  type PhotoWords,
  photoWords,
  placeOf,
  scopedId,
  type SlotCandidate,
  type SlotChosen,
  type SlotPicks,
  TIER_BONUS,
  titleText,
  topDistinct,
  type WordGuard,
  writtenLanguage,
} from "./film_slots.ts";
import { repeatsTitle, sameLine } from "./neon_night.ts";
import { tripLogicalDays } from "./logical_day.ts";
import { skyWordsProblem } from "./sky_slots.ts";
import type { FnSkeleton } from "./fn_skeleton.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

// A title's most characters: one handwritten line at its smallest size.
export const FN_TITLE_CHARS = 32;
// The field notes page holds up to 4 lines of large handwriting.
export const FN_NOTE_CHARS = 90;
// A clothesline's line sits on a slip under the title.
export const FN_CHAPTER_LINE_CHARS = 90;
// A campfire's line sits on a slip at the top (spec §8.3.5).
export const FN_CAMPFIRE_LINE_CHARS = 70;
// A hero's line is written under the print, where a caption goes (#500).
export const FN_HERO_LINE_CHARS = 64;

// A hero or lake hero whose photo has no caption: it may show a line.
export function fnHoldsLine(s: { type: string; photos: readonly Photo[] }) {
  return (s.type === "hero" || s.type === "lake") &&
    !s.photos[0]?.caption?.trim();
}

export type FnSlotKind = "note" | "line" | "title";

export interface FnSlot {
  // "note", "d1.title", "ch1.title", "ch1.line", "cf1.line", "h1.line".
  slot: string;
  kind: FnSlotKind;
  // Its day group (none for the note page).
  group: number | null;
  // Its scene's index in the skeleton (none for the note page and a day
  // title).
  scene: number | null;
  max_picks: number;
  free: boolean;
  candidates: SlotCandidate[];
  // A title: what its photos show — the director's own words must match it.
  // Not sent to the director.
  seen?: PhotoWords;
}

// The language of the film's words: the notes', else the app's.
export function fnLanguage(
  tripData: TripData,
  language: WrapUpLanguage,
): "ru" | "en" {
  return writtenLanguage(tripData) ?? language;
}

// Each note's day group (#468): its own photo's group, else its Journal
// day's ("вчера…" written during the trip: the day before), else the group
// nearest its day; null without groups.
export function fnNoteGroups(
  tripData: TripData,
  skeleton: {
    groups: readonly { days: readonly string[]; photos: readonly Photo[] }[];
  },
): Map<string, number | null> {
  const days = tripLogicalDays(tripData);
  const out = new Map<string, number | null>();
  for (const n of tripData.notes) {
    if (!n.id || !n.content.trim()) continue;
    const own = skeleton.groups.findIndex((g) =>
      g.photos.some((p) => p.id === n.photo_id)
    );
    if (own >= 0) {
      out.set(n.id, own);
      continue;
    }
    const day = noteAboutDay(
      tripData,
      n,
      days.get(`note:${n.id}`) ?? n.day_date,
    );
    const onDay = skeleton.groups.findIndex((g) => g.days.includes(day));
    const k = onDay >= 0 ? onDay : nearestDayChapter(skeleton.groups, day);
    out.set(n.id, k >= 0 ? k : null);
  }
  return out;
}

// The scenes of a group that hold a note's line: its clothesline (all the
// group's photos but the other line scenes'), its campfires and its heroes
// without a caption (#500).
function lineScenes(
  skeleton: FnSkeleton,
  group: number,
): { scene: number; photos: Photo[]; single: boolean }[] {
  const scenes = skeleton.scenes.flatMap((s, i) =>
    s.group === group &&
      (s.type === "chapter" || s.type === "campfire" || fnHoldsLine(s))
      ? [{ scene: i, type: s.type, photos: s.photos }]
      : []
  );
  const fire = new Set(
    scenes.filter((s) => s.type !== "chapter").flatMap((s) =>
      s.photos.map((p) => p.id)
    ),
  );
  return scenes.map((s) => ({
    scene: s.scene,
    single: s.type === "hero" || s.type === "lake",
    photos: s.type === "chapter"
      ? skeleton.groups[group].photos.filter((p) => !fire.has(p.id))
      : s.photos,
  }));
}

// Where each note's line can play (#456, a hard filter): the clothesline
// or campfire of its group whose photos are its own or it was written
// among; null when its group has neither.
export function fnNoteScenes(
  tripData: TripData,
  skeleton: FnSkeleton,
  // false: as before the line rule (#503) — what the cut is decided on,
  // so the rule drops a line, never a scene.
  strict = true,
): Map<string, number | null> {
  const groups = fnNoteGroups(tripData, skeleton);
  const out = new Map<string, number | null>();
  for (const n of tripData.notes) {
    if (!n.id || !groups.has(n.id)) continue;
    const g = groups.get(n.id);
    // A hero's line belongs to its photo (#503): the note's own, else one
    // it was written within 90 minutes of.
    const scenes =
      (g === null || g === undefined ? [] : lineScenes(skeleton, g))
        .filter((s) =>
          !strict || !s.single || noteBelongsToPhoto(n, s.photos[0])
        );
    out.set(
      n.id,
      scenes.length === 0
        ? null
        : scenes[noteScene(scenes.map((s) => s.photos), n)].scene,
    );
  }
  return out;
}

// The slots' names: clotheslines, campfires and heroes without a caption
// numbered from 1 in film order.
export function fnSceneSlotNames(
  skeleton: Pick<FnSkeleton, "scenes">,
): Map<number, string> {
  const names = new Map<number, string>();
  let ch = 0;
  let cf = 0;
  let h = 0;
  skeleton.scenes.forEach((s, i) => {
    if (s.type === "chapter") names.set(i, `ch${++ch}`);
    if (s.type === "campfire") names.set(i, `cf${++cf}`);
    if (fnHoldsLine(s)) names.set(i, `h${++h}`);
  });
  return names;
}

// Every slot of the film with its candidates (#495).
export function buildFnSlots(
  tripData: TripData,
  skeleton: FnSkeleton,
  appLanguage: WrapUpLanguage,
): FnSlot[] {
  const language = fnLanguage(tripData, appLanguage);
  const names = namesOf(tripData);
  const theme = lineThemeFor("field_notes");
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const groupOf = fnNoteGroups(tripData, skeleton);
  const sceneOf = fnNoteScenes(tripData, skeleton);
  const slotNames = fnSceneSlotNames(skeleton);
  const memoryName = tripData.trip.name?.trim() ?? "";

  const lineCandidates = (own: readonly Note[], max: number) => {
    const lines = own.flatMap((n) => linesOf(n, theme))
      .filter((l) => [...l.text].length <= max)
      // A line opens a sentence or with a capital, never mid-sentence
      // (#505: "found one of the more stunning night skies…").
      .filter((l) => isCleanClause(l.text, l.opens));
    const specific = lines.some((l) => l.tier !== "generic");
    const candidates = lines.filter((l) => !specific || l.tier !== "generic")
      .map((l) => ({
        id: noteLineId(l.note.id!, l.text),
        text: l.text,
        note_id: l.note.id!,
        photo_id: l.note.photo_id ?? null,
        score: l.score + TIER_BONUS[l.tier],
      }));
    // One line of every note stays on the list (#469).
    const best = new Map<string, SlotCandidate>();
    for (const c of candidates) {
      const b = best.get(c.note_id!);
      if (!b || c.score > b.score) best.set(c.note_id!, c);
    }
    return topDistinct(candidates, [...best.values()]);
  };
  const title = (text: string, scored: boolean, needsSpace = false) => {
    const t = titleText(
      text,
      FN_TITLE_CHARS,
      language,
      names,
      needsSpace,
      scored,
      theme,
    );
    // Never the memory's name (the opening writes it), never a fragment
    // of a sentence: titles name things.
    return t && !sameLine(t, memoryName) && !notAName(t) ? t : null;
  };
  // A title's candidates from [photos] and the notes of [own] (#469:
  // words of a note only when its photos show what they name).
  const titleCandidates = (
    photos: readonly Photo[],
    own: readonly Note[],
    place: string | null,
  ): { candidates: SlotCandidate[]; seen: PhotoWords } => {
    const seen = photoWords(photos);
    const out: SlotCandidate[] = [];
    if (place) {
      const t = title(place, false);
      if (t && !(language === "ru" && !/\p{Script=Cyrillic}/u.test(t))) {
        out.push({
          id: `p:${hash(t)}`,
          text: t,
          note_id: null,
          photo_id: null,
          score: 30,
        });
      }
    }
    for (const p of photos) {
      const t = p.caption && title(p.caption, true);
      if (t) {
        out.push({
          id: `c:${p.id}`,
          text: t,
          note_id: null,
          photo_id: p.id,
          score: 20 + excerptScore(t, theme),
        });
      }
    }
    for (const n of own) {
      if (isNameOnly(n.content)) {
        const t = title(n.content.trim().replace(/[.!…]+$/u, ""), false);
        if (t) {
          out.push({
            id: noteLineId(n.id!, t),
            text: t,
            note_id: n.id!,
            photo_id: null,
            score: 35,
          });
        }
        continue;
      }
      const shows = (t: string | null) =>
        t && matchesPhotos(t, seen) ? t : null;
      // A name from a list or a measurement, or one that reads like a
      // firm, never beats a caption or the place (#469: "Iran Carpet
      // Company ICC").
      const lists = sentencesOf(n.content).filter(isMeasurement);
      const listLike = (t: string) =>
        lists.some((x) => x.includes(t)) ||
        /\b(company|inc|ltd|llc|corp(oration)?|group|компания)\b/iu.test(t) ||
        /\b\p{Lu}{2,}\b/u.test(t);
      for (const phrase of namePhrases(n.content)) {
        const t = shows(title(phrase, false, true));
        if (t) {
          out.push({
            id: noteLineId(n.id!, t),
            text: t,
            note_id: n.id!,
            photo_id: null,
            score: listLike(t) ? 5 : 15,
          });
        }
      }
      for (const phrase of notePhrases(n.content)) {
        const t = shows(title(
          phrase.charAt(0).toUpperCase() + phrase.slice(1),
          false,
        ));
        if (t) {
          out.push({
            id: noteLineId(n.id!, t),
            text: t,
            note_id: n.id!,
            photo_id: null,
            score: listLike(t) ? 4 : 12,
          });
        }
      }
    }
    return { candidates: topDistinct(out), seen };
  };

  const slots: FnSlot[] = [];
  // The field notes page: a line of any note (one of each stays listed).
  const noteList = lineCandidates(
    notes.filter((n) =>
      groupOf.get(n.id!) !== null && groupOf.get(n.id!) !== undefined
    ),
    FN_NOTE_CHARS,
  );
  if (noteList.length > 0) {
    slots.push({
      slot: "note",
      kind: "note",
      group: null,
      scene: null,
      max_picks: 1,
      free: false,
      candidates: noteList,
    });
  }
  // Clotheslines' and campfires' lines.
  skeleton.scenes.forEach((s, i) => {
    const name = slotNames.get(i);
    if (!name) return;
    const own = notes.filter((n) => sceneOf.get(n.id!) === i);
    const max = s.type === "campfire"
      ? FN_CAMPFIRE_LINE_CHARS
      : s.type === "chapter"
      ? FN_CHAPTER_LINE_CHARS
      : FN_HERO_LINE_CHARS;
    // A hero's line names no other part of the day than its photo's
    // (#503: an evening line never goes under a 10:00 photo).
    const candidates = lineCandidates(own, max).filter((c) =>
      !fnHoldsLine(s) || lineFitsHour(c.text, skeleton.hour(s.photos[0]))
    );
    if (candidates.length > 0) {
      slots.push({
        slot: `${name}.line`,
        kind: "line",
        group: s.group,
        scene: i,
        max_picks: 1,
        free: false,
        candidates,
      });
    }
  });
  // Day titles: a camp day may be named by its place; on the route map
  // the place is written already.
  skeleton.groups.forEach((g, k) => {
    const own = notes.filter((n) => groupOf.get(n.id!) === k);
    const place = skeleton.variant === "camp" ? g.stop.name : null;
    const { candidates, seen } = titleCandidates(g.photos, own, place);
    slots.push({
      slot: `d${k + 1}.title`,
      kind: "title",
      group: k,
      scene: null,
      max_picks: 1,
      free: true,
      candidates,
      seen,
    });
  });
  // Clothesline titles: from its prints, then its group's.
  skeleton.scenes.forEach((s, i) => {
    if (s.type !== "chapter") return;
    const own = notes.filter((n) => sceneOf.get(n.id!) === i);
    const { candidates, seen } = titleCandidates(
      s.photos,
      own,
      placeOf(s.photos),
    );
    slots.push({
      slot: `${slotNames.get(i)}.title`,
      kind: "title",
      group: s.group,
      scene: i,
      max_picks: 1,
      free: true,
      candidates,
      seen,
    });
  });
  return slots;
}

export interface FnSlotResult {
  slot: string;
  kind: FnSlotKind;
  chosen: SlotChosen[];
  source: "director" | "code" | "none";
  reason: string;
}

export interface FnResolveOptions {
  language: "ru" | "en";
  names: ReadonlySet<string>;
  // What the director's own words may say; none: no check.
  guard?: WordGuard;
  // Words the film shows anyway: the memory's name, the captions, the
  // route's place names.
  shown: readonly string[];
}

// The note page first (the film's heart), then the lines, the titles last
// — so a title never takes a line's words.
const ORDER: FnSlotKind[] = ["note", "line", "title"];

// Each slot's words (#495): the director's pick from the slot's own list
// that shows nothing the film already shows, else the top candidate.
export function resolveFnSlots(
  slots: readonly FnSlot[],
  picks: SlotPicks | null,
  options: FnResolveOptions,
): Map<string, FnSlotResult> {
  const lines: string[] = [];
  // Each scene's lines (#561: a title is never a phrase of its own
  // scene's line).
  const sceneLines = new Map<string, string[]>();
  const sceneOf = (slot: string) => slot.split(".")[0];
  const titles: string[] = options.shown.filter((t) => t.trim());
  const results = new Map<string, FnSlotResult>();
  const ordered = [...slots].sort((a, b) =>
    ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind)
  );
  for (const slot of ordered) {
    const isLine = slot.kind !== "title";
    const within = (a: string, b: string) =>
      norm(a).includes(norm(b)) || norm(b).includes(norm(a));
    const free = (text: string) =>
      isLine
        ? !lines.some((l) => sameLine(l, text) || within(l, text)) &&
          !titles.some((t) => sameLine(t, text))
        : !titles.some((t) => sameLine(t, text)) &&
          !lines.some((l) => sameLine(l, text) || repeatsTitle(l, text)) &&
          !(sceneLines.get(sceneOf(slot.slot)) ?? []).some((l) =>
            repeatsTitle(l, text, true)
          );
    const pick = picks?.[slot.slot];
    const picked = choose(slot, pick, {
      freeText: slot.free
        ? (text) =>
          freeTextProblem(text, options, FN_TITLE_CHARS, false) ??
            (options.guard ? skyWordsProblem(text, options.guard) : null) ??
            (notAName(text)
              ? "half a sentence or an exclamation, not a name"
              : null) ??
            (slot.seen && !matchesPhotos(text, slot.seen)
              ? "names nothing its photos show"
              : null) ??
            (free(text) ? null : "repeats words the film shows")
        : null,
      fits: (chosen, c) =>
        !free(c.text)
          ? "shows words the film already shows"
          : chosen.some((x) => sameLine(x.text, c.text))
          ? "repeats another pick"
          : null,
    });
    const { chosen, problems, source } = picked;
    for (const c of chosen) {
      (isLine ? lines : titles).push(c.text);
      if (isLine) {
        const scene = sceneOf(slot.slot);
        sceneLines.set(scene, [...(sceneLines.get(scene) ?? []), c.text]);
      }
    }
    const reason = source === "director"
      ? problems.length > 0
        ? `director's pick; dropped ${problems.join("; ")}`
        : "director's pick"
      : source === "none"
      ? (problems.length > 0 ? `${problems.join("; ")}; ` : "") +
        (slot.candidates.length === 0
          ? slot.kind === "title"
            ? "nothing names it: the stamp alone"
            : "no candidates"
          : "every candidate shows words the film already shows")
      : !picks
      ? "no director picks: top candidate"
      : !pick
      ? "director left it: top candidate"
      : problems.length > 0
      ? `${problems.join("; ")} → top candidate`
      : "director picked none: top candidate";
    results.set(slot.slot, {
      slot: slot.slot,
      kind: slot.kind,
      chosen,
      source,
      reason,
    });
  }
  return results;
}

// Why a note shows nowhere in the film (#495), for the notes whose words
// no slot plays: [shownNotes] are the notes the film shows a line of.
export function fnUnshownNotes(
  tripData: TripData,
  skeleton: FnSkeleton,
  slots: readonly FnSlot[],
  shownNotes: ReadonlySet<string>,
): { note_id: string; text: string; reason: string }[] {
  const theme = lineThemeFor("field_notes");
  const sceneOf = fnNoteScenes(tripData, skeleton);
  const groupOf = fnNoteGroups(tripData, skeleton);
  const listedIn = (id: string) =>
    slots.filter((s) => s.kind !== "title")
      .filter((s) => s.candidates.some((c) => c.note_id === id));
  return tripData.notes.filter((n) =>
    n.id && n.content.trim() && !shownNotes.has(n.id)
  ).map((n) => {
    const lines = linesOf(n, theme);
    const listed = listedIn(n.id!);
    const reason = groupOf.get(n.id!) === null || !groupOf.has(n.id!)
      ? "on no day of the film"
      : isNameOnly(n.content)
      ? "a name alone: a title, not a line"
      : lines.length === 0
      ? sentencesOf(n.content).every(isDrugReference)
        ? "no line left after the drug filter"
        : "no sentence or clause short enough for a line"
      : listed.length === 0
      ? lines.every((l) => l.tier === "generic" || isGeneric(l.text))
        ? "only generic lines, and other notes have specific ones"
        : `no line fits (≤ ${FN_NOTE_CHARS} chars)`
      : sceneOf.get(n.id!) === null
      ? "its day has no clothesline, campfire or uncaptioned hero, and another note is the note page"
      : "its scene shows another note's line";
    return { note_id: n.id!, text: n.content, reason };
  });
}

// --- The director's call ----------------------------------------------------

export const pickFieldNotesLinesTool: ToolDefinition = {
  name: "pick_field_notes_lines",
  description:
    "Pick the words of this memory's Field Notes film: for every slot, candidate ids from that slot's list.",
  input_schema: {
    type: "object",
    properties: {
      picks: {
        type: "array",
        description: "One entry per slot of the input, in any order.",
        items: {
          type: "object",
          properties: {
            slot: { type: "string", description: "The slot's id." },
            ids: {
              type: "array",
              description:
                "Candidate ids from this slot's own list, exactly as listed (each begins with this slot's name): at most 1. Empty when you write free_title, or when no candidate fits.",
              items: { type: "string" },
            },
            free_title: {
              type: ["string", "null"],
              description:
                "Only for slots with free: true (titles) — your own title, whenever it is better than the candidates: a place, event or moment its photos show, a few words, at most the slot's max_chars, in the notes' language, made only of the person's own words. Otherwise null.",
            },
          },
          required: ["slot", "ids", "free_title"],
        },
      },
    },
    required: ["picks"],
  },
};

export function buildFnPickSystemPrompt(language: "ru" | "en"): string {
  return [
    "You choose the words of a Field Notes film — an explorer's journal ",
    "come to life: a person's outdoor photos pinned, taped and pegged onto ",
    "real surfaces, their words written on in pencil and ink. The film is ",
    "already cut: its scenes, their photos and its length are fixed. Each ",
    "slot lists candidate lines, the person's own words, with ids. Emit ",
    "your choice with the pick_field_notes_lines tool, one entry per slot.\n\n",
    "Rules:\n",
    '- Every id begins with its slot\'s name ("ch1.line/n:…") and is valid ',
    "only in that slot: pick only ids from the slot's own list, exactly as ",
    "listed. Never invent an id or change a line.\n",
    "- note: the film's heart — one line written large on a notebook page. ",
    "Pick the line that best tells this memory: a feeling or a vivid ",
    "moment first.\n",
    "- chK.line, cfK.line and hK.line: a line under a clothesline of ",
    "prints, on a campfire's sky, or under a single print. Feelings first, ",
    "then specific details (places, ",
    "animals, food, weather, firsts). A generic line only when nothing ",
    "else is there.\n",
    "- dK.title names day group K, chK.title a clothesline: a place, event ",
    "or moment its photos show — a few words, never half a sentence, never ",
    "the memory's name.\n",
    "- Never the same words twice in the film.\n",
    "- free_title (titles only): write it whenever your words are better ",
    "than the candidates — at most the slot's max_chars, in the notes' ",
    "language, built only from the person's notes, captions and places: ",
    "names exactly as written, nothing only the photo descriptions say, ",
    'never a clock time or "Day N", never invent facts. Nothing to build ',
    "it from: null.\n",
    `- The notes' language: ${language === "ru" ? "Russian" : "English"}.`,
  ].join("");
}

// What the director sees (#495): the memory's facts, the cut scenes and
// every slot with its candidates.
export function buildFnPickInput(
  tripData: TripData,
  skeleton: FnSkeleton,
  slots: readonly FnSlot[],
  analyses: ReadonlyMap<string, { summary: string; hero_score: number }>,
  clock: (
    iso: string | null,
    item?: { utc_offset_minutes?: number | null },
  ) => string | null,
) {
  const { trip } = tripData;
  const photo = (p: Photo) => ({
    photo_id: p.id,
    time: clock(p.taken_at ?? p.created_at, p),
    summary: analyses.get(p.id)?.summary ?? null,
    caption: p.caption?.trim() || null,
    place: p.place_text?.trim() || null,
  });
  const names = fnSceneSlotNames(skeleton);
  return {
    memory: {
      name: trip.name,
      destination: trip.destination,
      start_date: trip.start_date,
      end_date: trip.end_date,
      vibes: trip.vibes,
    },
    notes_language: writtenLanguage(tripData),
    notes: tripData.notes.filter((n) => n.id && n.content.trim()).map((n) => ({
      note_id: n.id,
      written_at: clock(
        n.legacy || isBackfilled(n) ? null : n.taken_at ?? n.created_at ?? null,
        n,
      ),
      photo_id: n.photo_id ?? null,
      text: n.content,
    })),
    day_groups: skeleton.groups.map((g, k) => ({
      group: `d${k + 1}`,
      days: g.days,
      place: g.stop.name,
    })),
    variant: skeleton.variant,
    scenes: skeleton.scenes.flatMap((s, i) =>
      s.type === "finale" || s.type === "closing" || s.type === "opening" ||
        s.type === "plan"
        ? []
        : [{
          scene: names.get(i) ?? s.type,
          type: s.type,
          group: s.group >= 0 ? `d${s.group + 1}` : null,
          photos: s.photos.map(photo),
        }]
    ),
    slots: slots.map((s) => ({
      slot: s.slot,
      free: s.free,
      max_chars: s.free ? FN_TITLE_CHARS : null,
      candidates: s.candidates.map((c) => ({
        id: scopedId(s.slot, c.id),
        text: c.text,
      })),
    })),
  };
}
