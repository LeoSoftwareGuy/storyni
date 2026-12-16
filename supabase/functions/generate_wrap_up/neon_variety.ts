// Neon Night's scene variety: never the same scene type twice in a row
// (the standing rule, #561; #473 allowed two). A chapter's two moments
// differ (dealChapter), so the rule is about chapters that are a card
// alone, followed by the next chapter's card.
//
// The Note scene plays in its own chapter, after its moments (#561:
// chronology wins; #473 moved it later to break up cards). A 3–4 photo
// card-alone chapter followed by a card plays as a card and a moment
// (neon_slots.ts varyChapter; ~4 s longer, the 75 s limit trims as
// usual). A card-alone chapter of 1–2 photos can't: the contract test
// reports those memories.

import { NN_VARY_PHOTOS } from "./neon_slots.ts";

// What the rule needs to know about a chapter.
export interface NnVarietyChapter {
  card: readonly string[];
  moments: readonly { type: string }[];
}

// The most scenes of one kind in a row.
export const MAX_NN_SAME_IN_A_ROW = 1;

// The film's scene kinds in playing order, with the Note scene after
// chapter [noteAfter] (null: before the Finale) when [hasNote].
export function nnSceneKinds(
  chapters: readonly NnVarietyChapter[],
  hasPlan: boolean,
  hasNote: boolean,
  noteAfter: number | null,
): string[] {
  const kinds = ["ignition", ...(hasPlan ? ["plan"] : [])];
  const last = chapters.length - 1;
  chapters.forEach((c, i) => {
    // A chapter with no card (#564) opens on its split.
    kinds.push(
      ...(c.card.length > 0 ? ["card"] : []),
      ...c.moments.map((m) => m.type),
    );
    if (hasNote && (noteAfter ?? last) === i) kinds.push("note");
  });
  if (hasNote && chapters.length === 0) kinds.push("note");
  kinds.push("heart", "ending");
  return kinds;
}

// How many scenes are a third (or later) of one kind in a row.
export function nnRepeats(kinds: readonly string[]): number {
  let repeats = 0;
  let run = 0;
  kinds.forEach((k, i) => {
    run = i > 0 && kinds[i - 1] === k ? run + 1 : 1;
    if (run > MAX_NN_SAME_IN_A_ROW) repeats++;
  });
  return repeats;
}

// Where the Note scene plays: after its own chapter ([noteChapter]), in
// time order (#561). Null = before the Finale: the last chapter's, or a
// note whose chapter is unknown.
export function nnNoteAfter(
  chapters: readonly NnVarietyChapter[],
  _hasPlan: boolean,
  noteChapter: number | null,
): number | null {
  const last = chapters.length - 1;
  if (noteChapter === null || noteChapter < 0 || noteChapter >= last) {
    return null;
  }
  return noteChapter;
}

// The chapter to play as a card and a moment so the film has fewer
// repeats, or null when none helps: a card-alone chapter of 3–4 photos
// not in [varied]; of those, the one leaving the fewest repeats (with the
// Note placed again), the earliest on a tie.
// How many scenes repeat the one before in [chapters]' film.
export function nnFilmRepeats(
  chapters: readonly NnVarietyChapter[],
  hasPlan: boolean,
  hasNote: boolean,
  noteChapter: number | null,
): number {
  return nnRepeats(
    nnSceneKinds(
      chapters,
      hasPlan,
      hasNote,
      hasNote ? nnNoteAfter(chapters, hasPlan, noteChapter) : null,
    ),
  );
}

// The joins to try for a 2-photo card-alone chapter that variety can't
// help (#564: a split there would be split · split): the chapter start to
// drop, the smaller neighbour first (Sky Story's even grouping), then the
// other. Each joins the chapter to a neighbouring day's, so the film
// stays in day order.
export function nnJoinsToTry(
  chapters: readonly (NnVarietyChapter & {
    start?: number;
    photos?: readonly unknown[];
  })[],
): number[] {
  const out: number[] = [];
  chapters.forEach((c, i) => {
    if (c.moments.length > 0 || c.card.length > 2) return;
    const size = (j: number) => chapters[j]?.photos?.length ?? Infinity;
    const before = i > 0 ? c.start : undefined;
    const after = i + 1 < chapters.length ? chapters[i + 1].start : undefined;
    const order = size(i - 1) <= size(i + 1)
      ? [before, after]
      : [after, before];
    for (const s of order) if (s !== undefined && !out.includes(s)) out.push(s);
  });
  return out;
}

export function nnChapterToVary(
  chapters: readonly NnVarietyChapter[],
  hasPlan: boolean,
  hasNote: boolean,
  noteChapter: number | null,
  varied: ReadonlySet<number>,
): number | null {
  const repeatsOf = (cs: readonly NnVarietyChapter[]) =>
    nnRepeats(
      nnSceneKinds(
        cs,
        hasPlan,
        hasNote,
        hasNote ? nnNoteAfter(cs, hasPlan, noteChapter) : null,
      ),
    );
  const now = repeatsOf(chapters);
  if (now === 0) return null;
  let best: number | null = null;
  let fewest = now;
  chapters.forEach((c, i) => {
    if (
      varied.has(i) || c.moments.length > 0 ||
      c.card.length < NN_VARY_PHOTOS[0] || c.card.length > NN_VARY_PHOTOS[1]
    ) return;
    const tried = chapters.map((x, j) =>
      j === i
        ? {
          card: x.card.length <= 2 ? [] : x.card,
          moments: [{ type: "split" }],
        }
        : x
    );
    const repeats = repeatsOf(tried);
    if (repeats < fewest) {
      fewest = repeats;
      best = i;
    }
  });
  return best;
}
