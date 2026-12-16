// Neon Night's scenes dealt by code (#444, #454): full cards and moments,
// day chapters never merged for length, lines on their own photos.
import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { dealChapter, momentFor } from "./neon_night.ts";
import { buildNeonNightContent } from "./neon_film.ts";
import { buildNeonSkeleton, fullShape } from "./neon_slots.ts";
import { directorTripData } from "./director_fixtures.ts";
import type { TripData } from "./gather.ts";

type Photo = TripData["photos"][number];

function photo(id: string, at: string, extra: Partial<Photo> = {}): Photo {
  return {
    id,
    day_date: at.slice(0, 10),
    taken_at: at,
    created_at: at,
    storage_path: `u/t/${id}.jpg`,
    caption: null,
    use_in_wrap_up: null,
    place_text: null,
    ...extra,
  } as Photo;
}

// [n] photos from [start], [stepMin] minutes apart.
function run(prefix: string, start: string, n: number, stepMin: number) {
  const t0 = Date.parse(start);
  return Array.from({ length: n }, (_, k) =>
    photo(
      `${prefix}${k}`,
      new Date(t0 + k * stepMin * 60_000).toISOString().replace(".000", ""),
    ));
}

function chapterOf(photos: Photo[]) {
  return {
    photos,
    card: [] as string[],
    moments: [] as {
      type: "split" | "burst" | "timeline" | "peak";
      photo_ids: string[];
    }[],
  };
}

Deno.test("momentFor: the type follows the photos' time spread", () => {
  const types = (ps: Photo[]) => momentFor(ps).type;
  assertEquals(types(run("a", "2026-10-24T22:00:00Z", 3, 0.5)), "burst");
  assertEquals(types(run("a", "2026-10-24T22:00:00Z", 4, 3)), "split");
  // Hours apart but only 3: side by side, never a half-empty timeline.
  assertEquals(types(run("a", "2026-10-24T10:00:00Z", 3, 120)), "split");
  assertEquals(types(run("a", "2026-10-24T22:00:00Z", 5, 1)), "timeline");
  // A timeline holds 6 (#448: a scene stays under ~12 s): the rest go to
  // the heart.
  assertEquals(
    momentFor(run("a", "2026-10-24T22:00:00Z", 11, 5)).photo_ids.length,
    6,
  );
});

Deno.test("dealChapter: a card of up to 4, then moments alternating a timeline and a split, every photo shown (#561)", () => {
  for (
    const [n, card, moments] of [
      [3, 3, []],
      [4, 4, []],
      // 5–6 photos: a card and a moment, never five cards in a row.
      [5, 3, ["split2"]],
      [6, 3, ["split3"]],
      [7, 4, ["split3"]],
      [9, 4, ["timeline5"]],
      [10, 4, ["timeline6"]],
      // A card of 5–6 drew photos in 1-column tiles, 10 % of the frame.
      [12, 4, ["timeline5", "split3"]],
      [14, 4, ["timeline6", "split4"]],
      [22, 4, ["timeline6", "split4", "timeline5", "split3"]],
    ] as [number, number, string[]][]
  ) {
    const c = chapterOf(run("p", "2026-10-24T20:00:00Z", n, 10));
    dealChapter(c, null);
    assertEquals(c.card.length, card, `${n} photos: card`);
    assertEquals(
      c.moments.map((m) => `${m.type}${m.photo_ids.length}`),
      moments,
      `${n} photos: moments`,
    );
    const order = [...c.card, ...c.moments.flatMap((m) => m.photo_ids)];
    const ids = c.photos.map((p) => p.id);
    assertEquals(
      order,
      ids.filter((id) => order.includes(id)),
      `${n} photos: time order`,
    );
    assertEquals(new Set(order).size, order.length, "no photo twice");
  }
});

