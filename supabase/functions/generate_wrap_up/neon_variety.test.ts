import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { adeFilmMemory, adePicks } from "./ade_amsterdam.ts";
import { directorTripData } from "./director_fixtures.ts";
import { neonNightFilm } from "./neon_film.ts";
import type { NeonNightContent } from "./neon_night.ts";
import {
  nnChapterToVary,
  nnJoinsToTry,
  nnNoteAfter,
  nnRepeats,
  nnSceneKinds,
  type NnVarietyChapter,
} from "./neon_variety.ts";

const cardAlone = (photos = 4): NnVarietyChapter => ({
  card: Array.from({ length: photos }, (_, i) => `p${i}`),
  moments: [],
});
const withSplit: NnVarietyChapter = {
  card: ["a", "b", "c"],
  moments: [{ type: "split" }],
};

function kindsOf(c: NeonNightContent): string[] {
  return nnSceneKinds(
    c.chapters.map((ch) => ({ card: ch.card_photo_ids, moments: ch.moments })),
    c.plan.length > 0,
    c.note !== null,
    c.note?.after_chapter ?? null,
  );
}

Deno.test("scene kinds: the Note plays after its chapter, else before the heart", () => {
  const chapters = [withSplit, cardAlone(), cardAlone()];
  assertEquals(nnSceneKinds(chapters, false, true, null), [
    "ignition",
    "card",
    "split",
    "card",
    "card",
    "note",
    "heart",
    "ending",
  ]);
  assertEquals(nnSceneKinds(chapters, true, true, 1).slice(0, 7), [
    "ignition",
    "plan",
    "card",
    "split",
    "card",
    "note",
    "card",
  ]);
});

Deno.test("repeats count every scene of the kind before it (#561: never twice in a row)", () => {
  assertEquals(nnRepeats(["card", "split", "card"]), 0);
  assertEquals(nnRepeats(["card", "card", "note", "card"]), 1);
  assertEquals(nnRepeats(["card", "card", "card"]), 2);
  assertEquals(nnRepeats(["card", "card", "card", "card", "split"]), 3);
});

Deno.test("the Note plays in its own chapter, after its moments (#561)", () => {
  const chapters = [
    cardAlone(),
    cardAlone(),
    cardAlone(),
    withSplit,
    withSplit,
  ];
  // Chronology wins (#561, reverses #473's move to a later chapter).
  assertEquals(nnNoteAfter(chapters, false, 0), 0);
  assertEquals(nnNoteAfter(chapters, false, 2), 2);
  assertEquals(
    nnNoteAfter([withSplit, cardAlone(), withSplit], false, 1),
    1,
  );
  // Unknown chapter, or the last: before the heart.
  assertEquals(nnNoteAfter(chapters, false, null), null);
  assertEquals(nnNoteAfter(chapters, false, 4), null);
});

Deno.test("a card-alone chapter before a card is varied; a 2-photo one becomes a split alone (#564)", () => {
  const run = [cardAlone(), cardAlone(), cardAlone(), cardAlone()];
  // No Note: the first card alone becomes a card and a moment.
  assertEquals(nnChapterToVary(run, false, false, null, new Set()), 0);
  // card · split · card · card · split: the lone card before a card.
  assertEquals(
    nnChapterToVary(
      [withSplit, cardAlone(), withSplit],
      false,
      false,
      null,
      new Set(),
    ),
    1,
  );
  // Nothing to vary when no card follows a card.
  assertEquals(
    nnChapterToVary([withSplit, withSplit], false, false, null, new Set()),
    null,
  );
  // The Note between them already breaks the run.
  assertEquals(
    nnChapterToVary(
      [cardAlone(), cardAlone()],
      false,
      true,
      0,
      new Set(),
    ),
    null,
  );
  // A 2-photo chapter before a card plays as a split alone (#564).
  const timeline: NnVarietyChapter = {
    card: ["a", "b", "c"],
    moments: [{ type: "timeline" }],
  };
  assertEquals(
    nnChapterToVary(
      [timeline, cardAlone(2), cardAlone(4)],
      false,
      false,
      null,
      new Set(),
    ),
    1,
  );
  // …unless the chapter before ends on a split: split · split helps
  // nothing, and the contract lists such films (#564).
  assertEquals(
    nnChapterToVary(
      [withSplit, cardAlone(2), cardAlone(4)],
      false,
      false,
      null,
      new Set(),
    ),
    null,
  );
});

