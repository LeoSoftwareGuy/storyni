// Film passes (#600, docs/pricing-model.md, docs/design/film-passes/): what
// a preview's end card says. A locked memory's film plays to the end of
// its first chapter; the card reads "Days 2–6 · 52 more seconds", where
// the days run from the first day of chapter 2 to the memory's last day.
//
// The app finds where chapter 2 starts in its own timeline (its players
// own the timing); this gives it the day numbers, which not every app film
// model carries. Every film's chapters are its Journal days in order
// (#561), so a chapter's first day is the smallest of its days.

import { dayNumberOf } from "./sky_story.ts";

export interface FilmPreview {
  // The film's chapters.
  chapters: number;
  // The first day of chapter 2 (1 = the memory's first day), or null with
  // a single chapter.
  from_day: number | null;
  // The memory's last day: the memory's day count.
  last_day: number;
}

// Each chapter's day numbers, in play order, from the played film's
// content (the same reading as film_contract.ts's adapters). Golden Vows
// keeps its days in its skeleton, passed as [gvChapterDays] ('YYYY-MM-DD').
export function chapterDaysOf(
  // deno-lint-ignore no-explicit-any
  content: Record<string, any>,
  played: string,
  tripStart: string | null,
  gvChapterDays?: readonly (readonly string[])[],
): number[][] {
  const range = (a: number, b: number) =>
    Array.from({ length: Math.max(1, b - a + 1) }, (_, k) => a + k);
  const fromDates = (days: readonly string[]) =>
    tripStart ? days.map((d) => dayNumberOf(tripStart, d)) : [];
  const nums = (xs: unknown) =>
    Array.isArray(xs)
      ? xs.filter((x): x is number => typeof x === "number")
      : [];
  switch (played) {
    case "sky_story":
      return (content.sky?.pages ?? []).map(
        (p: { first_day: number; last_day?: number | null }) =>
          range(p.first_day, p.last_day ?? p.first_day),
      );
    case "field_notes":
      return (content.field_notes?.groups ?? []).map(
        (g: { first_day: number; last_day: number }) =>
          range(g.first_day, g.last_day),
      );
    case "first_snow":
      return (content.first_snow?.chapters ?? []).map(
        (c: { first_day: number; last_day: number }) =>
          range(c.first_day, c.last_day),
      );
    case "sunkissed":
      return (content.sunkissed?.chapters ?? []).map(
        (c: { days: unknown }) => nums(c.days),
      );
    case "neon_night":
      return (content.neon_night?.chapters ?? []).map(
        (c: { days?: string[] }) => fromDates(c.days ?? []),
      );
    case "golden_vows":
      return (gvChapterDays ?? []).map(fromDates);
    default:
      return [];
  }
}

// The preview's card data for a film of [chapterDays] in a memory of
// [lastDay] days.
export function filmPreviewOf(
  chapterDays: readonly (readonly number[])[],
  lastDay: number,
): FilmPreview {
  const second = chapterDays[1] ?? [];
  return {
    chapters: chapterDays.length,
    from_day: chapterDays.length > 1 && second.length > 0
      ? Math.min(...second)
      : null,
    last_day: Math.max(1, lastDay),
  };
}

// The memory's day count (its last day's number), at least 1.
export function memoryLastDay(
  start: string | null,
  end: string | null,
): number {
  if (!start || !end) return 1;
  return Math.max(1, dayNumberOf(start, end));
}