Deno.test("dealChapter: a big chapter's moments alternate, in time order (#561)", () => {
  const c = chapterOf([
    ...run("eve", "2026-10-24T18:00:00Z", 4, 5),
    ...run("din", "2026-10-24T19:00:00Z", 3, 5),
    ...run("rave", "2026-10-25T01:00:00Z", 4, 2),
  ]);
  dealChapter(c, null);
  assertEquals(c.card, ["eve0", "eve1", "eve2"]);
  // Never two splits in a row (#561): a timeline, then a split — the
  // sizes come from the alternation, not from the longest gap.
  assertEquals(c.moments.map((m) => m.type), ["timeline", "split"]);
  assertEquals(c.moments[1].photo_ids, ["rave1", "rave2", "rave3"]);
});

// ADE-Amsterdam's shape: three days, the last a short one (Brussels).
function threeDays(): TripData {
  const data = directorTripData();
  data.photos = [
    ...run("d1a", "2026-10-22T09:40:00Z", 3, 3),
    ...run("d1b", "2026-10-22T18:42:00Z", 4, 10),
    ...run("d1c", "2026-10-23T00:30:00Z", 5, 4),
    ...run("d2a", "2026-10-23T15:00:00Z", 4, 15),
    ...run("d2b", "2026-10-24T01:00:00Z", 6, 20),
    ...run("d3", "2026-10-24T14:00:00Z", 4, 30),
  ];
  // Times are UTC here; read them as the phone's.
  data.photos.forEach((p) => p.day_date = p.taken_at!.slice(0, 10));
  data.notes = [];
  data.trip = {
    ...data.trip,
    start_date: "2026-10-22",
    end_date: "2026-10-24",
  };
  return data;
}

Deno.test("three days: a chapter each, never merged for length; ≥ 70 % shown", () => {
  const data = threeDays();
  const content = buildNeonNightContent(data);
  // No chapter spans two logical days; the short last day is its own.
  assert(content.chapters.length >= 3, `${content.chapters.length}`);
  const last = content.chapters[content.chapters.length - 1];
  assertEquals(last.photos.map((p) => p.id), ["d30", "d31", "d32", "d33"]);
  assertEquals(last.card_photo_ids.length, 4);
  const shown = new Set(
    content.chapters.flatMap((c) => [
      ...c.card_photo_ids,
      ...c.moments.flatMap((m) => m.photo_ids),
    ]),
  );
  assert(
    shown.size >= 0.7 * data.photos.length,
    `${shown.size} / ${data.photos.length} shown`,
  );
  for (const c of content.chapters) {
    // At most 4 on a card (#561); 3 when a chapter of 5–6 also has a
    // moment (#448). A chapter of 3–4 has a moment only so that two cards
    // never play in a row (#561, varyChapter).
    assert(c.card_photo_ids.length <= 4, c.title);
    if (c.photos.length >= 7) assertEquals(c.card_photo_ids.length, 4);
    if (c.photos.length >= 5) {
      assert(c.moments.length >= 1, `${c.title}: a card and a moment`);
    } else assert(c.moments.length <= 1, c.title);
    for (const m of c.moments) {
      if (m.type === "timeline") assert(m.photo_ids.length <= 6);
      else assert(m.photo_ids.length >= 2 && m.photo_ids.length <= 4);
    }
  }
});

Deno.test("a note on a photo belongs to that photo's chapter, over its photo", () => {
  const data = threeDays();
  // A note on a card photo of day 2.
  data.notes = [
    {
      id: "nx",
      day_date: "2026-10-23",
      content: "UFC at the bar: 3 rounds, 2 beers, one very loud Dutch guy.",
      photo_id: "d2a1",
      taken_at: "2026-10-23T15:20:00Z",
    } as TripData["notes"][number],
  ];
  const content = buildNeonNightContent(data);
  // The Note scene plays it (then no other scene does), else the card of
  // its photo's chapter types it.
  if (content.note?.text.startsWith("UFC at the bar")) {
    for (const c of content.chapters) {
      assert(!c.excerpts.some((e) => e.text === content.note!.text));
    }
    return;
  }
  const chapter = content.chapters.find((c) =>
    c.photos.some((p) => p.id === "d2a1")
  )!;
  const line = chapter.excerpts.find((e) => e.note_id === "nx")!;
  assert(line, "the note's chapter plays it");
  assertEquals(line.photo_id, "d2a1");
});

