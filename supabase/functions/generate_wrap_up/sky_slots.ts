// Sky Story's words, picked from code's candidates (#463, as Neon's #454
// and Golden Vows' #458).
//
// The pages are cut by code (sky_skeleton.ts). Each place on a page that
// shows words is a slot with up to MAX_SLOT_CANDIDATES candidates, each
// with a stable id; the director only picks ids (pick_sky_lines) and may
// write a headline of its own. Anything else takes the slot's top
// candidate; nothing is rewritten.
//
// Slots of page K:
// - pK.headline (≤ 32): names the page — its place, a caption that names
//   something, a name or phrase of its own notes, in the notes' language;
//   never the memory's name, a clock time or "Day N". Nothing fits: null,
//   and the app shows the place, else "Day N".
// - pK.lineN: a line of a note that belongs to the page — the note's own
//   photo's page, else the page whose photos it was written among (the
//   #456 rule, a hard filter). A page of one day has line1 and line2; a
//   page of several days a line of each of its days with notes (at most
//   SKY_GROUP_LINES). A note of a day without photos plays on the nearest
//   page only when that page's own days have no note.
// - pK.sky_line (≤ 70): only on a page without a note line — the user's
//   captions of the page's photos (the hero shows its own) and its other
//   places (its headline names the main one), or the director's words made
//   only of the user's (skyWordsProblem). Nothing to build it from: no
//   slot, no line — never filler.
// The opening and the outro show the memory's name exactly: no slot.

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
  opensOnBackReference,
  sentencesOf,
} from "./excerpts.ts";
import { themeTemplate } from "./film_template.ts";
import {
  choose,
  freeTextProblem,
  hash,
  isBackfilled,
  isNameOnly,
  linesOf,
  matchesPhotos,
  namePhrases,
  namesOf,
  nearestDayChapter,
  norm,
  notAName,
  noteAboutDay,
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
  wordGuard,
  wordsProblem,
  writtenLanguage,
} from "./film_slots.ts";
import { repeatsTitle, sameLine } from "./neon_night.ts";
import { tripLogicalDays } from "./logical_day.ts";
import { MAX_SKY_HEADLINE_CHARS, MAX_SKY_LINE_CHARS } from "./sky_story.ts";
import type { SkySkeleton } from "./sky_skeleton.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

// Lines on a page of one day: about two fit a note card (#419).
export const SKY_LINES_PER_PAGE = 2;
// A page of several days: a line of each of its days, at most this many.
export const SKY_GROUP_LINES = 3;
// A note line's most characters (the app shows only what fits its card).
// A page's words, as the app's fonts hold them (#463; measured on the
// real fonts: a card's three lines ≈ 88 characters, the fly-out's sky ≈ 97
// — Cyrillic runs wider), with room for word wrap. A line alone always
// fits a card.
export const SKY_CARD_CHARS = 80;
export const SKY_SKY_CHARS = 90;
export const MAX_SKY_NOTE_LINE_CHARS = SKY_CARD_CHARS;

export type SkySlotKind = "line" | "sky_line" | "headline";

export interface SkySlot {
  // "p1.headline", "p1.line1", "p1.sky_line".
  slot: string;
  kind: SkySlotKind;
  // 0-based page.
  page: number;
  // A grouped page's line: the day its candidates come from.
  day?: string;
  max_picks: number;
  // Whether the director may write its own words here.
  free: boolean;
  candidates: SkySlotCandidate[];
  // A headline: what its photos show — the director's own words must
  // match it too (#469). Not sent to the director.
  seen?: PhotoWords;
}

export type SkySlotCandidate = SlotCandidate;

// The language of the film's words: the notes', else the app's.
export function skyLanguage(
  tripData: TripData,
  language: WrapUpLanguage,
): "ru" | "en" {
  return writtenLanguage(tripData) ?? language;
}

// A note's day (#468): the Journal day it was added to — never a day from
// when it was typed; a note written during the trip that says "вчера…"
// the day before (noteAboutDay), a backfilled one never.
export function skyNoteDay(
  tripData: TripData,
  days: ReadonlyMap<string, string | null>,
  n: Note,
): string {
  return noteAboutDay(tripData, n, days.get(`note:${n.id}`) ?? n.day_date);
}

