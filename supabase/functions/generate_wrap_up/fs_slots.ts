// First Snow's words, picked from code's candidates (#508, as Field Notes'
// #495, Sky's #463, Neon's #454 and Golden Vows' #458).
//
// The film is cut by code (fs_skeleton.ts); each place that shows words is
// a slot with up to MAX_SLOT_CANDIDATES candidates, each with a stable id.
// The director only picks ids (pick_first_snow_lines) and may write a
// chapter title of its own; anything else takes the slot's top candidate.
// Nothing is rewritten.
//
// Slots:
// - note: the note page, once a film — the trip's strongest line,
//   finger-written large (spec §5.11). A line of any note (one line of
//   every note stays listed). It is resolved first: the note page shows
//   the photo that line belongs to, which stands alone in the cut.
// - sK.line (≤ 90): a line on scene K's band — scene K is the K-th photo
//   scene that holds a line (hero, frozen, pair, scattered, icicle line,
//   film strip, frosted window, warm evening). Only a line of a note that
//   belongs to its photos (#456, a hard filter): the note's own photo's
//   scene, else the scene of its chapter whose photos it was written
//   among; a single photo's line (hero, frozen) only from a note on it or
//   written within 90 min of it, naming no other part of the day (#503).
//   The note page's own note never gives a scene line (engine.js).
// - chN.title (≤ 32): chapter N's title on its day transition (shown only
//   when the film has transitions) — a place, a caption that names
//   something, a name or phrase of its notes its photos show. Never the
//   memory's name, a clock time or "Day N".
// Captions are the user's as written and show on their prints (a
// captioned photo never shows its time), so they're no slots; the opening
// and the ending show the memory's name, dates and counts.

import type { TripData } from "./gather.ts";
import type { ToolDefinition } from "./anthropic_tool.ts";
import type { WrapUpLanguage } from "./language.ts";
import {
  excerptScore,
  isCleanClause,
  isDrugReference,
  isGeneric,
  isMeasurement,
  isSensitive,
  isWeakLine,
  sentencesOf,
} from "./excerpts.ts";
import {
  hash,
  isBackfilled,
  isNameOnly,
  lineFitsHour,
  linesOf,
  matchesPhotos,
  namePhrases,
  namesOf,
  nearestDayChapter,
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
  TIER_BONUS,
  tierOf,
  titleText,
  topDistinct,
  writtenLanguage,
} from "./film_slots.ts";
import { sameLine } from "./neon_night.ts";
import { tripLogicalDays } from "./logical_day.ts";
import type { FnSlot } from "./fn_slots.ts";
import {
  FS_LINE_AT,
  type FsBase,
  type FsCut,
  type FsScene,
  hourOf,
} from "./fs_skeleton.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

// A chapter title: one serif or pressed line at its smallest size.
export const FS_TITLE_CHARS = 32;
// The note page: up to 3 lines of finger-writing at 64 px (spec §5.11),
// 920 px wide — measured on the bundled hand font (#512): about 100 Latin
// or 86 Cyrillic characters, with room to spare.
export const FS_NOTE_CHARS = 96;
export const FS_NOTE_CHARS_CYRILLIC = 82;

// The note page's room for [text].
export const fsNoteRoom = (text: string) =>
  /\p{Script=Cyrillic}/u.test(text) ? FS_NOTE_CHARS_CYRILLIC : FS_NOTE_CHARS;
// A scene's line: up to 3 lines on its band at 44 px (lineBand).
export const FS_LINE_CHARS = 90;

// Field Notes' slot shape: the same resolver (resolveFnSlots) reads both.
export type FsSlot = FnSlot;

// The language of the film's words: the notes', else the app's.
export function fsLanguage(
  tripData: TripData,
  language: WrapUpLanguage,
): "ru" | "en" {
  return writtenLanguage(tripData) ?? language;
}

// Whether scene [s] shows a line (not the note page: its slot is `note`).
export function fsHoldsLine(s: { type: string }): boolean {
  return s.type !== "note" &&
    FS_LINE_AT[s.type as FsScene["type"]] !== undefined;
}

