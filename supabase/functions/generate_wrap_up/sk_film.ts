// Sunkissed's film (#551): code's cut (sk_skeleton.ts) with its words, as
// content.sunkissed — what the player plays. Every word is the user's: the
// memory's name, the dates (written in the film's language), the quests, one
// whole line of a note (the note page's), a photo's caption, else its place.
// No director call picks anything (the film has few words); the record says
// `sunkissed_source: "code"`.

import type { TripData } from "./gather.ts";
import type { WrapUpLanguage } from "./language.ts";
import {
  linesOf,
  namesOf,
  norm,
  noteAboutDay,
  noteLineId,
  TIER_BONUS,
} from "./film_slots.ts";
import { isCleanClause, isDrugReference, isSensitive } from "./excerpts.ts";
import { skyWordGuard } from "./sky_slots.ts";
import { resolveFnSlots } from "./fn_slots.ts";
import { buildFsNoteSlot, fsLanguage } from "./fs_slots.ts";
import { fsReadSeconds } from "./fs_film.ts";
import { fsNotePhoto } from "./fs_skeleton.ts";
import { withFilmPhotos } from "./film_photos.ts";
import config from "./sunkissed.json" with { type: "json" };
import {
  beatsToSeconds,
  cutSunkissed,
  SK_BEAT,
  SK_BPM,
  SK_MAX_NOTE_PAGES,
  SK_MAX_QUESTS,
  SK_RANGE,
  type SkCut,
  type SkScene,
  type SkType,
} from "./sk_skeleton.ts";

type Note = TripData["notes"][number];

// A photo scene's handwritten line (#557): at most this many characters
// (two wrapped lines of the scene's Caveat).
export const SK_LINE_CHARS: number = config.lineChars;

// The photo scenes that may write a line of a note.
export const SK_LINE_SCENES: ReadonlySet<SkType> = new Set([
  "day",
  "route",
  "hero",
  "pair",
  "water",
  "night",
  "rack",
]);

export interface SkWords {
  note_id: string;
  text: string;
}

const noteLineIdOf = (w: SkWords) => noteLineId(w.note_id, w.text);

export const SK_VERSION = 1;

export interface SkFilmOptions {
  heroScores?: Readonly<Record<string, number>>;
  summaries?: ReadonlyMap<string, string>;
  orientations?: Readonly<Record<string, string>>;
  language?: WrapUpLanguage;
}

export interface SkPhotoContent {
  caption: string | null;
  place: string | null;
  hour: number;
  orientation: "portrait" | "landscape" | "square";
}

export interface SunkissedContent {
  sk_version: number;
  source: "code";
  bpm: number;
  title: string;
  language: "ru" | "en";
  // The dates as the film stamps them, in the film's language.
  dates: string;
  start_date: string | null;
  end_date: string | null;
  // The quest list's lines (at most 6).
  quests: string[];
  // The first note page's line, else null (older builds read only this).
  note: SkWords | null;
  // Each scene with its length; a note page its own line (`note`), a
  // photo scene the line of a note it writes (`line`), else null (#557).
  scenes: (SkScene & {
    seconds: number;
    note: SkWords | null;
    line: SkWords | null;
  })[];
  photos: Record<string, SkPhotoContent>;
  counts: { photos: number; days: number; places: number };
  seconds: number;
  // The cut's rule checks and why feature scenes are in or out, for the
  // Plan inspector (#557: read from the content, never a stale record).
  checks: SkCut["checks"];
  features: Record<string, string>;
}

export interface SunkissedFilm {
  content: SunkissedContent | null;
  cut: SkCut | null;
  checks: SkCut["checks"];
  features: Record<string, string>;
  shown: { scenes: number; photos: number };
  seconds: number;
  limit_seconds: number;
  report: { slot: string; text: string; source: "code" }[];
}

