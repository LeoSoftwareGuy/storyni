// Neon Night's scene variety (#473): never three scenes of one kind in a
// row. Only cards can run that long — a chapter's moments are at most two
// and a card always follows them — so the rule is about chapters that are
// a card alone, back to back, and the chapter cards around them.
//
// First the Note scene moves (no length change): it may play after any
// chapter from its own on, in time order, instead of only before the
// Finale. When that isn't enough, a 3–4 photo card-alone chapter plays as
// a card and a moment (neon_slots.ts varyChapter; ~4 s longer, the 75 s
// limit trims as usual).

import { NN_VARY_PHOTOS } from "./neon_slots.ts";

// What the rule needs to know about a chapter.
export interface NnVarietyChapter {
  card: readonly string[];
  moments: readonly { type: string }[];
}

// The most scenes of one kind in a row.
export const MAX_NN_SAME_IN_A_ROW = 2;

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
    kinds.push("card", ...c.moments.map((m) => m.type));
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

// Where the Note scene plays: after the chapter, from its own
// ([noteChapter]) on, that leaves the fewest repeats — the latest on a
// tie, so it stays before the Finale whenever that's as good. Null = the
// usual place (before the Finale), also when its chapter is unknown.
export function nnNoteAfter(
  chapters: readonly NnVarietyChapter[],
  hasPlan: boolean,
  noteChapter: number | null,
): number | null {
  const last = chapters.length - 1;
  if (noteChapter === null || noteChapter < 0 || noteChapter >= last) {
    return null;
  }
  let best = last;
  let fewest = nnRepeats(nnSceneKinds(chapters, hasPlan, true, last));
  for (let k = last - 1; k >= noteChapter; k--) {
    const repeats = nnRepeats(nnSceneKinds(chapters, hasPlan, true, k));
    if (repeats < fewest) {
      fewest = repeats;
      best = k;
    }
  }
  return best === last ? null : best;
}

// The chapter to play as a card and a moment so the film has fewer
// repeats, or null when none helps: a card-alone chapter of 3–4 photos
// not in [varied]; of those, the one leaving the fewest repeats (with the
// Note placed again), the earliest on a tie.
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
      j === i ? { card: x.card, moments: [{ type: "split" }] } : x
    );
    const repeats = repeatsOf(tried);
    if (repeats < fewest) {
      fewest = repeats;
      best = i;
    }
  });
  return best;
}
