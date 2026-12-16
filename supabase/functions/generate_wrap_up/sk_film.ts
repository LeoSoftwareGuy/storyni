// Sunkissed's film (#551): code's cut (sk_skeleton.ts) with its words, as
// content.sunkissed — what the player plays. Every word is the user's: the
// memory's name, the dates (written in the film's language), the quests,
// note lines, a photo's caption, else its place. Since #557 (part 2) the
// day pages open chapters (a title and up to 2 lines of their days'
// notes), the hero's and pair's prints may carry a note line, and the
// director picks those words and the note pages' by id from code's
// candidates (sk_slots.ts); without picks code takes its top candidates.

import type { TripData } from "./gather.ts";
import { partStretches, type Stretch } from "./film_slots.ts";
import type { WrapUpLanguage } from "./language.ts";
import {
  linesOf,
  namesOf,
  norm,
  noteAboutDay,
  noteLineId,
  type SlotPicks,
  TIER_BONUS,
} from "./film_slots.ts";
import {
  isCleanClause,
  isDrugReference,
  isSensitive,
  opensOnBackReference,
} from "./excerpts.ts";
import { skyWordGuard } from "./sky_slots.ts";
import {
  buildSkSlots,
  namesUnseenPlace,
  photoStems,
  resolveSkSlots,
  skPageDays,
  type SkSlot,
  type SkSlotKind,
} from "./sk_slots.ts";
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

// The photo scenes that may write a line of a note under their photos
// (#557; the day pages' words are their opener's since part 2).
export const SK_LINE_SCENES: ReadonlySet<SkType> = new Set([
  "hero",
  "pair",
  "water",
  "night",
  "rack",
]);

// Who picked a word (#559): the director by id, or code (its top
// candidate when the director didn't pick, or a word no slot picks).
export type SkWordsBy = "director" | "code";

export interface SkWords {
  note_id: string;
  text: string;
  by?: SkWordsBy;
}

// A title or caption: a note's words, else a caption or place (no note).
export interface SkWord {
  note_id: string | null;
  text: string;
  by?: SkWordsBy;
}

const noteLineIdOf = (w: SkWords) => noteLineId(w.note_id, w.text);

export const SK_VERSION = 1;

export interface SkFilmOptions {
  // The director's picks (#557), re-applied by id; none: code's words.
  picks?: SlotPicks | null;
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
  // Who picked the words (#557): the director by id, else code.
  source: "director" | "code";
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
    // A day page's chapter opener (#557): its days' numbers (the label
    // "Day N" / "Days N–M"), a title (null: the app shows the day) and
    // up to 2 lines of those days' notes.
    days: number[];
    // A day page of a day split into parts (#561): its part, which the
    // label says ("Day 3 · evening"); null for a whole day.
    part: Stretch | null;
    title: SkWord | null;
    lines: SkWords[];
    // A hero's or pair's print captions by photo id (#557), when a
    // slot chose them; else the print shows its caption or place.
    captions: Record<string, SkWord>;
  })[];
  // The chapters in day order (#562): each its Journal day numbers, and
  // whether it is a later part of the chapter before's day; a scene's
  // `chapter` indexes them (null: the whole film's).
  chapters: { days: number[]; part: boolean; stretch: Stretch | null }[];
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
  report: SkSlotReport[];
  // The places the director picks for (#557), with their candidates.
  slots: SkSlot[];
  // How many words of the user's notes the film shows (#557): note pages,
  // titles from notes, opener lines, captions from notes, scene lines.
  note_words: number;
}

