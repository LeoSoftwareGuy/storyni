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

Deno.test("repeats count every third scene of a kind in a row", () => {
  assertEquals(nnRepeats(["card", "card", "note", "card"]), 0);
  assertEquals(nnRepeats(["card", "card", "card"]), 1);
  assertEquals(nnRepeats(["card", "card", "card", "card", "split"]), 2);
});

Deno.test("the Note breaks a run of cards, never before its own chapter", () => {
  // card · card · card · card·split · card·split: only a Note after chapter
  // 0 or 1 breaks the run; the later of the two wins.
  const chapters = [
    cardAlone(),
    cardAlone(),
    cardAlone(),
    withSplit,
    withSplit,
  ];
  assertEquals(nnNoteAfter(chapters, false, 0), 1);
  // Its note belongs to chapter 2: it can't break the run, but right
  // after its chapter it still shortens it (4 cards in a row → 3).
  assertEquals(nnNoteAfter(chapters, false, 2), 2);
  // Its note belongs to the last but one chapter: nothing helps there.
  assertEquals(
    nnNoteAfter([withSplit, cardAlone(), withSplit], false, 1),
    null,
  );
  // Unknown chapter: the usual place.
  assertEquals(nnNoteAfter(chapters, false, null), null);
});

Deno.test("the Note stays before the heart when nothing needs varying", () => {
  assertEquals(nnNoteAfter([withSplit, withSplit, withSplit], false, 0), null);
});

Deno.test("a chapter is varied only when the Note can't break the run", () => {
  const run = [cardAlone(), cardAlone(), cardAlone(), cardAlone()];
  // No Note: the second card alone becomes a card and a moment.
  const first = nnChapterToVary(run, false, false, null, new Set());
  assertEquals(first, 1);
  // Nothing to vary when the film has no repeats.
  assertEquals(
    nnChapterToVary(
      [withSplit, cardAlone(), withSplit],
      false,
      false,
      null,
      new Set(),
    ),
    null,
  );
  // 1–2 photo chapters and 5+ never vary: nothing helps.
  assertEquals(
    nnChapterToVary(
      [cardAlone(2), cardAlone(2), cardAlone(2)],
      false,
      false,
      null,
      new Set(),
    ),
    null,
  );
});

Deno.test("ADE: the Note plays between the last cards; no 3 of a kind in a row", () => {
  const { memory, heroScores } = adeFilmMemory();
  const film = neonNightFilm(memory, adePicks(), heroScores);
  const kinds = kindsOf(film.content);
  assertEquals(nnRepeats(kinds), 0, kinds.join(" · "));
  assertEquals(film.content.note?.after_chapter, 3);
  // Moving the Note changes no chapter: every chapter keeps its scenes.
  assertEquals(
    film.content.chapters.map((c) => c.moments.length),
    [1, 1, 0, 0, 1],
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