// Where each note plays (#463, #468): the page of its own photo, else a
// page of its Journal day — among a day's parts, the one whose photos it
// was written among (a backfilled note: the one whose photos show what it
// says) — else, for a day without film photos, the page nearest its day
// (the earlier on a tie), even one with notes of its own: a note always
// plays. null only without pages.
export function skyNoteHomes(
  tripData: TripData,
  skeleton: SkySkeleton,
): Map<string, number | null> {
  const days = tripLogicalDays(tripData);
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const pages = skeleton.pages;
  const homes = new Map<string, number | null>();
  for (const n of notes) {
    const own = pages.findIndex((p) =>
      p.photos.some((x) => x.id === n.photo_id)
    );
    const day = skyNoteDay(tripData, days, n);
    const onDay = pages.flatMap((p, k) => p.days.includes(day) ? [k] : []);
    const page = own >= 0
      ? own
      : onDay.length === 1
      ? onDay[0]
      : onDay.length > 1
      ? onDay[noteScene(onDay.map((k) => pages[k].photos), n)]
      : nearestDayChapter(pages, day);
    homes.set(n.id!, page >= 0 ? page : null);
  }
  return homes;
}

// Every slot of the film with its candidates (#463).
export function buildSkySlots(
  tripData: TripData,
  skeleton: SkySkeleton,
  appLanguage: WrapUpLanguage,
): SkySlot[] {
  const language = skyLanguage(tripData, appLanguage);
  const theme = lineThemeFor(themeTemplate(tripData.trip.vibes));
  const days = tripLogicalDays(tripData);
  const noteDay = (n: Note) => skyNoteDay(tripData, days, n);
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const homes = skyNoteHomes(tripData, skeleton);
  const lineCandidates = (own: readonly Note[]) =>
    noteLineCandidates(tripData, own, MAX_SKY_NOTE_LINE_CHARS);
  const slots: SkySlot[] = [];
  skeleton.pages.forEach((page, k) => {
    const slot = `p${k + 1}`;
    const own = notes.filter((n) => homes.get(n.id!) === k);

    // Its lines. A note of a day without film photos homed here (#468)
    // gets a slot of its own, so it always plays.
    const foreign = [
      ...new Set(
        own.map(noteDay).filter((d) => !page.days.includes(d)),
      ),
    ].sort();
    const mine = own.filter((n) => page.days.includes(noteDay(n)));
    let lineSlots: SkySlot[];
    if (page.days.length === 1) {
      const candidates = lineCandidates(mine);
      lineSlots = candidates.length === 0 ? [] : Array.from(
        { length: Math.min(SKY_LINES_PER_PAGE, candidates.length) },
        (_, j) => ({
          slot: `${slot}.line${j + 1}`,
          kind: "line" as const,
          page: k,
          max_picks: 1,
          free: false,
          candidates,
        }),
      );
    } else {
      // A line of each of its days with notes (#463), the best days when
      // more have notes than fit.
      const byDay = page.days.map((day) => ({
        day,
        candidates: lineCandidates(mine.filter((n) => noteDay(n) === day)),
      })).filter((d) => d.candidates.length > 0);
      const best = [...byDay].sort((a, b) =>
        b.candidates[0].score - a.candidates[0].score
      ).slice(0, SKY_GROUP_LINES);
      lineSlots = byDay.filter((d) => best.includes(d)).map((d, j) => ({
        slot: `${slot}.line${j + 1}`,
        kind: "line" as const,
        page: k,
        day: d.day,
        max_picks: 1,
        free: false,
        candidates: d.candidates,
      }));
    }
    for (const day of foreign) {
      const candidates = lineCandidates(own.filter((n) => noteDay(n) === day));
      if (candidates.length === 0) continue;
      lineSlots.push({
        slot: `${slot}.line${lineSlots.length + 1}`,
        kind: "line" as const,
        page: k,
        day,
        max_picks: 1,
        free: false,
        candidates,
      });
    }
    slots.push(...lineSlots);

    // Its sky line, only without a note line: the page's captions (the
    // hero's shows on the hero) and places; nothing → no slot.
    if (lineSlots.length === 0) {
      const captions = page.extras.flatMap((p) => {
        const c = p.caption?.trim();
        return c && [...c].length <= MAX_SKY_LINE_CHARS
          ? [{
            id: `c:${p.id}`,
            text: c,
            note_id: null,
            photo_id: p.id,
            score: 40 + excerptScore(c, theme),
          }]
          : [];
      });
      // Places other than the page's own (its headline names that one).
      const main = placeOf(page.photos);
      const others = [
        ...new Set(page.photos.map((p) => p.place_text?.trim() ?? "")),
      ].filter((t) => t && t !== main && [...t].length <= MAX_SKY_LINE_CHARS);
      const placeLine = others.map((t) => ({
        id: `p:${hash(t)}`,
        text: t,
        note_id: null,
        photo_id: null,
        score: 10,
      }));
      const candidates = topDistinct([...captions, ...placeLine]);
      if (candidates.length > 0) {
        slots.push({
          slot: `${slot}.sky_line`,
          kind: "sky_line",
          page: k,
          max_picks: 1,
          free: true,
          candidates,
        });
      }
    }

    // Its headline: names the page, from its own notes and photos — a
    // grouped page's from the day of its hero (#469). Words from a note
    // count only when its photos show what they name; a note that is a
    // name alone ("Nizwa") names its page.
    const heroDay = page.days.length > 1 ? page.hero.day_date : null;
    const named = heroDay
      ? page.photos.filter((p) => p.day_date === heroDay)
      : page.photos;
    const { candidates: headlines, seen } = headlineCandidates(
      tripData,
      language,
      named,
      mine.filter((n) => !heroDay || noteDay(n) === heroDay),
    );
    slots.push({
      slot: `${slot}.headline`,
      kind: "headline",
      page: k,
      max_picks: 1,
      free: true,
      candidates: headlines,
      seen,
    });
  });
  return slots;
}

