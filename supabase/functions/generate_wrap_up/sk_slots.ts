// Sunkissed's words, picked by the director from code's candidates
// (#557, part 2; as Sky Story's #463). Code cuts the film (sk_skeleton.ts)
// and lists, per place in it, candidates made only of the user's words:
//
// - sN.title, sN.line1, sN.line2: a day page (day or route) is a chapter
//   opener — a title and up to 2 lines, all from the notes of its photos'
//   Journal days (a title: a name or phrase of those notes whose photos
//   show it, a caption, else the place; the app shows "Day N" without
//   one);
// - sN.capK: a hero's or pair's print caption — a line of a note that
//   belongs to that photo first, then its caption, then its place;
// - note, note2: the note pages' lines, each a whole sentence or note that
//   reads within the page code cut for it.
//
// The director picks ids only (no words of its own); a pick that doesn't
// hold, or no picks at all, takes code's top candidate. Each text reads
// within the time it is on screen; no words show twice in a film.

import type { TripData } from "./gather.ts";
import type { ToolDefinition } from "./anthropic_tool.ts";
import {
  choose,
  isBackfilled,
  norm,
  noteAboutDay,
  noteBelongsToPhoto,
  scopedId,
  type SlotCandidate,
  type SlotChosen,
  type SlotPicks,
  writtenLanguage,
} from "./film_slots.ts";
import { headlineCandidates, noteLineCandidates } from "./sky_slots.ts";
import { repeatsTitle, sameLine } from "./neon_night.ts";
import { buildFsNoteSlot } from "./fs_slots.ts";
import { fsReadSeconds } from "./fs_film.ts";
import config from "./sunkissed.json" with { type: "json" };
import { beatsToSeconds, SK_BEAT, type SkCut } from "./sk_skeleton.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

// When an opener's title and lines start writing, seconds into the scene
// (the app's SkOpener); each stays until the scene's end and the first
// half of the transition out.
export const SK_OPENER_AT: readonly number[] = config.openerAt;
// The transition out keeps the words on screen for its first half.
const TAIL_SECONDS = config.transitionSeconds / 2;
// An opener's line and a print's caption: at most this many characters.
export const SK_DAY_LINE_CHARS: number = config.dayLineChars;
// A page's only line (#559) may run to this many characters, wrapped to
// 2 rows, and starts writing earlier: nothing follows it.
export const SK_SOLE_LINE_CHARS: number = config.soleLineChars;
export const SK_SOLE_LINE_AT: number = config.soleLineAt;
export const SK_CAPTION_CHARS: number = config.captionChars;
// A print caption shows from about this far into its scene.
const CAPTION_AT = 1.5;
// The note page's line starts after this lead-in (sk_film.ts).
const NOTE_LEAD_SECONDS = 1.2;

export type SkSlotKind = "note" | "title" | "line" | "caption";

export interface SkSlot {
  slot: string;
  kind: SkSlotKind;
  // Its scene's index in the cut.
  scene: number;
  // A caption's photo.
  photo_id: string | null;
  // An opener's first line (#559): which of its candidates can only be
  // the page's sole line (over 44 characters, or readable only from the
  // earlier start); a page that takes one shows no second line.
  sole?: ReadonlySet<string>;
  // What the page's prints already write (#562: their captions, a
  // carried print's place): a title or line never says it again.
  shown?: readonly string[];
  max_picks: 1;
  candidates: SlotCandidate[];
}

export interface SkSlotResult {
  slot: string;
  kind: SkSlotKind;
  scene: number;
  photo_id: string | null;
  chosen: SlotChosen[];
  source: "director" | "code" | "none";
  reason: string;
}

// A scene's own days: its chapter's (#562), as Journal day keys and
// numbers; a scene of the whole film, those of the photos it shows fresh.
export function skPageDays(
  cut: SkCut,
  scene: number,
): { keys: string[]; numbers: number[] } {
  const s = cut.scenes[scene];
  const chapter = s.chapter === null ? undefined : cut.chapters[s.chapter];
  if (chapter) return { keys: [...chapter.keys], numbers: [...chapter.days] };
  const fresh = s.photo_ids.filter((id) => id !== s.carry_in);
  const ids = fresh.length > 0 ? fresh : s.photo_ids;
  const photos = ids.map((id) => cut.base.byId.get(id)).filter((p) => p);
  const keys = [...new Set(photos.map((p) => p!.dayKey))].sort();
  const numbers = [...new Set(photos.map((p) => p!.day))].sort((a, b) => a - b);
  return { keys, numbers };
}