Deno.test("a long caption stays on its card, unzoomed; hero scores in content (#446, #448)", () => {
  const data = threeDays();
  const long =
    "UFC at the bar with the whole crew, three rounds and everybody screaming at the screen";
  data.photos.find((p) => p.id === "d2a1")!.caption = long;
  const content = buildNeonNightContent(data, null, { d2a0: 5 });
  const chapter = content.chapters.find((c) =>
    c.photos.some((p) => p.id === "d2a1")
  )!;
  // It never pulls photos off the card (the app doesn't zoom it).
  assert(chapter.card_photo_ids.includes("d2a1"), "on the card");
  // Its 4 photos: a card of 2 and a moment, so that two cards never play
  // in a row (#561).
  assert(chapter.card_photo_ids.length >= 2, "a card of its own");
  assertEquals(chapter.photos.find((p) => p.id === "d2a0")!.hero_score, 5);
  assertEquals(chapter.photos.find((p) => p.id === "d2a1")!.hero_score, null);
});

Deno.test("a full moment keeps its best photos: the heart gets the lowest-rated (#446)", () => {
  // 11 photos for one timeline of 6 (#448): the late laser shot (5)
  // stays; the lowest-rated go to the heart, wherever they are in time.
  const photos = run("p", "2026-10-25T01:00:00Z", 11, 10);
  const scores: Record<string, number> = {};
  photos.forEach((p) => scores[p.id] = 3);
  scores.p10 = 5; // the AMF laser shot, last in time
  scores.p1 = 1;
  scores.p4 = 1;
  scores.p7 = 2;
  const moment = momentFor(photos, scores);
  assertEquals(moment.type, "timeline");
  assertEquals(moment.photo_ids.length, 6);
  assert(moment.photo_ids.includes("p10"), "the laser shot stays");
  for (const low of ["p1", "p4", "p7"]) {
    assert(!moment.photo_ids.includes(low), `${low} goes to the heart`);
  }
  assertEquals(
    moment.photo_ids,
    [...moment.photo_ids].sort((a, b) =>
      Number(a.slice(1)) - Number(b.slice(1))
    ),
    "in time order",
  );
  // A caption ranks above a better shot: the user's own words stay.
  const captioned = photos.map((p) =>
    p.id === "p1" ? { ...p, caption: "Lost Anna at the bar" } : p
  );
  const withCaption = momentFor(captioned, scores).photo_ids;
  assert(withCaption.includes("p1"), "the captioned photo stays");
  assert(withCaption.includes("p10"), "the laser shot stays");
  assert(
    !withCaption.includes("p4") && !withCaption.includes("p7"),
    "the lowest-rated uncaptioned ones go",
  );
  // Without scores: an even spread, as before.
  assertEquals(momentFor(photos).photo_ids.length, 6);
});

// --- Variety first (#503) ---

Deno.test("Neon: chapters whose moments fit a burst or a split take each before repeating (#503)", () => {
  // Three nights: a card of 4, then 3 photos a minute apart — a burst or a
  // split alike.
  const photos = [10, 11, 12].flatMap((d) => [
    ...run(`c${d}-`, `2026-10-${d}T20:00:00Z`, 4, 30),
    ...run(`m${d}-`, `2026-10-${d}T22:30:00Z`, 3, 1),
  ]);
  const tripData = {
    ...directorTripData(),
    photos,
    notes: [],
    quests: [],
  } as TripData;
  const chapters = buildNeonSkeleton(tripData, {}, fullShape(false));
  const types = chapters.flatMap((c) => c.moments.map((m) => m.type));
  assertEquals(types, ["burst", "split", "burst"]);
  assert(chapters[1].momentWhy![0].includes("fits burst/split"));
  // A moment hours apart is a split only: the content limit holds.
  const variety = { types: ["split"], why: [] as string[] };
  assertEquals(
    momentFor(run("x", "2026-10-10T20:00:00Z", 3, 60), {}, variety).type,
    "split",
  );
  assertEquals(variety.why, ["only split fits"]);
});
