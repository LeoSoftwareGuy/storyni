// Variety first (#503), for every film: where a group of photos fits
// several scene types, play the one the film has used least so far, so a
// film shows each fitting type once before it repeats one. Ties go to the
// template's own preference (the order of [fits]). The scene types' own
// content limits decide what fits; the hard rules (never the same type
// twice in a row where another fits, the rhythm checks, coverage, length)
// stay with each template.

export interface VariedPick<T extends string> {
  type: T;
  // Every type that fitted, in the template's preference order.
  fits: T[];
  // Why this one (Plan inspector).
  why: string;
}

// The least used of [fits] (preference order) by the types in [shown] —
// what the film plays so far. [prev] (the scene before) is skipped while
// another type fits.
export function pickVaried<T extends string>(
  fits: readonly T[],
  shown: readonly string[],
  prev: string | null = null,
): VariedPick<T> {
  if (fits.length === 0) throw new Error("pickVaried: nothing fits");
  const count = (t: T) => shown.filter((s) => s === t).length;
  const pool = fits.length > 1 && fits.some((t) => t !== prev)
    ? fits.filter((t) => t !== prev)
    : [...fits];
  const type =
    [...pool].sort((a, b) =>
      count(a) - count(b) || fits.indexOf(a) - fits.indexOf(b)
    )[0];
  return { type, fits: [...fits], why: varietyWhy(type, fits, count, prev) };
}

function varietyWhy<T extends string>(
  type: T,
  fits: readonly T[],
  count: (t: T) => number,
  prev: string | null,
): string {
  if (fits.length === 1) return `only ${type} fits`;
  const tally = fits.map((t) => `${t} ${count(t)}`).join(", ");
  const least = Math.min(...fits.map(count));
  const ties = fits.filter((t) => count(t) === count(type));
  const reason = prev !== null && fits.includes(prev as T) && prev !== type &&
      count(prev as T) <= count(type)
    ? `not ${prev} twice in a row`
    : count(type) > least
    ? "the least used would repeat the scene before"
    : ties.length > 1
    ? "least used; the template's preference on a tie"
    : count(type) === 0
    ? "not used yet"
    : "least used";
  return `fits ${fits.join("/")} (used: ${tally}) → ${type}: ${reason}`;
}