// The candidates of [list] whose text reads within [seconds] on screen.
const readable = (list: readonly SlotCandidate[], seconds: number) =>
  list.filter((c) => fsReadSeconds(c.text) <= seconds + 1e-9);

// Every place Sunkissed's words go in [cut], with its candidates (#557).
// [pages] are code's note page lines, in order: each page's slot lists
// lines that read within that page, code's first.
export function buildSkSlots(
  tripData: TripData,
  cut: SkCut,
  language: "ru" | "en",
  pages: readonly { note_id: string; text: string }[],
): SkSlot[] {
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const dayOf = (n: Note) => noteAboutDay(tripData, n, n.day_date);
  const byId = new Map(tripData.photos.map((p) => [p.id, p]));
  const slots: SkSlot[] = [];
  const noteSlot = buildFsNoteSlot(tripData, cut.base);
  let page = 0;
  cut.scenes.forEach((s, i) => {
    const seconds = beatsToSeconds(s.beats);
    if (s.type === "note") {
      const code = pages[page];
      const name = page === 0 ? "note" : `note${page + 1}`;
      page++;
      if (!code) return;
      // Its line reads within the page code cut for it.
      const room = s.beats * SK_BEAT - NOTE_LEAD_SECONDS;
      const fits = (noteSlot?.candidates ?? []).filter((c) =>
        fsReadSeconds(c.text) <= room + 1e-9
      );
      const first = fits.find((c) =>
        c.note_id === code.note_id && sameLine(c.text, code.text)
      );
      const candidates = [
        ...(first ? [first] : [{
          id: `n:${code.note_id}`,
          text: code.text,
          note_id: code.note_id,
          photo_id: null,
          score: 100,
        }]),
        ...fits.filter((c) => c !== first),
      ];
      slots.push({
        slot: name,
        kind: "note",
        scene: i,
        photo_id: null,
        max_picks: 1,
        candidates,
      });
      return;
    }
    if (s.type === "day" || s.type === "route") {
      const days = new Set(skPageDays(cut, i).keys);
      const own = notes.filter((n) => days.has(dayOf(n)));
      // The prints' own words on this page (the app: a carried print its
      // place, the others their captions).
      const shown = s.photo_ids.flatMap((id) => {
        const p = byId.get(id);
        const w = id === s.carry_in ? p?.place_text : p?.caption;
        return w?.trim() ? [w.trim()] : [];
      });
      // A chapter of several days is named after its fullest day first
      // (#562).
      const perDay = new Map<string, number>();
      for (const p of cut.base.photos) {
        if (days.has(p.dayKey)) {
          perDay.set(p.dayKey, (perDay.get(p.dayKey) ?? 0) + 1);
        }
      }
      const fullest = [...perDay].sort((a, b) => b[1] - a[1])[0]?.[0];
      const fromFullest = (c: SlotCandidate) => {
        if (days.size < 2 || !fullest) return false;
        if (c.note_id) {
          const n = notes.find((x) => x.id === c.note_id);
          return !!n && dayOf(n) === fullest;
        }
        return !!c.photo_id &&
          cut.base.byId.get(c.photo_id)?.dayKey === fullest;
      };
      // An opener names its day: words from a note title it when the
      // day's photos in the film show what they name (#469, at chapter
      // level), not only the 1–3 prints on the page.
      const named = cut.base.photos.filter((p) =>
        days.has(p.dayKey) && cut.shown.has(p.id)
      ).map((p) => byId.get(p.id)).filter((p): p is Photo => !!p);
      // A title from the notes first (one its photos show, then any of
      // the day's), then a caption, the place last.
      const titles = headlineCandidates(tripData, language, named, own, {
        unmatched: true,
      }).candidates.map((c) => ({
        ...c,
        // A note's phrase before a caption (#562), the fullest day's first.
        score:
          (c.note_id ? c.score + 40 : c.photo_id ? c.score + 10 : c.score) -
          titleFragment(c.text) + (fromFullest(c) ? 25 : 0),
      })).sort((a, b) => b.score - a.score);
      const end = seconds + TAIL_SECONDS;
      slots.push({
        slot: `s${i}.title`,
        kind: "title",
        scene: i,
        photo_id: null,
        max_picks: 1,
        candidates: readable(titles, end - SK_OPENER_AT[0]),
        shown,
      });
      // A line of the day its prints show comes first (#569: a chapter of
      // Days 5–6 with Day 6 prints writes a Day 6 line).
      const printDays = new Set(
        s.photo_ids.map((id) => cut.base.byId.get(id)?.dayKey),
      );
      // What the chapter's photos show (their descriptions, captions and
      // places): a line about it ranks up, a line naming a destination
      // none of them shows ranks down (#569: "Today we decided to go
      // visit body shop." under a canyon's photos).
      const seen = photoStems(
        cut.base.photos.filter((p) => days.has(p.dayKey)).map((p) =>
          byId.get(p.id)
        ),
      );
      const sameDay = (list: SlotCandidate[]) =>
        list.map((c) => {
          const n = c.note_id ? notes.find((x) => x.id === c.note_id) : null;
          const day = n && printDays.has(dayOf(n)) ? SAME_DAY_BONUS : 0;
          return { ...c, score: c.score + day + photoFit(c.text, seen) };
        }).filter((c) => !namesUnseenPlace(c.text, seen))
          .sort((a, b) => b.score - a.score);
      const lines = sameDay(noteLineCandidates(
        tripData,
        own,
        SK_DAY_LINE_CHARS,
        2,
        true,
      ));
      // The first line may also be the page's only one (#559): up to 56
      // characters, read from its earlier start. Those rank after every
      // line that leaves room for a second.
      const short = readable(lines, end - SK_OPENER_AT[1]);
      const solo = readable(
        sameDay(
          noteLineCandidates(tripData, own, SK_SOLE_LINE_CHARS, 2, true),
        ),
        end - SK_SOLE_LINE_AT,
      ).filter((c) => !short.some((s) => s.id === c.id));
      if (short.length + solo.length > 0) {
        slots.push({
          slot: `s${i}.line1`,
          kind: "line",
          scene: i,
          photo_id: null,
          max_picks: 1,
          candidates: [...short, ...solo],
          sole: new Set(solo.map((c) => c.id)),
          shown,
        });
      }
      const second = readable(lines, end - SK_OPENER_AT[2]);
      if (second.length > 0) {
        slots.push({
          slot: `s${i}.line2`,
          kind: "line",
          scene: i,
          photo_id: null,
          max_picks: 1,
          candidates: second,
          shown,
        });
      }
      return;
    }
    if (s.type === "hero" || s.type === "pair") {
      s.photo_ids.forEach((id, k) => {
        // A carried photo keeps the place its flight wrote.
        if (id === s.carry_in) return;
        const p = byId.get(id);
        if (!p) return;
        // Only that photo's Journal day's notes (#557).
        const day = cut.base.byId.get(id)?.dayKey;
        const about = notes.filter((n) =>
          n.photo_id === id ||
          (!isBackfilled(n) && dayOf(n) === day && noteBelongsToPhoto(n, p))
        );
        const fromNotes = noteLineCandidates(
          tripData,
          about,
          SK_CAPTION_CHARS,
          2,
          true,
        ).map((c) => ({ ...c, photo_id: id, score: c.score + 100 }));
        const caption = p.caption?.trim();
        const place = p.place_text?.trim();
        const candidates: SlotCandidate[] = [
          ...fromNotes,
          ...(caption && [...caption].length <= SK_CAPTION_CHARS
            ? [{
              id: `c:${id}`,
              text: caption,
              note_id: null,
              photo_id: id,
              score: 50,
            }]
            : []),
          ...(place && place !== caption
            ? [{
              id: `p:${id}`,
              text: place,
              note_id: null,
              photo_id: id,
              score: 10,
            }]
            : []),
        ];
        const fit = readable(candidates, seconds + TAIL_SECONDS - CAPTION_AT);
        if (fit.length === 0) return;
        slots.push({
          slot: `s${i}.cap${k + 1}`,
          kind: "caption",
          scene: i,
          photo_id: id,
          max_picks: 1,
          candidates: fit,
        });
      });
    }
  });
  return slots;
}