const place = placeOf;

// A page's lines (#463), shared with Sunkissed (#557): the clean
// sentences and clauses of [own] up to [maxChars], specific ones only
// while there are any, one line of every note kept on the list.
export function noteLineCandidates(
  tripData: TripData,
  own: readonly Note[],
  maxChars: number,
  minWords = 1,
  // Only lines that make sense alone (#562, Sunkissed): none opening on a
  // pronoun that points back at something unseen.
  standAlone = false,
): SlotCandidate[] {
  const theme = lineThemeFor(themeTemplate(tripData.trip.vibes));
  const lines = own.flatMap((n) => linesOf(n, theme))
    .filter((l) => [...l.text].length <= maxChars)
    .filter((l) => l.text.trim().split(/\s+/u).length >= minWords)
    // A line opens a sentence or with a capital, never mid-sentence
    // (#505: "found one of the more stunning night skies…").
    .filter((l) => isCleanClause(l.text, l.opens))
    .filter((l) => !standAlone || !opensOnBackReference(l.text));
  const specific = lines.some((l) => l.tier !== "generic");
  const candidates = lines.filter((l) => !specific || l.tier !== "generic")
    .map((l) => ({
      id: noteLineId(l.note.id!, l.text),
      text: l.text,
      note_id: l.note.id!,
      photo_id: l.note.photo_id ?? null,
      score: l.score + TIER_BONUS[l.tier],
    }));
  // One line of every note stays on the list (#469: a long note's many
  // pieces never push a short note off it).
  const best = new Map<string, SlotCandidate>();
  for (const c of candidates) {
    const b = best.get(c.note_id!);
    if (!b || c.score > b.score) best.set(c.note_id!, c);
  }
  return topDistinct(candidates, [...best.values()]);
}

