import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { chapterDaysOf, filmPreviewOf, memoryLastDay } from "./film_preview.ts";

Deno.test("Sky Story: pages' day ranges", () => {
  const content = {
    sky: {
      pages: [
        { first_day: 1, last_day: null },
        { first_day: 2, last_day: 3 },
        { first_day: 4 },
      ],
    },
  };
  assertEquals(chapterDaysOf(content, "sky_story", "2026-03-01"), [
    [1],
    [2, 3],
    [4],
  ]);
});

Deno.test("Field Notes, First Snow and Sunkissed read their chapters", () => {
  assertEquals(
    chapterDaysOf(
      {
        field_notes: {
          groups: [{ first_day: 1, last_day: 2 }, {
            first_day: 3,
            last_day: 3,
          }],
        },
      },
      "field_notes",
      null,
    ),
    [[1, 2], [3]],
  );
  assertEquals(
    chapterDaysOf(
      { first_snow: { chapters: [{ first_day: 2, last_day: 2 }] } },
      "first_snow",
      null,
    ),
    [[2]],
  );
  assertEquals(
    chapterDaysOf(
      { sunkissed: { chapters: [{ days: [1, 2] }, { days: [3] }] } },
      "sunkissed",
      null,
    ),
    [[1, 2], [3]],
  );
});

Deno.test("Neon Night and Golden Vows turn dates into day numbers", () => {
  assertEquals(
    chapterDaysOf(
      {
        neon_night: {
          chapters: [{ days: ["2026-03-01"] }, {
            days: ["2026-03-02", "2026-03-03"],
          }],
        },
      },
      "neon_night",
      "2026-03-01",
    ),
    [[1], [2, 3]],
  );
  assertEquals(
    chapterDaysOf({}, "golden_vows", "2026-03-01", [["2026-03-01"], [
      "2026-03-04",
    ]]),
    [[1], [4]],
  );
});

Deno.test("the preview: chapter 2's first day to the memory's last", () => {
  assertEquals(filmPreviewOf([[1], [2, 3], [4, 5]], 6), {
    chapters: 3,
    from_day: 2,
    last_day: 6,
  });
});

Deno.test("a one-chapter film has no days part", () => {
  assertEquals(filmPreviewOf([[1]], 1), {
    chapters: 1,
    from_day: null,
    last_day: 1,
  });
  assertEquals(filmPreviewOf([], 3), {
    chapters: 0,
    from_day: null,
    last_day: 3,
  });
});

Deno.test("a day split into parts: chapter 2 may start on day 1", () => {
  assertEquals(filmPreviewOf([[1], [1], [2]], 2).from_day, 1);
});

Deno.test("the memory's last day", () => {
  assertEquals(memoryLastDay("2026-03-01", "2026-03-06"), 6);
  assertEquals(memoryLastDay("2026-03-01", "2026-03-01"), 1);
  assertEquals(memoryLastDay(null, null), 1);
});