// A title that opens on a preposition ("From Muscat", "In Nishapur
// Iran") reads as a piece of a sentence: it ranks below a name.
const OPENS_ON_PREPOSITION =
  /^(in|from|after|before|to|at|on|with|by|for|of|into|near|в|во|из|после|до|на|с|со|к|по|для|у)\s/iu;

// Common verbs in their base form: a phrase with one ("Jump over over",
// "Course enjoy", "Pick ourselves") reads as a piece of a sentence.
const BASE_VERB =
  /^(?:jump|pick|enjoy|go|get|see|buy|try|walk|eat|take|make|do|have|visit|find|swim|drive|sit|stay|come|look|feel|know|want|need|like|love|say|tell|think|ourselves|myself|themselves)$/iu;

// How much code's ranking lowers title [text] (#559: its fallback when
// the director doesn't pick): a phrase that opens on a preposition, holds
// a base-form verb or a pronoun, or repeats a word reads as a fragment.
function titleFragment(text: string): number {
  const words = text.toLowerCase().match(/\p{L}+/gu) ?? [];
  return (OPENS_ON_PREPOSITION.test(text) ? 8 : 0) +
    (words.some((w) => BASE_VERB.test(w)) ? 8 : 0) +
    (new Set(words).size < words.length ? 8 : 0);
}