const isSingle = (s: FsScene) => s.type === "hero" || s.type === "frozen";

// The slots' names: photo scenes that hold a line numbered from 1 in film
// order.
export function fsSceneSlotNames(
  cut: Pick<FsCut, "scenes">,
): Map<number, string> {
  const names = new Map<number, string>();
  let k = 0;
  cut.scenes.forEach((s, i) => {
    if (fsHoldsLine(s)) names.set(i, `s${++k}`);
  });
  return names;
}

// Each note's chapter (#468): its own photo's chapter, else its Journal
// day's ("вчера…" written during the trip: the day before; on a one-day
// memory the part whose photos it was written among), else the chapter
// nearest its day; null without chapters.
export function fsNoteChapters(
  tripData: TripData,
  cut: Pick<FsCut, "chapters">,
): Map<string, number | null> {
  const days = tripLogicalDays(tripData);
  const out = new Map<string, number | null>();
  const groups = cut.chapters.map((c) => ({
    days: c.dayKeys,
    photos: c.photos.map((p) => p.photo),
  }));
  for (const n of tripData.notes) {
    if (!n.id || !n.content.trim()) continue;
    const own = groups.findIndex((g) =>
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
    const onDay = groups.flatMap((g, k) => g.days.includes(day) ? [k] : []);
    if (onDay.length > 1) {
      // The parts of one day: the one it was written among.
      out.set(n.id, onDay[noteScene(onDay.map((k) => groups[k].photos), n)]);
      continue;
    }
    const k = onDay.length ? onDay[0] : nearestDayChapter(groups, day);
    out.set(n.id, k >= 0 ? k : null);
  }
  return out;
}

// Where each note's line can play (#456, a hard filter): the line scene
// of its chapter its photos are its own or it was written among; a single
// photo only for a note that belongs to it (#503); null when none.
export function fsNoteScenes(
  tripData: TripData,
  cut: Pick<FsCut, "chapters" | "scenes">,
): Map<string, number | null> {
  const chapters = fsNoteChapters(tripData, cut);
  const out = new Map<string, number | null>();
  for (const n of tripData.notes) {
    if (!n.id || !chapters.has(n.id)) continue;
    const ch = chapters.get(n.id);
    const scenes = cut.scenes.flatMap((s, i) =>
      s.chapter === ch && ch !== null && fsHoldsLine(s) &&
        (!isSingle(s) || noteBelongsToPhoto(n, s.photos[0].photo))
        ? [{ i, photos: s.photos.map((p) => p.photo) }]
        : []
    );
    out.set(
      n.id,
      scenes.length === 0
        ? null
        : scenes[noteScene(scenes.map((s) => s.photos), n)].i,
    );
  }
  return out;
}

// [own]'s lines of at most [max] characters as candidates: clean
// clauses only (#505), a generic line only when no other is there, one
// line of every note kept (#469).
function lineCandidates(
  own: readonly Note[],
  max: number,
): SlotCandidate[] {
  const lines = own.flatMap((n) => linesOf(n, null))
    .filter((l) => [...l.text].length <= max)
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
  const best = new Map<string, SlotCandidate>();
  for (const c of candidates) {
    const b = best.get(c.note_id!);
    if (!b || c.score > b.score) best.set(c.note_id!, c);
  }
  return topDistinct(candidates, [...best.values()]);
}

// The note page's slot (#512): the strongest line in full — a whole
// sentence of a note as written, or the whole note when it fits — never a
// clause; every note keeps its best sentence on the list. Each has a page
// photo (fsNotePhoto), when the film has photos.
export function buildFsNoteSlot(
  tripData: TripData,
  base: FsBase,
): FsSlot | null {
  if (base.photos.length === 0) return null;
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const candidates: SlotCandidate[] = [];
  const best = new Map<string, SlotCandidate>();
  // [over]: the whole note ranks just above its best sentence.
  const add = (n: Note, text: string, over?: SlotCandidate) => {
    if (
      [...text].length > fsNoteRoom(text) || text.split(/\s+/u).length < 2 ||
      isSensitive(text) || isDrugReference(text) || isNameOnly(text) ||
      !isCleanClause(text, true) ||
      // No stutter, empty praise or scrap (#569): never "It's it's
      // really nice.", nor a whole note that holds one.
      isWeakLine(text)
    ) return;
    const score = excerptScore(text, null);
    const c: SlotCandidate = {
      id: noteLineId(n.id!, text),
      text,
      note_id: n.id!,
      photo_id: n.photo_id ?? null,
      score: over ? over.score + 1 : score + TIER_BONUS[tierOf(text, score)],
    };
    candidates.push(c);
    const b = best.get(n.id!);
    if (!b || c.score > b.score) best.set(n.id!, c);
  };
  for (const n of notes) {
    const sentences = sentencesOf(n.content)
      .map((t) => t.replace(/^[•·*–—\s-]+/u, "").trim());
    for (const t of sentences) add(n, t);
    // The whole note of more than one sentence, written as it was.
    const whole = n.content.trim().replace(/\s+/gu, " ");
    const top = best.get(n.id!);
    if (sentences.length >= 2 && top) add(n, whole, top);
  }
  const list = topDistinct(candidates, [...best.values()]);
  if (list.length === 0) return null;
  return {
    slot: "note",
    kind: "note",
    group: null,
    scene: null,
    max_picks: 1,
    free: false,
    candidates: list,
  };
}

// Every other slot of cut [cut] (the note page's note [noteId] gives no
// scene line).
export function buildFsSlots(
  tripData: TripData,
  cut: FsCut,
  noteId: string | null,
  appLanguage: WrapUpLanguage,
): FsSlot[] {
  const language = fsLanguage(tripData, appLanguage);
  const names = namesOf(tripData);
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const chapterOf = fsNoteChapters(tripData, cut);
  const sceneOf = fsNoteScenes(tripData, cut);
  const slotNames = fsSceneSlotNames(cut);
  const memoryName = tripData.trip.name?.trim() ?? "";

  const title = (text: string, scored: boolean, needsSpace = false) => {
    const t = titleText(
      text,
      FS_TITLE_CHARS,
      language,
      names,
      needsSpace,
      scored,
      null,
    );
    // Never the memory's name (the opening writes it); titles name things.
    return t && !sameLine(t, memoryName) && !notAName(t) ? t : null;
  };
  // A title's candidates from [photos] and the notes of [own] (#469: a
  // note's words only when its photos show what they name).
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
          score: 20 + excerptScore(t, null),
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

  const slots: FsSlot[] = [];
  // The scenes' lines.
  cut.scenes.forEach((s, i) => {
    const name = slotNames.get(i);
    if (!name) return;
    const own = notes.filter((n) =>
      n.id !== noteId && sceneOf.get(n.id!) === i
    );
    const candidates = lineCandidates(own, FS_LINE_CHARS).filter((c) =>
      !isSingle(s) || lineFitsHour(c.text, hourOf(s.photos[0].t))
    );
    if (candidates.length > 0) {
      slots.push({
        slot: `${name}.line`,
        kind: "line",
        group: s.chapter,
        scene: i,
        max_picks: 1,
        free: false,
        candidates,
      });
    }
  });
  // Chapter titles, when the film shows its transitions.
  if (cut.showTransitions) {
    cut.chapters.forEach((ch, k) => {
      const own = notes.filter((n) => chapterOf.get(n.id!) === k);
      const photos = ch.photos.map((p) => p.photo);
      // Footprints press the places already: the title names the day.
      const place = cut.multiPlace ? null : placeOf(photos);
      const { candidates, seen } = titleCandidates(photos, own, place);
      slots.push({
        slot: `ch${k + 1}.title`,
        kind: "title",
        group: k,
        scene: null,
        max_picks: 1,
        free: true,
        candidates,
        seen,
      });
    });
  }
  return slots;
}

// Why a note shows nowhere in the film, for the notes whose words no slot
// plays: [shownNotes] are the notes the film shows a line of.
export function fsUnshownNotes(
  tripData: TripData,
  cut: FsCut,
  slots: readonly FsSlot[],
  shownNotes: ReadonlySet<string>,
): { note_id: string; text: string; reason: string }[] {
  const sceneOf = fsNoteScenes(tripData, cut);
  const chapterOf = fsNoteChapters(tripData, cut);
  const listedIn = (id: string) =>
    slots.filter((s) => s.kind !== "title")
      .filter((s) => s.candidates.some((c) => c.note_id === id));
  return tripData.notes.filter((n) =>
    n.id && n.content.trim() && !shownNotes.has(n.id)
  ).map((n) => {
    const lines = linesOf(n, null);
    const listed = listedIn(n.id!);
    const reason = chapterOf.get(n.id!) === null || !chapterOf.has(n.id!)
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
        : sceneOf.get(n.id!) === null
        ? "its chapter has no scene whose photos it belongs to"
        : `no line fits (≤ ${FS_LINE_CHARS} chars)`
      : sceneOf.get(n.id!) === null
      ? "its chapter has no scene whose photos it belongs to, and another note is the note page"
      : "its scene shows another note's line, or the line gave way for length";
    return { note_id: n.id!, text: n.content, reason };
  });
}

// --- The director's call ----------------------------------------------------

export const pickFirstSnowLinesTool: ToolDefinition = {
  name: "pick_first_snow_lines",
  description:
    "Pick the words of this memory's First Snow film: for every slot, candidate ids from that slot's list.",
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
                "Only for slots with free: true (chapter titles) — your own title, whenever it is better than the candidates: a place, event or moment its photos show, a few words, at most the slot's max_chars, in the notes' language, made only of the person's own words. Otherwise null.",
            },
          },
          required: ["slot", "ids", "free_title"],
        },
      },
    },
    required: ["picks"],
  },
};

