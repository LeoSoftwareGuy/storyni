import { assert, assertEquals } from "jsr:@std/assert@1";
import type { TripData } from "./gather.ts";
import { sunkissedFilm } from "./sk_film.ts";
import { formatSkDates } from "./sk_film.ts";
import { finaleCount, SK_MAX_SECONDS } from "./sk_skeleton.ts";

// A memory of [n] photos over [days] days with water and evening photos.
export function memory(
  n: number,
  opts: {
    water?: number;
    evening?: number;
    places?: number;
    note?: string;
    quests?: number;
  } = {},
): TripData {
  const water = opts.water ?? 4;
  const evening = opts.evening ?? 4;
  const photos = Array.from({ length: n }, (_, i) => {
    const day = 1 + Math.floor(i / Math.ceil(n / 3));
    const evenings = i >= n - evening;
    const hour = evenings ? 20 : 9 + (i % 8);
    const d = `2026-07-${String(10 + day).padStart(2, "0")}`;
    return {
      id: `p${String(i).padStart(2, "0")}`,
      day_date: d,
      storage_path: `p${i}.jpg`,
      caption: null,
      lat: 41 + (opts.places ? (i % opts.places) * 0.5 : 0),
      lng: 12,
      place_text: opts.places ? `Town ${i % opts.places}` : null,
      taken_at: `${d}T${String(hour).padStart(2, "0")}:${
        String(i % 60).padStart(2, "0")
      }:00Z`,
      created_at: `${d}T${String(hour).padStart(2, "0")}:00:00Z`,
      use_in_wrap_up: null,
      summary: i < water ? "people swimming in the sea" : "a street",
    };
  });
  return {
    trip: {
      name: "Sunny trip",
      destination: "Tuscany, Italy",
      country_code: "IT",
      start_date: "2026-07-11",
      end_date: "2026-07-13",
      vibes: [],
      cover_image_path: null,
      time_zone: "UTC",
    },
    notes: opts.note
      ? [{
        id: "n1",
        day_date: "2026-07-11",
        content: opts.note,
        photo_id: null,
        taken_at: "2026-07-11T12:00:00Z",
      }]
      : [],
    photos,
    quests: Array.from({ length: opts.quests ?? 0 }, (_, i) => ({
      id: `q${i}`,
      day_date: "2026-07-11",
      time: null,
      title: `Quest ${i}`,
      completed_at: null,
    })),
  } as unknown as TripData;
}

Deno.test("dates: month names come from the locale (en, ru)", () => {
  assertEquals(
    formatSkDates("2026-07-12", "2026-07-24", "en"),
    "12 – 24 JUL 2026",
  );
  assertEquals(
    formatSkDates("2026-07-12", "2026-07-24", "ru"),
    "12 – 24 ИЮЛ 2026",
  );
  assertEquals(
    formatSkDates("2026-06-28", "2026-07-03", "en"),
    "28 JUN – 3 JUL 2026",
  );
  assertEquals(formatSkDates("2026-07-12", "2026-07-12", "en"), "12 JUL 2026");
});

Deno.test("finale counts follow the reference plans", () => {
  assertEquals([5, 12, 18, 30].map(finaleCount), [6, 7, 9, 12]);
});

for (const n of [15, 18, 22, 25, 30, 40, 60]) {
  Deno.test(`a ${n}-photo memory: rules hold`, () => {
    const film = sunkissedFilm(
      memory(n, {
        note: "We swam all afternoon and it was perfect.",
        quests: 3,
      }),
    );
    assert(film.content);
    const types = film.content.scenes.map((s) => s.type);
    assertEquals(types[0], "opening");
    assertEquals(types.at(-1), "ending");
    assertEquals(types.at(-2), "finale");
    for (const c of film.checks) {
      if (c.rule.startsWith("photo bands")) continue;
      if (n === 60 && c.rule.startsWith("at least half")) continue;
      assert(c.ok, `${c.rule} ${c.note ?? ""}`);
    }
    assert(film.seconds <= SK_MAX_SECONDS + 1e-9);
  });
}