// A line's fit with its chapter's photos (#569): + when it names what
// they show, − when it names a destination ("visit X", "went to X") none
// of them shows.
export const PHOTO_MATCH_BONUS = 12;
export const UNSEEN_PLACE_PENALTY = 40;

const STOP = new Set([
  "this",
  "that",
  "with",
  "from",
  "there",
  "their",
  "they",
  "were",
  "have",
  "been",
  "into",
  "just",
  "like",
  "really",
  "basically",
  "today",
  "about",
  "around",
  "some",
  "very",
  "what",
  "when",
  "where",
  "which",
  "people",
  "person",
  "decided",
]);

// The word stems (5 letters, words of 4+) of [text], stop words aside.
function stems(text: string): string[] {
  return (text.toLowerCase().match(/\p{L}{4,}/gu) ?? [])
    .filter((w) => !STOP.has(w))
    .map((w) => w.slice(0, 5));
}

export function photoStems(
  photos: readonly (Photo | undefined)[],
): Set<string> {
  return new Set(
    photos.flatMap((p) =>
      p
        ? stems(
          [p.summary, p.caption, p.place_text].filter((x) => x).join(" "),
        )
        : []
    ),
  );
}

const DESTINATION =
  /\b(?:visit(?:ed|ing)?|went to|go to|going to|drove to|headed to|arrived (?:at|in))\s+(?:the\s+|a\s+)?([^.,!?;]+)/iu;

// [text] sends the trip somewhere none of the photos [seen] shows, in
// common words ("…go visit body shop." under a canyon's photos): a
// dictation slip or another day's errand, never a chapter's words (#569).
// A name ("visit Wadi Shab") can't be checked against the photos'
// descriptions, so it never counts.
export function namesUnseenPlace(
  text: string,
  seen: ReadonlySet<string>,
): boolean {
  if (seen.size === 0) return false;
  const dest = text.match(DESTINATION)?.[1];
  if (!dest) return false;
  const words = dest.trim().split(/\s+/u).slice(0, 3);
  if (words.some((w) => /^\p{Lu}/u.test(w))) return false;
  const named = stems(words.join(" "));
  return named.length > 0 && !named.some((w) => seen.has(w));
}