// A page's titles (#463, #469), shared with Sunkissed (#557): its place,
// its photos' captions, and names and phrases of [notes] — words from a
// note only when [named]'s photos show what they name; a note that is a
// name alone names its page. Never the memory's name, never half a
// sentence.
export function headlineCandidates(
  tripData: TripData,
  language: "ru" | "en",
  named: readonly Photo[],
  notes: readonly Note[],
  // Sunkissed's day openers (#557): a phrase of the day's own notes may
  // name its chapter though no photo shows it, ranked below every phrase
  // a photo shows (`unmatched` on the candidate's score: −20). Sky: never.
  options: { unmatched?: boolean } = {},
): { candidates: SlotCandidate[]; seen: PhotoWords } {
  const names = namesOf(tripData);
  const theme = lineThemeFor(themeTemplate(tripData.trip.vibes));
  const memoryName = tripData.trip.name?.trim() ?? "";
  const title = (text: string, scored: boolean, needsSpace = false) => {
    const t = titleText(
      text,
      MAX_SKY_HEADLINE_CHARS,
      language,
      names,
      needsSpace,
      scored,
      theme,
    );
    // Never the memory's name: the opening shows it.
    return t && !sameLine(t, memoryName) && !notAName(t) ? t : null;
  };
  const seen = photoWords(named);
  const headlines: SlotCandidate[] = [];
  if (place(named)) {
    const t = title(place(named)!, false);
    if (
      t && !(language === "ru" && !/\p{Script=Cyrillic}/u.test(t))
    ) {
      headlines.push({
        id: `p:${hash(t)}`,
        text: t,
        note_id: null,
        photo_id: null,
        score: 30,
      });
    }
  }
  for (const p of named) {
    const t = p.caption && title(p.caption, true);
    if (t) {
      headlines.push({
        id: `c:${p.id}`,
        text: t,
        note_id: null,
        photo_id: p.id,
        score: 20 + excerptScore(t, theme),
      });
    }
  }
  // Its own days' notes only (#468: a photoless day's note plays here,
  // it doesn't name the page).
  for (const n of notes) {
    if (isNameOnly(n.content)) {
      const t = title(n.content.trim().replace(/[.!…]+$/u, ""), false);
      if (t) {
        headlines.push({
          id: noteLineId(n.id!, t),
          text: t,
          note_id: n.id!,
          photo_id: null,
          score: 35,
        });
      }
      continue;
    }
    const noteTitle = (t: string | null) =>
      t && (options.unmatched || matchesPhotos(t, seen)) ? t : null;
    // A phrase no photo shows ranks below every one a photo does.
    const shown = (t: string) => matchesPhotos(t, seen) ? 0 : -20;
    // A name from a list or a measurement ("Iran Carpet Company ICC",
    // from "• Creation: Produced by…"), or one that reads like a firm,
    // never beats the page's caption or place (#469).
    const lists = sentencesOf(n.content).filter(isMeasurement);
    const listLike = (t: string) =>
      lists.some((s) => s.includes(t)) ||
      /\b(company|inc|ltd|llc|corp(oration)?|group|компания)\b/iu.test(t) ||
      /\b\p{Lu}{2,}\b/u.test(t);
    for (const phrase of namePhrases(n.content)) {
      // Several words: a lone capitalised word opens a sentence more
      // often than it names one.
      const t = noteTitle(title(phrase, false, true));
      if (t) {
        headlines.push({
          id: noteLineId(n.id!, t),
          text: t,
          note_id: n.id!,
          photo_id: null,
          score: (listLike(t) ? 5 : 15) + shown(t),
        });
      }
    }
    for (const phrase of notePhrases(n.content)) {
      const t = noteTitle(title(
        phrase.charAt(0).toUpperCase() + phrase.slice(1),
        false,
      ));
      if (t) {
        headlines.push({
          id: noteLineId(n.id!, t),
          text: t,
          note_id: n.id!,
          photo_id: null,
          score: (listLike(t) ? 4 : 12) + shown(t),
        });
      }
    }
  }
  return { candidates: topDistinct(headlines), seen };
}

export interface SkySlotResult {
  slot: string;
  kind: SkySlotKind;
  chosen: SlotChosen[];
  source: "director" | "code" | "none";
  reason: string;
  // A headline: candidates ranked above the chosen one that were left out
  // only for a phrase of their own page's line (#561). The film plays the
  // first again when the length trims drop that line.
  blocked?: string[];
}

export interface SkyResolveOptions {
  language: "ru" | "en";
  names: ReadonlySet<string>;
  // What the director's own words may say; none: no check.
  guard?: WordGuard;
  // Words the film shows anyway: the memory's name, the heroes' captions.
  shown: readonly string[];
}

// Small words a headline or sky line may add to the user's (#463): the
// joints of a phrase, never its facts.
const JOINING_WORDS = new Set([
  "a",
  "an",
  "the",
  "and",
  "or",
  "of",
  "in",
  "on",
  "at",
  "to",
  "by",
  "for",
  "with",
  "from",
  "into",
  "over",
  "under",
  "after",
  "before",
  "our",
  "my",
  "your",
  "we",
  "you",
  "us",
  "is",
  "it",
  "its",
  "this",
  "that",
  "then",
  "all",
  "day",
  "night",
  "morning",
  "evening",
  "first",
  "last",
  "one",
  "two",
  "three",
  "и",
  "в",
  "во",
  "на",
  "с",
  "со",
  "к",
  "ко",
  "по",
  "за",
  "под",
  "над",
  "из",
  "у",
  "о",
  "об",
  "для",
  "до",
  "после",
  "а",
  "но",
  "наш",
  "наша",
  "наше",
  "наши",
  "мы",
  "день",
  "ночь",
  "утро",
  "вечер",
  "первый",
  "последний",
]);

