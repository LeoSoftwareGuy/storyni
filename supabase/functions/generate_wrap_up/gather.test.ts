import {
  assertEquals,
  assertRejects,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { dayAfter, gatherTripData } from "./gather.ts";
import { fakeSupabaseClient } from "./test_fakes.ts";

Deno.test("gatherTripData maps trip, notes, photos, bonus tasks, stars and truncates long notes", async () => {
  const client = fakeSupabaseClient({
    trips: [
      {
        name: "Lisbon",
        destination: "Portugal",
        country_code: "PT",
        start_date: "2026-06-01",
        end_date: "2026-06-05",
        vibes: ["Foodie"],
        cover_image_path: "asset:sunset",
        user_id: "user-1",
      },
    ],
    journal_notes: [
      { day_date: "2026-06-01", content: "x".repeat(4100) },
      {
        id: "n2",
        day_date: "2026-06-01",
        content: "Ribs at the bar.",
        taken_at: "2026-06-01T19:16:00Z",
        photo_id: "photo-1",
      },
    ],
    photos: [
      {
        id: "photo-1",
        day_date: "2026-06-01",
        created_at: "2026-06-01T09:00:00Z",
        storage_path: "u/t/photo-1.jpg",
        caption: "Golden hour",
      },
    ],
    bonus_task_assignments: [
      {
        completed_at: "2026-06-01T10:00:00Z",
        photo_id: "photo-1",
        bonus_task_templates: { title: "Snap anything at all", points: 1 },
      },
    ],
    points_ledger: [{ points: 1 }, { points: 2 }],
    user_achievements: [
      {
        earned_at: "2026-06-03",
        achievement_templates: {
          code: "first_adventure",
          title: "First Adventure",
          description: "...",
        },
      },
    ],
  });

  const result = await gatherTripData(client, "trip-1");

  assertEquals(result.trip.name, "Lisbon");
  assertEquals(result.trip.vibes, ["Foodie"]);
  assertEquals(result.trip.cover_image_path, "asset:sunset");
  assertEquals(result.notes[0].content.length, 4000);
  // Many notes a day, each with its own time and photo (#397).
  assertEquals(result.notes[1].taken_at, "2026-06-01T19:16:00Z");
  assertEquals(result.notes[1].photo_id, "photo-1");
  assertEquals(result.notes[0].photo_id, null);
  assertEquals(result.photos[0].storage_path, "u/t/photo-1.jpg");
  assertEquals(result.completedBonusTasks, [
    {
      completed_at: "2026-06-01T10:00:00Z",
      photo_id: "photo-1",
      title: "Snap anything at all",
      points: 1,
    },
  ]);
  assertEquals(result.starsEarned, 3);
  assertEquals(result.latestAchievement, {
    code: "first_adventure",
    title: "First Adventure",
    description: "...",
  });
});

Deno.test("gatherTripData returns null cover_image_path, empty vibes and zero stars when unset", async () => {
  const client = fakeSupabaseClient({
    trips: [
      {
        name: "Lisbon",
        destination: null,
        country_code: null,
        start_date: null,
        end_date: null,
        vibes: null,
        cover_image_path: null,
        user_id: "user-1",
      },
    ],
    journal_notes: [],
    photos: [],
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });

  const result = await gatherTripData(client, "trip-1");

  assertEquals(result.latestAchievement, null);
  assertEquals(result.trip.vibes, []);
  assertEquals(result.trip.cover_image_path, null);
  assertEquals(result.starsEarned, 0);
  assertEquals(result.completedBonusTasks, []);
});

Deno.test("gatherTripData throws when the trip doesn't exist", async () => {
  const client = fakeSupabaseClient({ trips: [] });

  let threw = false;
  try {
    await gatherTripData(client, "missing-trip");
  } catch {
    threw = true;
  }
  assertEquals(threw, true);
});

// #109: a permission error on any of the parallel queries must throw rather
// than silently default to an empty array — an empty array there previously
// meant a wrap-up could be generated from missing data instead of failing
// loudly.
Deno.test("gatherTripData throws with a descriptive message when a query errors", async () => {
  const client = fakeSupabaseClient(
    {
      trips: [
        {
          name: "Lisbon",
          destination: null,
          country_code: null,
          start_date: null,
          end_date: null,
          vibes: [],
          cover_image_path: null,
          user_id: "user-1",
        },
      ],
    },
    { photos: { message: "permission denied for table photos" } },
  );

  await assertRejects(
    () => gatherTripData(client, "trip-1"),
    Error,
    "failed to load photos: permission denied for table photos",
  );
});

Deno.test("gatherTripData loads the checklist and quests for Golden Vows (#346)", async () => {
  const tables = {
    trips: [{ name: "A & M", start_date: "2026-06-14", user_id: "user-1" }],
    checklist_items: [
      { title: "Rings", suggestion_code: null, is_checked: true },
      { title: "Passport", suggestion_code: "passport", is_checked: false },
    ],
    quests: [
      {
        title: "Ceremony",
        day_date: "2026-06-14",
        time: "14:00:00",
        completed_at: null,
      },
    ],
  };
  const result = await gatherTripData(fakeSupabaseClient(tables), "trip-1");
  assertEquals(result.checklist, [
    { title: "Rings", suggestion_code: null, is_checked: true },
    { title: "Passport", suggestion_code: "passport", is_checked: false },
  ]);
  // Neon Night's plan rows read the time (#363).
  assertEquals(result.quests, [
    {
      title: "Ceremony",
      day_date: "2026-06-14",
      time: "14:00:00",
      completed_at: null,
    },
  ]);

  // A failed read only costs the packing card.
  const failed = await gatherTripData(
    fakeSupabaseClient(tables, {
      checklist_items: { message: "permission denied" },
      quests: { message: "permission denied" },
    }),
    "trip-1",
  );
  assertEquals(failed.checklist, []);
  assertEquals(failed.quests, []);
});

// The film's badge is one earned during the memory (#395): from its start
// date to the end of its end date, never one from a later memory.
function badgeClient(earnedAt: string) {
  return fakeSupabaseClient({
    trips: [
      {
        name: "Lisbon",
        destination: null,
        country_code: null,
        start_date: "2026-06-01",
        end_date: "2026-06-05",
        vibes: [],
        cover_image_path: null,
        user_id: "user-1",
      },
    ],
    journal_notes: [],
    photos: [],
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [
      {
        earned_at: earnedAt,
        achievement_templates: {
          code: "shutterbug",
          title: "Shutterbug",
          description: "...",
        },
      },
    ],
  });
}

Deno.test("gatherTripData shows a badge earned during the memory, up to the end of its last day", async () => {
  const result = await gatherTripData(
    badgeClient("2026-06-05T23:30:00Z"),
    "trip-1",
  );
  assertEquals(result.latestAchievement?.code, "shutterbug");
});

Deno.test("gatherTripData leaves out a badge earned after the memory", async () => {
  const result = await gatherTripData(
    badgeClient("2026-06-06T00:00:00Z"),
    "trip-1",
  );
  assertEquals(result.latestAchievement, null);
});

Deno.test("gatherTripData leaves out a badge earned before the memory", async () => {
  const result = await gatherTripData(
    badgeClient("2026-05-31T23:59:00Z"),
    "trip-1",
  );
  assertEquals(result.latestAchievement, null);
});

Deno.test("dayAfter is the next calendar day, across a month end", () => {
  assertEquals(dayAfter("2026-06-30"), "2026-07-01");
  assertEquals(dayAfter(null), null);
});
