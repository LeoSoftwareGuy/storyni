import {
  assert,
  assertEquals,
  assertStringIncludes,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  FIRST_SNOW_ENABLED,
  chosenTemplate,
  filmRouteFor,
  playedOf,
  playedTemplate,
  routeFilm,
  ROUTING_VERSION,
  showsSnow,
  themeTemplate,
} from "./film_template.ts";
import type { TripData } from "./gather.ts";

// A memory of [count] photos on [date], at [lat] (null: no position), the
// first [snowy] of them described as snowy.
function memory(
  vibes: string[],
  options: {
    count?: number;
    date?: string;
    lat?: number | null;
    snowy?: number;
    summary?: string;
    placeLat?: number | null;
    // The last [undescribed] photos have no analysis summary.
    undescribed?: number;
  } = {},
): TripData {
  const count = options.count ?? 20;
  const date = options.date ?? "2026-07-10";
  return {
    trip: {
      name: "Trip",
      destination: null,
      country_code: null,
      start_date: date,
      end_date: date,
      vibes,
      cover_image_path: null,
      place_lat: options.placeLat ?? null,
      place_lng: null,
    },
    notes: [],
    photos: Array.from({ length: count }, (_, i) => ({
      id: `p${i}`,
      day_date: date,
      taken_at: `${date}T12:00:00Z`,
      created_at: `${date}T12:00:00Z`,
      storage_path: `u/t/p${i}.jpg`,
      caption: null,
      use_in_wrap_up: null,
      lat: options.lat === undefined ? 50 : options.lat,
      lng: options.lat === null ? null : 10,
      summary: i >= count - (options.undescribed ?? 0)
        ? null
        : i < (options.snowy ?? 0)
        ? "Two skiers on a snowy slope under a blue sky"
        : options.summary ?? "A street with old houses and a cafe",
    })),
    completedBonusTasks: [],
    starsEarned: 0,
    latestAchievement: null,
  };
}

Deno.test("an Oman-like memory (desert, Adventure, December, lat 23) plays Sky Story (#507)", () => {
  const route = routeFilm(
    memory(["Adventure"], {
      date: "2026-12-12",
      lat: 23,
      summary: "Sand dunes at sunset with a camel",
    }),
    { firstSnow: true },
  );
  assertEquals(route.template, "sky_story");
  assertStringIncludes(route.reason, "Default");
  assertStringIncludes(route.reason, "0 % snow photos");
  assertStringIncludes(route.reason, "lat 23");
});

Deno.test("Romantic beats snow: Golden Vows", () => {
  const route = routeFilm(
    memory(["Romantic"], { snowy: 20, date: "2026-01-10" }),
    { firstSnow: true },
  );
  assertEquals(route.template, "golden_vows");
  assertEquals(route.reason, "Romantic vibe");
});

Deno.test("Nightlife: Neon Night (Last Round is paused)", () => {
  assertEquals(routeFilm(memory(["Nightlife"])).template, "neon_night");
  assertEquals(
    routeFilm(memory(["Foodie", "Nightlife"]), { firstSnow: true }).template,
    "neon_night",
  );
});

Deno.test("Hiking & camping: Field Notes; Adventure, Road trip, Wildlife pick nothing", () => {
  const route = routeFilm(memory(["Hiking & camping"]));
  assertEquals(route.template, "field_notes");
  assertEquals(route.reason, "Hiking & camping vibe");
  assertEquals(
    routeFilm(memory([" hiking & CAMPING "])).template,
    "field_notes",
  );
  for (const vibe of ["Adventure", "Road trip", "Wildlife"]) {
    assertEquals(routeFilm(memory([vibe])).template, "sky_story");
  }
  // Romantic > Nightlife > Hiking & camping.
  assertEquals(
    routeFilm(memory(["Hiking & camping", "Nightlife"])).template,
    "neon_night",
  );
  assertEquals(
    routeFilm(memory(["Hiking & camping", "Romantic"])).template,
    "golden_vows",
  );
});

Deno.test("snow photos, no vibe: First Snow (on since #508; its flag still switches it off)", () => {
  // A ski trip in April: 8 of 20 photos (40 %) show snow.
  const ski = memory([], { snowy: 8, date: "2026-04-10", lat: 46 });
  const on = routeFilm(ski, { firstSnow: true });
  assertEquals(on.template, "first_snow");
  // The matched words show in the inspector's Route line.
  assertEquals(on.reason, "Winter: 40 % snow photos (skiers, snowy)");
  // The player shipped (#508): the flag is on, and off it plays Sky Story.
  assertEquals(FIRST_SNOW_ENABLED, true);
  assertEquals(playedOf(on), "first_snow");
  assertEquals(playedOf(on, false), "sky_story");
  const off = routeFilm(ski, { firstSnow: false });
  assertEquals(off.template, "sky_story");
  assertEquals(
    off.reason,
    "Winter (First Snow not shipped yet): 40 % snow photos (skiers, snowy)",
  );
  // Below 30 %: not winter by snow (5 of 20 = 25 %, a summer month).
  assertEquals(
    routeFilm(memory([], { snowy: 5, date: "2026-07-10" }), {
      firstSnow: true,
    }).template,
    "sky_story",
  );
});