export function buildFsPickSystemPrompt(language: "ru" | "en"): string {
  return [
    "You choose the words of a First Snow film — a winter memory told in ",
    "snow, ice, frost and blue-hour light: a person's photos revealed ",
    "behind frosted glass, under ice that cracks on the beat, pegged under ",
    "icicles; their words finger-written in condensation or pressed into ",
    "snow. The film is already cut: its scenes, their photos and its ",
    "length are fixed. Each slot lists candidate lines, the person's own ",
    "words, with ids. Emit your choice with the pick_first_snow_lines ",
    "tool, one entry per slot.\n\n",
    "Rules:\n",
    '- Every id begins with its slot\'s name ("s1.line/n:…") and is valid ',
    "only in that slot: pick only ids from the slot's own list, exactly as ",
    "listed. Never invent an id or change a line.\n",
    "- note: the film's heart — the trip's strongest line, written large ",
    "with a finger in the frost. Pick the line that best tells this ",
    "memory: a feeling or a vivid moment first.\n",
    "- sK.line: a line under scene K's photos. Feelings first, then ",
    "specific details (places, people, food, weather, firsts). A generic ",
    "line only when nothing else is there.\n",
    "- chK.title names chapter K on its day transition: a place, event or ",
    "moment its photos show — a few words, never half a sentence, never ",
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

// What the director sees: the memory's facts, the cut scenes and every
// slot with its candidates.
export function buildFsPickInput(
  tripData: TripData,
  cut: FsCut,
  slots: readonly FsSlot[],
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
  const names = fsSceneSlotNames(cut);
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
    chapters: cut.chapters.map((c, k) => ({
      chapter: `ch${k + 1}`,
      days: c.dayKeys,
    })),
    scenes: cut.scenes.flatMap((s, i) =>
      s.type === "finale" || s.type === "ending" || s.type === "opening" ||
        s.type === "list" || s.type === "snowday" || s.type === "footprints"
        ? []
        : [{
          scene: names.get(i) ?? s.type,
          type: s.type,
          chapter: s.chapter !== null ? `ch${s.chapter + 1}` : null,
          photos: s.photos.map((p) => photo(p.photo)),
        }]
    ),
    slots: slots.map((s) => ({
      slot: s.slot,
      free: s.free,
      max_chars: s.free ? FS_TITLE_CHARS : null,
      candidates: s.candidates.map((c) => ({
        id: scopedId(s.slot, c.id),
        text: c.text,
      })),
    })),
  };
}