Deno.test("water scene needs two water photos", () => {
  const none = sunkissedFilm(memory(20, { water: 1 }));
  assert(!none.content!.scenes.some((s) => s.type === "water"));
  const some = sunkissedFilm(memory(30, { water: 4 }));
  assert(some.content!.scenes.some((s) => s.type === "water"));
});

const seq = (n: number, o = {}) =>
  sunkissedFilm(
    memory(n, {
      note: "We swam all afternoon and it was perfect.",
      quests: 3,
      ...o,
    }),
  )
    .content!.scenes.map((s) => s.type).join(" ");

Deno.test("reference plans: 12 and 18 photos play the design's order", () => {
  assertEquals(
    seq(12),
    "opening quest day hero water rack pair note finale ending",
  );
  assertEquals(
    seq(18),
    "opening quest day montage note pair rack hero night finale ending",
  );
});

Deno.test("a 30-photo memory with several places plays the route page", () => {
  assert(seq(30, { places: 3 }).includes("route"));
});

Deno.test("no quests, no quest scene; no note, no note scene", () => {
  const s = sunkissedFilm(memory(20, { quests: 0 })).content!.scenes.map((x) =>
    x.type
  );
  assert(!s.includes("quest") && !s.includes("note"));
});

Deno.test("each photo is carried across at most one cut; carried photo opens the next scene", () => {
  const film = sunkissedFilm(
    memory(30, {
      note: "We swam all afternoon and it was perfect.",
      quests: 2,
    }),
  );
  const sc = film.content!.scenes;
  const carried = sc.filter((s) => s.carry_in);
  assertEquals(new Set(carried.map((s) => s.carry_in)).size, carried.length);
  for (const s of carried) assertEquals(s.photo_ids[0], s.carry_in);
  assertEquals(sc.at(-1)!.balloon_carry, true);
});

Deno.test("60 photos: near-duplicates and weak shots go first, every day keeps a photo (#555)", () => {
  const m = memory(60, { note: "We swam all afternoon and it was perfect." });
  // All strong (5) except a run of weak ones in the middle, and day 3's
  // photos all weak but one.
  const scores: Record<string, number> = {};
  const weak = new Set<string>();
  for (const p of m.photos) scores[p.id] = 5;
  for (let i = 8; i < 22; i++) {
    scores[`p${String(i).padStart(2, "0")}`] = 1;
    weak.add(`p${String(i).padStart(2, "0")}`);
  }
  const film = sunkissedFilm(m, { heroScores: scores });
  const shown = new Set(film.content!.scenes.flatMap((s) => s.photo_ids));
  const unshown = m.photos.map((p) => p.id).filter((id) => !shown.has(id));
  assert(unshown.length > 0, "something must be left out at 60 photos");
  for (const id of unshown) assert(weak.has(id), `${id} left out but not weak`);
  for (const day of new Set(m.photos.map((p) => p.day_date))) {
    assert(
      m.photos.some((p) => p.day_date === day && shown.has(p.id)),
      `${day} has no photo`,
    );
  }
});

Deno.test("60 photos: a near-duplicate goes before an equal-quality single", () => {
  const m = memory(60, { note: "We swam all afternoon and it was perfect." });
  // Make p30 and p31 a burst (same minute): the later one is the duplicate.
  m.photos[30].taken_at = "2026-07-12T10:30:00Z";
  m.photos[31].taken_at = "2026-07-12T10:31:00Z";
  m.photos[30].day_date = m.photos[31].day_date = "2026-07-12";
  const film = sunkissedFilm(m, {});
  const shown = new Set(film.content!.scenes.flatMap((s) => s.photo_ids));
  assert(!shown.has("p31") || shown.has("p30"));
});