// Why the director's own [text] can't play on a Sky page (#463: the
// user's rule — only from their captions, places and notes; names as
// written; nothing only the photo descriptions say), or null.
export function skyWordsProblem(
  text: string,
  guard: WordGuard,
): string | null {
  const shared = wordsProblem(text, guard);
  if (shared) return shared;
  for (const raw of text.split(/[^\p{L}\p{N}'’]+/u).filter(Boolean)) {
    const w = raw.replace(/['’]s?$/u, "").toLowerCase();
    if (/^\p{N}+$/u.test(w) || JOINING_WORDS.has(w)) continue;
    if (!guard.own.has(w)) return `«${raw}»: not in the user's words`;
  }
  return null;
}

// The guard for [tripData]: the user's words only (Sky has no lines of
// its own).
export function skyWordGuard(
  tripData: TripData,
  summaries: ReadonlyMap<string, string>,
): WordGuard {
  return wordGuard(tripData, summaries);
}

// Lines first (the user's words), then the sky lines, the headlines last
// — so a headline never takes a line's words.
const ORDER: SkySlotKind[] = ["line", "sky_line", "headline"];

const MAX_FREE: Record<SkySlotKind, number> = {
  line: 0,
  sky_line: MAX_SKY_LINE_CHARS,
  headline: MAX_SKY_HEADLINE_CHARS,
};

// Each slot's words (#463): the director's pick from the slot's own list
// that shows nothing the film already shows, else the top candidate.
export function resolveSkySlots(
  slots: readonly SkySlot[],
  picks: SlotPicks | null,
  options: SkyResolveOptions,
): Map<string, SkySlotResult> {
  const lines: string[] = [];
  // Each page's lines (#561: a headline is never a phrase of its own
  // page's line; another page's line may name the same place).
  const pageLines = new Map<string, string[]>();
  const pageOf = (slot: string) => slot.split(".")[0];
  const titles: string[] = options.shown.filter((t) => t.trim());
  const results = new Map<string, SkySlotResult>();
  const ordered = [...slots].sort((a, b) =>
    ORDER.indexOf(a.kind) - ORDER.indexOf(b.kind)
  );
  for (const slot of ordered) {
    const isLine = slot.kind !== "headline";
    // A line never repeats another, nor a clause of it.
    const within = (a: string, b: string) =>
      norm(a).includes(norm(b)) || norm(b).includes(norm(a));
    const freeElsewhere = (text: string) =>
      isLine
        ? !lines.some((l) => sameLine(l, text) || within(l, text)) &&
          !titles.some((t) => sameLine(t, text))
        : !titles.some((t) => sameLine(t, text)) &&
          !lines.some((l) => sameLine(l, text));
    const onItsPage = (text: string) =>
      !isLine &&
      (pageLines.get(pageOf(slot.slot)) ?? []).some((l) =>
        repeatsTitle(l, text, true)
      );
    const free = (text: string) => freeElsewhere(text) && !onItsPage(text);
    const pick = picks?.[slot.slot];
    const picked = choose(slot, pick, {
      freeText: slot.free
        ? (text) =>
          freeTextProblem(text, options, MAX_FREE[slot.kind], false) ??
            (options.guard ? skyWordsProblem(text, options.guard) : null) ??
            // A headline names something (#505: never "found a way
            // through", never "Wow").
            (slot.kind === "headline" && notAName(text)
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
        const page = pageOf(slot.slot);
        pageLines.set(page, [...(pageLines.get(page) ?? []), c.text]);
      }
    }
    const reason = source === "director"
      ? problems.length > 0
        ? `director's pick; dropped ${problems.join("; ")}`
        : "director's pick"
      : source === "none"
      ? (problems.length > 0 ? `${problems.join("; ")}; ` : "") +
        (slot.candidates.length === 0
          ? slot.kind === "headline"
            ? "nothing names it: the app shows the place, else the day"
            : "no candidates"
          : "every candidate shows words the film already shows")
      : !picks
      ? "no director picks: top candidate"
      : !pick
      ? "director left it: top candidate"
      : problems.length > 0
      ? `${problems.join("; ")} → top candidate`
      : "director picked none: top candidate";
    const top = chosen[0]
      ? slot.candidates.findIndex((c) => c.id === chosen[0].id)
      : slot.candidates.length;
    const blocked = isLine ? [] : slot.candidates
      .slice(0, top < 0 ? slot.candidates.length : top)
      .filter((c) => freeElsewhere(c.text) && onItsPage(c.text))
      .map((c) => c.text);
    results.set(slot.slot, {
      slot: slot.slot,
      kind: slot.kind,
      chosen,
      source,
      reason,
      ...(blocked.length > 0 ? { blocked } : {}),
    });
  }
  return results;
}

// The notes on no page's list, and why (#463).
export function skyUnlistedNotes(
  tripData: TripData,
  skeleton: SkySkeleton,
  slots: readonly SkySlot[],
): { note_id: string; text: string; reason: string }[] {
  const listed = new Set(
    slots.filter((s) => s.kind === "line").flatMap((s) =>
      s.candidates.map((c) => c.note_id)
    ),
  );
  const theme = lineThemeFor(themeTemplate(tripData.trip.vibes));
  const homes = skyNoteHomes(tripData, skeleton);
  return tripData.notes.filter((n) =>
    n.id && n.content.trim() && !listed.has(n.id)
  ).map((n) => {
    const lines = linesOf(n, theme);
    const reason = homes.get(n.id!) === null || !homes.has(n.id!)
      ? "on no page (the film has no pages)"
      : isNameOnly(n.content)
      ? "a name alone: its page's headline, not a line"
      : lines.length === 0
      ? sentencesOf(n.content).every(isDrugReference)
        ? "no line left after the drug filter"
        : "no sentence or clause short enough for a line"
      : lines.every((l) => isGeneric(l.text))
      ? "only generic lines, and its page has a specific one"
      : `no line fits a page (≤ ${MAX_SKY_NOTE_LINE_CHARS} chars)`;
    return { note_id: n.id!, text: n.content, reason };
  });
}

// --- The director's call ----------------------------------------------------

export const pickSkyLinesTool: ToolDefinition = {
  name: "pick_sky_lines",
  description:
    "Pick the words of this memory's Sky Story film: for every slot, candidate ids from that slot's list.",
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
                "Only for slots with free: true — your own words, whenever they are better than the candidates, at most the slot's max_chars, in the notes' language, made only of the person's own words. Otherwise null.",
            },
          },
          required: ["slot", "ids", "free_title"],
        },
      },
    },
    required: ["picks"],
  },
};