export function photoFit(text: string, seen: ReadonlySet<string>): number {
  if (namesUnseenPlace(text, seen)) return -UNSEEN_PLACE_PENALTY;
  return stems(text).some((w) => seen.has(w)) ? PHOTO_MATCH_BONUS : 0;
}

// What a line of the day an opener's prints show gains over another day's
// of its chapter (#569).
const SAME_DAY_BONUS = 30;

// The note pages first (the strongest words), then the openers' titles
// and lines, the captions last.
const ORDER: SkSlotKind[] = ["note", "title", "line", "caption"];

// Each slot's words (#557): the director's pick from the slot's own list
// that shows nothing the film already shows, else the top candidate that
// doesn't. [shown]: words the film shows anyway (the memory's name).
export function resolveSkSlots(
  slots: readonly SkSlot[],
  picks: SlotPicks | null,
  shown: readonly string[],
): Map<string, SkSlotResult> {
  const lines: string[] = [];
  const titles: string[] = shown.filter((t) => t.trim());
  const notesOnPages = new Set<string>();
  const results = new Map<string, SkSlotResult>();
  const ordered = [...slots].sort((a, b) =>
    ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind) || a.scene - b.scene
  );
  const within = (a: string, b: string) =>
    norm(a).includes(norm(b)) || norm(b).includes(norm(a));
  // The same words: equal, or one holds the other's phrase of 2+ words
  // ("Bazaar place" in "Went to the bazaar place"; "Nizwa" alone may sit
  // in a line).
  const samePhrase = (a: string, b: string) => {
    const [x, y] = [norm(a), norm(b)];
    if (!x || !y) return false;
    if (x === y) return true;
    const [short, long] = x.length <= y.length ? [x, y] : [y, x];
    return short.split(" ").length >= 2 && long.includes(short);
  };
  // Pages whose first line can only be their sole one (#559).
  const soleOn = new Set<number>();
  // The words each scene already writes.
  const pageWords = new Map<number, string[]>();
  for (const slot of ordered) {
    const isTitle = slot.kind === "title";
    if (slot.slot.endsWith(".line2") && soleOn.has(slot.scene)) {
      results.set(slot.slot, {
        slot: slot.slot,
        kind: slot.kind,
        scene: slot.scene,
        photo_id: null,
        chosen: [],
        source: "none",
        reason: "the first line is the page's only one (56 characters)",
      });
      continue;
    }
    // A page never writes the same words twice (#562): a title is no
    // line's piece, nor a print's caption on its page.
    const onPage = (text: string) =>
      [...(slot.shown ?? []), ...(pageWords.get(slot.scene) ?? [])].some((
        w,
      ) => samePhrase(w, text));
    const free = (text: string) =>
      !onPage(text) && (isTitle
        ? !titles.some((t) => sameLine(t, text)) &&
          !lines.some((l) => sameLine(l, text) || repeatsTitle(l, text))
        : !lines.some((l) => within(l, text)) &&
          !titles.some((t) => samePhrase(t, text)));
    const pick = picks?.[slot.slot];
    const { chosen, problems, source } = choose(slot, pick, {
      freeText: null,
      fits: (_, c) =>
        !free(c.text)
          ? "shows words the film already shows"
          : slot.kind === "note" && c.note_id && notesOnPages.has(c.note_id)
          ? "the other note page's note"
          : null,
    });
    for (const c of chosen) {
      if (slot.sole?.has(c.id)) soleOn.add(slot.scene);
      (isTitle ? titles : lines).push(c.text);
      pageWords.set(slot.scene, [...(pageWords.get(slot.scene) ?? []), c.text]);
      if (slot.kind === "note" && c.note_id) notesOnPages.add(c.note_id);
    }
    const reason = source === "director"
      ? problems.length > 0
        ? `director's pick; dropped ${problems.join("; ")}`
        : "director's pick"
      : source === "none"
      ? (problems.length > 0 ? `${problems.join("; ")}; ` : "") +
        (slot.candidates.length === 0
          ? slot.kind === "title"
            ? "nothing names it: the app shows the day"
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
      scene: slot.scene,
      photo_id: slot.photo_id,
      chosen,
      source,
      reason,
    });
  }
  return results;
}