Deno.test("cold season at a cold place, with some snow: hemisphere-aware", () => {
  // Southern-hemisphere July at lat −45 (e.g. Queenstown), 2 of 20 photos
  // (10 %) snowy.
  const south = routeFilm(
    memory([], { date: "2026-07-15", lat: -45, snowy: 2 }),
    { firstSnow: true },
  );
  assertEquals(south.template, "first_snow");
  assertStringIncludes(south.reason, "100 % of photos in winter months");
  assertStringIncludes(south.reason, "lat 45");
  // The same July in the north is summer.
  assertEquals(
    routeFilm(memory([], { date: "2026-07-15", lat: 45, snowy: 2 }), {
      firstSnow: true,
    }).template,
    "sky_story",
  );
  // January in Tallinn is winter; January in Oman isn't (too warm).
  assertEquals(
    routeFilm(memory([], { date: "2026-01-15", lat: 59, snowy: 2 }), {
      firstSnow: true,
    }).template,
    "first_snow",
  );
  assertEquals(
    routeFilm(memory([], { date: "2026-01-15", lat: 23, snowy: 2 }), {
      firstSnow: true,
    }).template,
    "sky_story",
  );
  // No photo GPS: the picked place's latitude stands in.
  assertEquals(
    routeFilm(
      memory([], { date: "2026-02-01", lat: null, placeLat: 60, snowy: 2 }),
      { firstSnow: true },
    ).template,
    "first_snow",
  );
  // No position at all: not winter by season.
  const nowhere = routeFilm(memory([], { date: "2026-02-01", lat: null }), {
    firstSnow: true,
  });
  assertEquals(nowhere.template, "sky_story");
  assertStringIncludes(nowhere.reason, "no photo positions");
});

Deno.test("Rome, December, 0 snow photos → Sky Story: the season needs snow evidence", () => {
  const rome = routeFilm(
    memory([], {
      date: "2026-12-24",
      lat: 41.9,
      summary: "Christmas lights over a busy piazza at night",
    }),
    { firstSnow: true },
  );
  assertEquals(rome.template, "sky_story");
  assertStringIncludes(rome.reason, "100 % of photos in winter months, lat 42");
  assertStringIncludes(rome.reason, "0 % snow photos: no snow evidence");
  // 1 snowy photo of 20 (5 %) is still too little.
  assertEquals(
    routeFilm(memory([], { date: "2026-12-24", lat: 41.9, snowy: 1 }), {
      firstSnow: true,
    }).template,
    "sky_story",
  );
});

Deno.test("snow is read only when half the photos have a description", () => {
  // 8 snowy of 9 described, 11 not described (9 of 20 < half): not read.
  const sparse = routeFilm(
    memory([], { snowy: 8, undescribed: 11, date: "2026-01-10", lat: 60 }),
    { firstSnow: true },
  );
  assertEquals(sparse.template, "sky_story");
  assertStringIncludes(sparse.reason, "snow not read: descriptions on 9 of 20");
  // 10 of 20 described (half): read, 8 of 10 snowy.
  const half = routeFilm(
    memory([], { snowy: 8, undescribed: 10, date: "2026-04-10", lat: 46 }),
    { firstSnow: true },
  );
  assertEquals(half.template, "first_snow");
  assertStringIncludes(half.reason, "80 % snow photos");
});

Deno.test("left-out photos don't count", () => {
  const trip = memory([], { snowy: 10, count: 20, date: "2026-07-10" });
  for (const p of trip.photos.slice(0, 10)) p.use_in_wrap_up = false;
  assertEquals(routeFilm(trip, { firstSnow: true }).template, "sky_story");
});

Deno.test("snow words, not ice cream", () => {
  assert(showsSnow("Snow-covered pine trees"));
  assert(showsSnow("A frozen lake with skaters"));
  assert(showsSnow("Skiing down an icy slope"));
  assert(!showsSnow("Two cones of ice cream by the sea"));
  assert(!showsSnow("Iced coffee on a cafe table"));
  assert(!showsSnow(null));
  assert(!showsSnow("Skinny street with lanterns"));
});

Deno.test("a draft keeps its stored route; an old version or new vibes route again", () => {
  const trip = memory(["Adventure"]);
  const stored = {
    film_route: {
      version: ROUTING_VERSION,
      template: "neon_night",
      reason: "Nightlife vibe",
      vibes: ["adventure "],
    },
  };
  // Same vibes (order, case and spacing aside): kept as it was routed.
  const kept = filmRouteFor(stored, trip);
  assertEquals(kept.fresh, false);
  assertEquals(kept.route.template, "neon_night");
  // A route from before #507 (none stored, or an older version): once.
  assertEquals(filmRouteFor({ film_style: "field_notes" }, trip).fresh, true);
  assertEquals(
    filmRouteFor({ film_route: { ...stored.film_route, version: 1 } }, trip)
      .route.template,
    "sky_story",
  );
  // A vibe edit (#484): routed again.
  const edited = filmRouteFor(stored, memory(["Hiking & camping"]));
  assertEquals(edited.fresh, true);
  assertEquals(edited.route.template, "field_notes");
});

Deno.test("vibe rules alone (the app's mirror, and the line theme)", () => {
  assertEquals(playedTemplate(["Nightlife"]), "neon_night");
  assertEquals(playedTemplate(["Romantic"]), "golden_vows");
  assertEquals(chosenTemplate(["Hiking & camping"]), "field_notes");
  assertEquals(chosenTemplate(["Wildlife"]), "sky_story");
  assertEquals(playedTemplate([]), "sky_story");
  // Trail vibes still read their words as outdoors lines.
  assertEquals(themeTemplate(["Wildlife"]), "field_notes");
  assertEquals(themeTemplate(["Chill"]), "sky_story");
  assertEquals(themeTemplate(["Road trip", "Romantic"]), "golden_vows");
});