// "12 – 24 JUL 2026": the month names come from the language's locale
// (Intl), never a list of ours; a range inside a month names it once.
export function formatSkDates(
  start: string | null,
  end: string | null,
  language: "ru" | "en",
): string {
  const parse = (s: string | null) => {
    const m = s ? /^(\d{4})-(\d{2})-(\d{2})/.exec(s) : null;
    return m ? new Date(Date.UTC(+m[1], +m[2] - 1, +m[3])) : null;
  };
  const a = parse(start);
  const b = parse(end) ?? a;
  if (!a || !b) return "";
  const loc = language === "ru" ? "ru-RU" : "en-GB";
  const fmt = new Intl.DateTimeFormat(loc, {
    day: "numeric",
    month: "short",
    year: "numeric",
    timeZone: "UTC",
  });
  const parts = (d: Date) => {
    const p = fmt.formatToParts(d);
    const get = (t: string) => p.find((x) => x.type === t)?.value ?? "";
    return {
      day: get("day"),
      month: get("month").replace(/\.$/u, "").toLocaleUpperCase(loc),
      year: get("year"),
    };
  };
  const pa = parts(a);
  const pb = parts(b);
  if (a.getTime() === b.getTime()) return `${pa.day} ${pa.month} ${pa.year}`;
  if (pa.year === pb.year && pa.month === pb.month) {
    return `${pa.day} – ${pb.day} ${pa.month} ${pa.year}`;
  }
  if (pa.year === pb.year) {
    return `${pa.day} ${pa.month} – ${pb.day} ${pb.month} ${pa.year}`;
  }
  return `${pa.day} ${pa.month} ${pa.year} – ${pb.day} ${pb.month} ${pb.year}`;
}

// The note page's line: its beats are the line's reading time after a
// short lead-in, within the scene's 12 beats.
const NOTE_LEAD_SECONDS = 1.2;
const noteBeatsOf = (text: string) =>
  Math.ceil((NOTE_LEAD_SECONDS + fsReadSeconds(text)) / SK_BEAT);