// --- The director's call ----------------------------------------------------

export const pickSunkissedLinesTool: ToolDefinition = {
  name: "pick_sunkissed_lines",
  description:
    "Pick the words of this memory's Sunkissed film: for every slot, a candidate id from that slot's list.",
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
                "Candidate ids from this slot's own list, exactly as listed (each begins with this slot's name): at most 1. Empty when no candidate fits.",
              items: { type: "string" },
            },
          },
          required: ["slot", "ids"],
        },
      },
    },
    required: ["picks"],
  },
};

export function buildSkPickSystemPrompt(language: "ru" | "en"): string {
  return [
    "You choose the words of a Sunkissed film — a warm summer film of a ",
    "person's trip: day pages under a graded sky or on an airmail ",
    "envelope, prints, a note page in a cold drink, a finale of every ",
    "photo. The film is already cut: its scenes, their photos and its ",
    "length are fixed. Each slot lists candidates, the person's own words, ",
    "with ids. Emit your choice with the pick_sunkissed_lines tool, one ",
    "entry per slot.\n\n",
    "Rules:\n",
    '- Every id begins with its slot\'s name ("s3.line1/n:…") and is ',
    "valid only in that slot: pick only ids from the slot's own list, ",
    "exactly as listed. Never invent an id or change a line.\n",
    "- sN.title opens a day page: a place, event or moment from that ",
    "day's notes — a few words that name it, never half a sentence. A ",
    "name from the notes beats the bare place.\n",
    "- sN.line1 and sN.line2 sit under it: what that day felt like, then ",
    "the specific details (places, food, names, firsts). They say ",
    "different things, and not what the title says. A line1 candidate ",
    "marked sole_line is longer: picking it leaves no line2 on that page, ",
    "so pick one only when it says more than two shorter lines would.\n",
    "- sN.capK captions a print: the note line about that photo when it ",
    "has one, else its caption, else its place.\n",
    "- note and note2 are the note pages: the line that best holds the ",
    "trip's feeling, from different notes.\n",
    "- The person's own voice stays: short dictated lines are fine. A ",
    "generic line only when nothing else is there.\n",
    "- Never the same words twice in the film.\n",
    `- The notes' language: ${language === "ru" ? "Russian" : "English"}.`,
  ].join("");
}

// What the director sees (#557): the memory's facts, the cut scenes with
// their photos and Journal days, and every slot with its candidates.
export function buildSkPickInput(
  tripData: TripData,
  cut: SkCut,
  slots: readonly SkSlot[],
  analyses: ReadonlyMap<string, { summary: string; hero_score: number }>,
  clock: (
    iso: string | null,
    item?: { utc_offset_minutes?: number | null },
  ) => string | null,
) {
  const { trip } = tripData;
  const byId = new Map(tripData.photos.map((p) => [p.id, p]));
  const photo = (id: string) => {
    const p = byId.get(id);
    return {
      photo_id: id,
      day: cut.base.byId.get(id)?.day ?? null,
      time: p ? clock(p.taken_at ?? p.created_at, p) : null,
      summary: analyses.get(id)?.summary ?? null,
      caption: p?.caption?.trim() || null,
      place: p?.place_text?.trim() || null,
    };
  };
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
      day: noteAboutDay(tripData, n, n.day_date),
      written_at: clock(
        n.legacy || isBackfilled(n) ? null : n.taken_at ?? n.created_at ?? null,
        n,
      ),
      photo_id: n.photo_id ?? null,
      text: n.content,
    })),
    scenes: cut.scenes.map((s, i) => ({
      scene: `s${i}`,
      type: s.type,
      days: s.type === "day" || s.type === "route"
        ? skPageDays(cut, i).numbers
        : undefined,
      photos: s.photo_ids.map(photo),
    })),
    slots: slots.map((s) => ({
      slot: s.slot,
      candidates: s.candidates.map((c) => ({
        id: scopedId(s.slot, c.id),
        text: c.text,
        ...(s.sole?.has(c.id) ? { sole_line: true } : {}),
      })),
    })),
  };
}