// One place's words for the Plan inspector (#557).
export interface SkSlotReport {
  slot: string;
  kind: SkSlotKind | "scene_line";
  scene: number;
  candidates: { id: string; text: string }[];
  // The director's picked ids, or null.
  pick: string[] | null;
  text: string | null;
  note_id: string | null;
  source: "director" | "code" | "none";
  reason: string;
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
    slots: [],
    note_words: 0,
  };
  // The note pages' lines, first: each needs a page of 12 beats at most,
  // the second from another note (#557).
  const probe = cutSunkissed({
    tripData,
    notePages: [],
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
        // A line that makes sense alone (#562).
        !opensOnBackReference(c.text) &&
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
  // A page plays in its note's chapter (#562): the note's day.
  const noteDay = new Map(
    tripData.notes.filter((x) => x.id).map((x) => [
      x.id!,
      noteAboutDay(tripData, x, x.day_date),
    ]),
  );
  const cutWith = (lines: readonly SkWords[]) =>
    cutSunkissed({
      tripData,
      notePages: lines.map((p) => ({
        beats: noteBeatsOf(p.text),
        day: noteDay.get(p.note_id) ?? "",
      })),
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
  // The pages that play, in film order (#562: each in its chapter).
  const playing = cut.note_pages.map((i) => pages[i]).filter((p) => p);
  pages.splice(0, pages.length, ...playing);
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
  // The words the director picks from (#557): openers, captions and the
  // note pages; code's top candidates without picks.
  const slots = buildSkSlots(tripData, cut, language, pages);
  const picks = options.picks ?? null;
  const resolved = resolveSkSlots(slots, picks, [tripData.trip.name]);
  const chosenOf = (slot: string) => resolved.get(slot)?.chosen[0] ?? null;
  const byOf = (slot: string): SkWordsBy =>
    resolved.get(slot)?.source === "director" ? "director" : "code";
  const notePages = pages.map((p, k) => {
    const name = k === 0 ? "note" : `note${k + 1}`;
    const c = chosenOf(name);
    return c?.note_id
      ? { note_id: c.note_id, text: c.text, by: byOf(name) }
      : { ...p, by: "code" as const };
  });
  const used: SkWord[] = [...resolved.values()].flatMap((r) =>
    r.chosen.map((c) => ({ note_id: c.note_id, text: c.text }))
  );
  const lines = skSceneLines(tripData, cut, [...notePages, ...used]);
  let page = 0;
  const words = (slot: string): SkWord | null => {
    const c = chosenOf(slot);
    return c ? { note_id: c.note_id, text: c.text, by: byOf(slot) } : null;
  };
  // Each chapter's part of its day (#561), null for whole days.
  const photoById = new Map(tripData.photos.map((p) => [p.id, p]));
  const stretches = partStretches(
    tripData,
    cut.chapters.map((c) => ({
      days: c.keys,
      photos: c.photo_ids.flatMap((id) => photoById.get(id) ?? []),
    })),
  );
  const scenes = cut.scenes.map((s, i) => {
    const opener = s.type === "day" || s.type === "route";
    const captions: Record<string, SkWord> = {};
    for (const r of resolved.values()) {
      if (r.kind === "caption" && r.scene === i && r.photo_id && r.chosen[0]) {
        captions[r.photo_id] = words(r.slot)!;
      }
    }
    return {
      ...s,
      seconds: beatsToSeconds(s.beats),
      note: s.type === "note" ? notePages[page++] ?? null : null,
      // A scene line is code's (no slot picks it).
      line: lines.has(i) ? { ...lines.get(i)!, by: "code" as const } : null,
      days: opener ? skPageDays(cut, i).numbers : [],
      part: opener && s.chapter !== null ? stretches[s.chapter] ?? null : null,
      title: opener ? words(`s${i}.title`) : null,
      lines: opener
        ? [1, 2].flatMap((k) => {
          const slot = `s${i}.line${k}`;
          const c = chosenOf(slot);
          return c?.note_id
            ? [{ note_id: c.note_id, text: c.text, by: byOf(slot) }]
            : [];
        })
        : [],
      captions,
    };
  });
  const noteWords = scenes.reduce(
    (n, s) =>
      n + (s.note ? 1 : 0) + (s.line ? 1 : 0) + (s.title?.note_id ? 1 : 0) +
      s.lines.length +
      Object.values(s.captions).filter((c) => c.note_id).length,
    0,
  );
  const content: SunkissedContent = {
    sk_version: SK_VERSION,
    source: picks ? "director" : "code",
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
    note: notePages[0] ?? null,
    scenes,
    chapters: cut.chapters.map((c, k) => ({
      days: [...c.days],
      part: c.part,
      stretch: stretches[k] ?? null,
    })),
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
      ...slots.map((sl): SkSlotReport => {
        const r = resolved.get(sl.slot)!;
        return {
          slot: sl.slot,
          kind: sl.kind,
          scene: sl.scene,
          candidates: sl.candidates.map((c) => ({ id: c.id, text: c.text })),
          pick: picks?.[sl.slot]?.ids ?? null,
          text: r.chosen[0]?.text ?? null,
          note_id: r.chosen[0]?.note_id ?? null,
          source: r.source,
          reason: r.reason,
        };
      }),
      ...[...lines].map(([i, l]): SkSlotReport => ({
        slot: `s${i}.line`,
        kind: "scene_line",
        scene: i,
        candidates: [],
        pick: null,
        text: l.text,
        note_id: l.note_id,
        source: "code",
        reason: "code: a line of a note on its photos' days",
      })),
    ],
    slots,
    note_words: noteWords,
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
  used: readonly SkWord[],
): Map<number, SkWords> {
  const out = new Map<number, SkWords>();
  const byId = cut.base.byId;
  const tripById = new Map(tripData.photos.map((p) => [p.id, p]));
  const notes = tripData.notes.filter((n) => n.id && n.content.trim());
  // Never words the film already shows (a note page, an opener, a
  // caption), nor a piece of them.
  const onPage = (_: Note, text: string) =>
    used.some((p) =>
      norm(p.text).includes(norm(text)) || norm(text).includes(norm(p.text))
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
      // It makes sense alone (#562): no "He basically brought us there."
      if (opensOnBackReference(l.text)) continue;
      if ([...l.text].length > SK_LINE_CHARS) continue;
      // Short dictated lines are the user's voice (#557): only a single
      // word is too little.
      if (l.text.trim().split(/\s+/u).length < 2) continue;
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
    // Never a destination none of the scene's chapter shows (#569).
    const seen = photoStems(
      cut.base.photos.filter((p) =>
        s.chapter === null
          ? days.has(p.dayKey)
          : cut.chapters[s.chapter]?.keys.includes(p.dayKey)
      ).map((p) => tripById.get(p.id)),
    );
    const list = cands.filter((c) =>
      !namesUnseenPlace(c.text, seen) &&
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