export function sunkissedFilm(
  source: TripData,
  options: SkFilmOptions = {},
): SunkissedFilm {
  const tripData = withFilmPhotos(source, options.heroScores ?? {});
  const language = fsLanguage(tripData, options.language ?? "en");
  const empty: SunkissedFilm = {
    content: null,
    cut: null,
    checks: [],
    features: {},
    shown: { scenes: 0, photos: 0 },
    seconds: 0,
    limit_seconds: 0,
    report: [],
  };
  // The note pages' lines, first: each needs a page of 12 beats at most,
  // the second from another note (#557).
  const probe = cutSunkissed({
    tripData,
    noteReadBeats: [],
    heroScores: options.heroScores,
  });
  if (probe.base.photos.length === 0) return empty;
  const slot = buildFsNoteSlot(tripData, probe.base);
  const pick = (tried: ReadonlySet<string>): SkWords | null => {
    if (!slot) return null;
    const fits = {
      ...slot,
      candidates: slot.candidates.filter((c) =>
        noteBeatsOf(c.text) <= SK_RANGE.note[4] && !tried.has(c.id) &&
        !pages.some((p) => p.note_id === c.note_id)
      ),
    };
    if (fits.candidates.length === 0) return null;
    const resolved = resolveFnSlots([fits], null, {
      language,
      names: namesOf(tripData),
      guard: skyWordGuard(tripData, options.summaries ?? new Map()),
      shown: [
        tripData.trip.name,
        ...probe.base.photos.map((p) => p.caption ?? ""),
      ],
    });
    const c = resolved.get("note")?.chosen[0];
    return c?.note_id ? { note_id: c.note_id, text: c.text } : null;
  };
  const cutWith = (lines: readonly SkWords[]) =>
    cutSunkissed({
      tripData,
      noteReadBeats: lines.map((p) => noteBeatsOf(p.text)),
      heroScores: options.heroScores,
    });
  // A cut holds when it is within 75 s and shows the photos the coverage
  // rule asks for (#557: the rule comes before a long note line).
  const holds = (c: SkCut, pagesWanted: number) =>
    c.scenes.filter((s) => s.type === "note").length === pagesWanted &&
    c.checks.every((k) => k.ok || !/shown|length/.test(k.rule));
  const pages: SkWords[] = [];
  let cut = probe;
  // The first page: the best line whose page still lets the film hold,
  // else a shorter one; past a few tries, no note page (the photo scenes
  // still write their lines).
  const triedFirst = new Set<string>();
  for (let k = 0; k < 8; k++) {
    const line = pick(triedFirst);
    if (!line) break;
    triedFirst.add(noteLineIdOf(line));
    const one = cutWith([line]);
    if (holds(one, 1) || (k === 0 && !holds(probe, 0))) {
      pages.push(line);
      cut = one;
      if (holds(one, 1)) break;
      pages.pop();
      cut = probe;
    }
  }
  if (pages.length === 0 && !holds(probe, 0)) {
    // Nothing holds either way: the best line plays (as before #557).
    const line = pick(new Set());
    if (line) {
      pages.push(line);
      cut = cutWith(pages);
    }
  }
  // A second page (#557): the best line of another note that still lets
  // the film hold, else a shorter one; past a few tries, one page.
  const tried = new Set<string>();
  const first = pages[0];
  for (let k = 0; first && SK_MAX_NOTE_PAGES >= 2 && k < 8; k++) {
    const second = pick(tried);
    if (!second) break;
    tried.add(noteLineIdOf(second));
    const two = cutWith([first, second]);
    if (holds(two, 2)) {
      pages.push(second);
      cut = two;
      break;
    }
  }
  const notePages = cut.scenes.filter((s) => s.type === "note").length;
  pages.splice(notePages);
  const line = pages[0] ?? null;
  // The page's photo is the carried one; the line's own photo, when it has
  // one the film shows, is only checked, never forced.
  void fsNotePhoto;

  const plan = [...(tripData.quests ?? [])].sort((a, b) =>
    Number(!a.time) - Number(!b.time) ||
    (a.time
      ? a.day_date.localeCompare(b.day_date) || a.time.localeCompare(b.time!)
      : 0)
  ).slice(0, SK_MAX_QUESTS);

  const photos: Record<string, SkPhotoContent> = {};
  for (const p of cut.base.photos) {
    const o = options.orientations?.[p.id];
    photos[p.id] = {
      caption: p.caption,
      place: p.place,
      hour: Math.round((((p.t / 60) % 24) + 24) % 24 * 100) / 100,
      orientation: o === "portrait" || o === "square" ? o : "landscape",
    };
  }
  const lines = skSceneLines(tripData, cut, pages);
  let page = 0;
  const scenes = cut.scenes.map((s, i) => ({
    ...s,
    seconds: beatsToSeconds(s.beats),
    note: s.type === "note" ? pages[page++] ?? null : null,
    line: lines.get(i) ?? null,
  }));
  const content: SunkissedContent = {
    sk_version: SK_VERSION,
    source: "code",
    bpm: SK_BPM,
    title: tripData.trip.name,
    language,
    dates: formatSkDates(
      tripData.trip.start_date,
      tripData.trip.end_date,
      language,
    ),
    start_date: tripData.trip.start_date,
    end_date: tripData.trip.end_date,
    quests: plan.map((q) => q.title),
    note: line,
    scenes,
    photos,
    counts: {
      photos: cut.base.photos.length,
      days: cut.base.dayKeys.length,
      places: cut.base.places,
    },
    seconds: cut.seconds,
    checks: cut.checks,
    features: cut.features,
  };
  return {
    content,
    cut,
    checks: cut.checks,
    features: cut.features,
    shown: { scenes: cut.scenes.length, photos: cut.shown.size },
    seconds: cut.seconds,
    limit_seconds: cut.limit_seconds,
    report: [
      ...pages.map((p, k) => ({
        slot: k === 0 ? "note" : `note${k + 1}`,
        text: p.text,
        source: "code" as const,
      })),
      ...[...lines].map(([i, l]) => ({
        slot: `s${i}.line`,
        text: l.text,
        source: "code" as const,
      })),
    ],
  };
}