export function buildSkyPickSystemPrompt(language: "ru" | "en"): string {
  return [
    "You choose the words of a Sky Story film — a hot-air balloon rising ",
    "through a dusk-to-night sky, one page per day of a person's memory. ",
    "The film is already cut: its pages, their photos and its length are ",
    "fixed. Each slot lists candidate lines, the person's own words, with ",
    "ids. Emit your choice with the pick_sky_lines tool, one entry per ",
    "slot.\n\n",
    "Rules:\n",
    '- Every id begins with its slot\'s name ("p2.line1/n:…") and is ',
    "valid only in that slot: pick only ids from the slot's own list, ",
    "exactly as listed. Never invent an id or change a line.\n",
    "- Choose what best tells this memory, in this order: feelings first, ",
    "then specific details (places, food, names, firsts). A generic line ",
    "only when nothing else is there.\n",
    "- Never the same words twice in the film; a page's line1 and line2 ",
    "say different things.\n",
    "- pK.headline names page K — a place, event or moment, a few words, ",
    "never half a sentence, never the memory's name.\n",
    "- pK.sky_line: a short line on the sky of a page without a note.\n",
    "- free_title (slots with free: true): write it whenever your words ",
    "are better than the candidates — at most the slot's max_chars, in ",
    "the notes' language, built only from the person's notes, captions ",
    "and places: names exactly as written, nothing only the photo ",
    'descriptions say, never a clock time or "Day N", never invent facts. ',
    "Nothing to build it from: null.\n",
    `- The notes' language: ${language === "ru" ? "Russian" : "English"}.`,
  ].join("");
}

// What the director sees (#463): the memory's facts, the cut pages and
// every slot with its candidates.
export function buildSkyPickInput(
  tripData: TripData,
  skeleton: SkySkeleton,
  slots: readonly SkySlot[],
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
    pages: skeleton.pages.map((p, k) => ({
      page: `p${k + 1}`,
      days: p.days,
      hero: photo(p.hero),
      extras: p.extras.map(photo),
    })),
    slots: slots.map((s) => ({
      slot: s.slot,
      free: s.free,
      max_chars: s.free ? MAX_FREE[s.kind] : null,
      candidates: s.candidates.map((c) => ({
        id: scopedId(s.slot, c.id),
        text: c.text,
      })),
    })),
  };
}