Deno.test("ADE: the Note plays in the Kuko chapter; never one kind twice in a row", () => {
  const { memory, heroScores } = adeFilmMemory();
  const film = neonNightFilm(memory, adePicks(), heroScores);
  const kinds = kindsOf(film.content);
  assertEquals(nnRepeats(kinds), 0, kinds.join(" · "));
  assertEquals(film.content.note?.after_chapter, 2);
  // The AMF day, a card alone before Brussels' card, plays a moment too.
  assertEquals(
    film.content.chapters.map((c) => c.moments.length),
    [1, 1, 0, 1, 1],
  );
});

Deno.test("five card-alone days: the film varies its chapters, in time order", () => {
  const days = ["01", "02", "03", "04", "05"];
  const memory = directorTripData({
    trip: {
      name: "Festival week",
      destination: "Amsterdam",
      country_code: "NL",
      start_date: "2026-09-01",
      end_date: "2026-09-05",
      vibes: ["Nightlife"],
      cover_image_path: null,
    },
    notes: [{
      id: "n1",
      day_date: "2026-09-01",
      content: "The first night was the loudest set I have ever heard.",
      taken_at: "2026-09-01T23:30:00Z",
    }],
    photos: days.flatMap((d) =>
      [20, 21, 22, 23].map((h) => ({
        id: `p${d}-${h}`,
        day_date: `2026-09-${d}`,
        taken_at: `2026-09-${d}T${h}:00:00Z`,
        created_at: "2026-09-06T00:00:00Z",
        storage_path: `u/t/p${d}-${h}.jpg`,
        caption: null,
        use_in_wrap_up: null,
        place_text: null,
        people_tags: [],
      }))
    ),
  });
  const film = neonNightFilm(memory, null, {});
  const content = film.content;
  assertEquals(content.chapters.length, 5);
  const kinds = kindsOf(content);
  assertEquals(nnRepeats(kinds), 0, kinds.join(" · "));
  assert(
    content.chapters.some((c) => c.moments.length > 0),
    "a card-alone chapter became a card and a moment",
  );
  // Every photo still plays in its own chapter, in time order.
  for (const c of content.chapters) {
    const ids = [...c.card_photo_ids, ...c.moments.flatMap((m) => m.photo_ids)];
    assertEquals(ids, c.photos.map((p) => p.id));
  }
});

Deno.test("a 2-photo card-alone day joins the smaller neighbour first (#564)", () => {
  const ch = (start: number, photos: number, moments = 1) => ({
    start,
    photos: Array.from({ length: photos }),
    card: Array.from(
      { length: Math.min(photos, 4) },
      (_, i) => `p${start + i}`,
    ),
    moments: Array.from({ length: moments }, () => ({ type: "split" })),
  });
  // Before: 5 photos, after: 9 → join the day before (drop its own start).
  assertEquals(nnJoinsToTry([ch(0, 5), ch(5, 2, 0), ch(7, 9)]), [5, 7]);
  // Before: 9, after: 4 → join the day after (drop the next start).
  assertEquals(nnJoinsToTry([ch(0, 9), ch(9, 2, 0), ch(11, 4)]), [11, 9]);
  // The first chapter can only join the next; bigger days never join.
  assertEquals(nnJoinsToTry([ch(0, 2, 0), ch(2, 6)]), [2]);
  assertEquals(nnJoinsToTry([ch(0, 4, 0), ch(4, 6)]), []);
});
