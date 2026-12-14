// Sunkissed's film (#551): code's cut (sk_skeleton.ts) with its words, as
// content.sunkissed — what the player plays. Every word is the user's: the
// memory's name, the dates (written in the film's language), the quests, one
// whole line of a note (the note page's), a photo's caption, else its place.
// No director call picks anything (the film has few words); the record says
// `sunkissed_source: "code"`.

import type { TripData } from "./gather.ts";
import type { WrapUpLanguage } from "./language.ts";
import { namesOf } from "./film_slots.ts";
import { skyWordGuard } from "./sky_slots.ts";
import { resolveFnSlots } from "./fn_slots.ts";
import { buildFsNoteSlot, fsLanguage } from "./fs_slots.ts";
import { fsReadSeconds } from "./fs_film.ts";
import { fsNotePhoto } from "./fs_skeleton.ts";
import { withFilmPhotos } from "./film_photos.ts";
import {
  beatsToSeconds,
  cutSunkissed,
  SK_BEAT,
  SK_BPM,
  SK_MAX_QUESTS,
  SK_RANGE,
  type SkCut,
  type SkScene,
} from "./sk_skeleton.ts";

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
  // The note page's line, else null.
  note: { note_id: string; text: string } | null;
  scenes: (SkScene & { seconds: number })[];
  photos: Record<string, SkPhotoContent>;
  counts: { photos: number; days: number; places: number };
  seconds: number;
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

// The note page's line: its beats at 100 bpm are the line's reading time
// after a short lead-in, within the scene's 12 beats.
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
  // The note page's line, first: it needs a page of 12 beats at most.
  const probe = cutSunkissed({
    tripData,
    noteReadBeats: null,
    heroScores: options.heroScores,
  });
  if (probe.base.photos.length === 0) return empty;
  const slot = buildFsNoteSlot(tripData, probe.base);
  let line: { note_id: string; text: string } | null = null;
  if (slot) {
    const fits = {
      ...slot,
      candidates: slot.candidates.filter((c) =>
        noteBeatsOf(c.text) <= SK_RANGE.note[4]
      ),
    };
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
    if (c?.note_id) line = { note_id: c.note_id, text: c.text };
  }
  const cut = line
    ? cutSunkissed({
      tripData,
      noteReadBeats: noteBeatsOf(line.text),
      heroScores: options.heroScores,
    })
    : probe;
  if (!cut.scenes.some((s) => s.type === "note")) line = null;
  // The page's photo is the carried one; the line's own photo, when it has
  // one the film shows, is only checked, never forced.
  void (line && fsNotePhoto);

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
  const scenes = cut.scenes.map((s) => ({
    ...s,
    seconds: beatsToSeconds(s.beats),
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
  };
  return {
    content,
    cut,
    checks: cut.checks,
    features: cut.features,
    shown: { scenes: cut.scenes.length, photos: cut.shown.size },
    seconds: cut.seconds,
    limit_seconds: cut.limit_seconds,
    report: line ? [{ slot: "note", text: line.text, source: "code" }] : [],
  };
}