// The photo scenes' handwritten lines (#557): a scene on day pages, the
// hero, pair, water, night or rack may write one line of a note that
// belongs to its photos — written on one of them, else on the Journal day
// of one of them (a note about "yesterday" the day before, noteAboutDay);
// never a line of another day. A line is a clean sentence or clause of
// the note (it opens its sentence), up to SK_LINE_CHARS, readable within
// the scene. Each line plays once, two pieces of one sentence never, nor
// a piece of a note page's text; lines spread over the notes (a note used
// once ranks below one not used yet). By scene index.
export function skSceneLines(
  tripData: TripData,
  cut: SkCut,
  pages: readonly SkWords[],
): Map<number, SkWords> {
  const out = new Map<number, SkWords>();
  const byId = cut.base.byId;
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  const onPage = (n: Note, text: string) =>
    pages.some((p) =>
      p.note_id === n.id &&
      (norm(p.text).includes(norm(text)) || norm(text).includes(norm(p.text)))
    );
  interface Cand {
    note: Note;
    text: string;
    score: number;
    sentence: number;
    day: string;
  }
  const cands: Cand[] = [];
  for (const n of notes) {
    const day = noteAboutDay(tripData, n, n.day_date);
    for (const l of linesOf(n, null)) {
      if (!isCleanClause(l.text, l.opens) || l.tier === "generic") continue;
      if ([...l.text].length > SK_LINE_CHARS) continue;
      if (l.text.split(/\s+/u).length < 4) continue;
      if (isSensitive(l.text) || isDrugReference(l.text)) continue;
      if (onPage(n, l.text)) continue;
      cands.push({
        note: n,
        text: l.text,
        score: l.score + TIER_BONUS[l.tier] - l.k * 0.01,
        sentence: l.sentence,
        day,
      });
    }
  }
  // Which candidates each photo scene may write.
  const fits = new Map<number, Cand[]>();
  cut.scenes.forEach((s, i) => {
    if (!SK_LINE_SCENES.has(s.type) || s.photo_ids.length === 0) return;
    const days = new Set(
      s.photo_ids.map((id) => byId.get(id)?.dayKey).filter((d) => d),
    );
    const seconds = beatsToSeconds(s.beats);
    const list = cands.filter((c) =>
      (c.note.photo_id
        ? s.photo_ids.includes(c.note.photo_id) ||
          (!byId.has(c.note.photo_id) && days.has(c.day))
        : days.has(c.day)) &&
      fsReadSeconds(c.text) <= seconds
    );
    if (list.length) fits.set(i, list);
  });
  const usedNotes = new Map<string, number>();
  const usedSentences = new Set<string>();
  const usedText = new Set<string>();
  for (;;) {
    let best: { i: number; c: Cand; v: number } | null = null;
    for (const [i, list] of fits) {
      if (out.has(i)) continue;
      for (const c of list) {
        if (usedText.has(norm(c.text))) continue;
        if (usedSentences.has(`${c.note.id}|${c.sentence}`)) continue;
        // Fewer choices first, so a scene with one note still gets it.
        const v = c.score - 40 * (usedNotes.get(c.note.id!) ?? 0) -
          list.length * 0.001;
        if (!best || v > best.v) best = { i, c, v };
      }
    }
    if (!best) break;
    out.set(best.i, { note_id: best.c.note.id!, text: best.c.text });
    usedNotes.set(best.c.note.id!, (usedNotes.get(best.c.note.id!) ?? 0) + 1);
    usedSentences.add(`${best.c.note.id}|${best.c.sentence}`);
    usedText.add(norm(best.c.text));
  }
  return out;
}
