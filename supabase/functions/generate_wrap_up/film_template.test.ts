import {
  assert,
  assertEquals,
  assertStringIncludes,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  chosenTemplate,
  filmRouteFor,
  FIRST_SNOW_ENABLED,
  playedOf,
  playedTemplate,
  routeFilm,
  ROUTING_VERSION,
  showsSnow,
  showsWater,
  SUNKISSED_ENABLED,
  themeTemplate,
  warmFacts,
  warmOf,
  waterPhotoIds,
  waterWords,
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
  const date = options.date ?? "2026-10-10";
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

Deno.test("an Oman-like memory (desert, Adventure, December, lat 23) plays Sunkissed since #551 (#507 said Sky Story)", () => {
  const route = routeFilm(
    memory(["Adventure"], {
      date: "2026-12-12",
      lat: 23,
      summary: "Sand dunes at sunset with a camel",
    }),
    { firstSnow: true },
  );
  // A tropical place in December is warm weather: the only routing example
  // of #507 that changed with #551.
  assertEquals(route.template, "sunkissed");
  assertStringIncludes(route.reason, "tropical (lat 23)");
  // With the flag off it would play Sky Story.
  const on = routeFilm(
    memory(["Adventure"], {
      date: "2026-12-12",
      lat: 23,
      summary: "Sand dunes at sunset with a camel",
    }),
    { firstSnow: true, sunkissed: false },
  );
  assertEquals(on.template, "sky_story");
  assertStringIncludes(on.reason, "Warm (Sunkissed not shipped yet)");
});

Deno.test("Oman in December by latitude: Nizwa and Salalah are tropical, Muscat (23.6) is just outside (#551)", () => {
  const at = (lat: number) =>
    routeFilm(
      memory(["Adventure"], { date: "2026-12-12", lat }),
      { firstSnow: true, sunkissed: true },
    ).template;
  assertEquals(at(22.9), "sunkissed"); // Nizwa
  assertEquals(at(17), "sunkissed"); // Salalah
  assertEquals(at(23.5), "sunkissed");
  assertEquals(at(23.6), "sky_story"); // Muscat: December is winter there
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
      sunkissed: false,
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
      sunkissed: false,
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
    // Not winter: the tropics are warm weather (#551).
    "sunkissed",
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
  assertEquals(
    routeFilm(trip, { firstSnow: true, sunkissed: false }).template,
    "sky_story",
  );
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

// ---- Sunkissed (#551): warm weather, rule 4b ----

const ON = { firstSnow: true, sunkissed: true };

// A memory with one photo a day on each of [dates].
function days(
  dates: string[],
  lat: number | null,
  options: { vibes?: string[]; placeLat?: number | null; summary?: string } =
    {},
): TripData {
  const data = memory(options.vibes ?? ["Chill"], {
    count: 1,
    lat,
    placeLat: options.placeLat ?? null,
    summary: options.summary,
  });
  data.photos = dates.map((d, i) => ({
    ...data.photos[0],
    id: `p${i}`,
    day_date: d,
    taken_at: `${d}T12:00:00Z`,
    created_at: `${d}T12:00:00Z`,
  }));
  return data;
}

const week = (month: string) =>
  [1, 2, 3, 4, 5, 6, 7].map((d) => `2026-${month}-0${d}`);

Deno.test("Tuscany in July plays Sunkissed", () => {
  const route = routeFilm(days(week("07"), 43.3), ON);
  assertEquals(route.template, "sunkissed");
  assertStringIncludes(route.reason, "7 of 7 days in summer");
});

Deno.test("Bali in January plays Sunkissed (tropical, any month)", () => {
  const route = routeFilm(days(week("01"), -8.4), ON);
  assertEquals(route.template, "sunkissed");
  assertStringIncludes(route.reason, "tropical");
});

Deno.test("Sydney in January plays Sunkissed (southern summer)", () => {
  const route = routeFilm(days(week("01"), -33.9), ON);
  assertEquals(route.template, "sunkissed");
});

Deno.test("Paris in October plays Sky Story", () => {
  const route = routeFilm(days(week("10"), 48.8), ON);
  assertEquals(route.template, "sky_story");
  assertStringIncludes(route.reason, "not warm");
});

Deno.test("Sydney in July is winter there: Sky Story, not Sunkissed", () => {
  assertEquals(routeFilm(days(week("07"), -33.9), ON).template, "sky_story");
});

Deno.test("Lapland in January plays First Snow, not Sunkissed", () => {
  const route = routeFilm(
    memory(["Chill"], { snowy: 20, date: "2026-01-10", lat: 68 }),
    ON,
  );
  assertEquals(route.template, "first_snow");
});

Deno.test("a southern ski trip in July stays Winter, summer-looking or not", () => {
  const route = routeFilm(
    memory(["Chill"], { snowy: 12, date: "2026-07-10", lat: -45.0 }),
    ON,
  );
  // 12 of 20 photos show snow: ≥ 30 % is winter, whatever the month.
  assertEquals(route.template, "first_snow");
});

Deno.test("a romantic beach trip plays Golden Vows", () => {
  const route = routeFilm(
    days(week("07"), 36.7, {
      vibes: ["Romantic"],
      summary: "A beach at sunset",
    }),
    ON,
  );
  assertEquals(route.template, "golden_vows");
});

Deno.test("Hiking & camping in July plays Field Notes, not Sunkissed", () => {
  assertEquals(
    routeFilm(days(week("07"), 46.5, { vibes: ["Hiking & camping"] }), ON)
      .template,
    "field_notes",
  );
});

Deno.test("an unknown location is never warm: Sky Story", () => {
  const route = routeFilm(days(week("07"), null), ON);
  assertEquals(route.template, "sky_story");
  assertStringIncludes(route.reason, "no photo positions or picked place");
});

Deno.test("the picked place's latitude stands in for missing GPS", () => {
  assertEquals(
    routeFilm(days(week("07"), null, { placeLat: 43.3 }), ON).template,
    "sunkissed",
  );
});

Deno.test("most of the days decide: a trip mostly in September is not warm", () => {
  const mixed = [
    "2026-08-29",
    "2026-08-30",
    "2026-08-31",
    "2026-09-01",
    "2026-09-02",
    "2026-09-03",
  ];
  const facts = warmFacts(days(mixed, 45));
  assertEquals([facts.days, facts.summer], [6, 3]);
  // Exactly half is not "most".
  assertEquals(warmOf(facts).warm, false);
  assertEquals(
    warmOf(warmFacts(days([...mixed.slice(0, 4), "2026-09-04"], 45))).warm,
    true,
  );
});

Deno.test("days count once however many photos they hold", () => {
  const data = memory(["Chill"], { count: 30, date: "2026-07-10", lat: 43 });
  assertEquals(warmFacts(data).days, 1);
  assertEquals(warmOf(warmFacts(data)).warm, true);
});

Deno.test("too far north is not warm: a June trip at 65° plays Sky Story", () => {
  assertEquals(routeFilm(days(week("06"), 65), ON).template, "sky_story");
});

Deno.test("with the flag off warm weather still plays Sky Story", () => {
  const route = routeFilm(days(week("07"), 43.3), {
    firstSnow: true,
    sunkissed: false,
  });
  // The player shipped (#551): the flag is on.
  assertEquals(SUNKISSED_ENABLED, true);
  assertEquals(route.template, "sky_story");
  assertStringIncludes(route.reason, "Sunkissed not shipped yet");
  assertEquals(
    playedOf({ ...route, template: "sunkissed" }, true, false),
    "sky_story",
  );
  assertEquals(
    playedOf({ ...route, template: "sunkissed" }, true, true),
    "sunkissed",
  );
});

Deno.test("the routing version is 3: a draft routed before #551 routes again", () => {
  assertEquals(ROUTING_VERSION, 3);
  const old = {
    film_route: {
      version: 2,
      template: "sky_story",
      reason: "x",
      vibes: ["Chill"],
    },
  };
  const again = filmRouteFor(old, days(week("07"), 43.3), ON);
  assertEquals(again.fresh, true);
  assertEquals(again.route.template, "sunkissed");
  // A current route is kept as stored: the film doesn't change under the user.
  const kept = filmRouteFor(
    { film_route: again.route },
    days(week("10"), 48.8),
    ON,
  );
  assertEquals(kept.fresh, false);
  assertEquals(kept.route.template, "sunkissed");
});

Deno.test("water words: sea, beach, pool, lake, coast, ocean, shore, swimming", () => {
  for (
    const summary of [
      "A sea view from a terrace",
      "People on a sandy beach",
      "A turquoise pool with loungers",
      "A mountain lake at dawn",
      "A rocky coast with a lighthouse",
      "The ocean at low tide",
      "Pebbles on the shore",
      "Children swimming in the shallows",
    ]
  ) {
    assert(showsWater(summary), summary);
  }
  assertEquals(waterWords("Beach and sea, a pool nearby"), [
    "beach",
    "sea",
    "pool",
  ]);
});

Deno.test("water words ignore what isn't water", () => {
  for (
    const summary of [
      "A street with old houses and a cafe",
      "A pool table in a bar",
      "A seaweed salad",
      "Seashells in a bowl",
      "",
    ]
  ) {
    assertEquals(showsWater(summary), false, summary);
  }
  assertEquals(showsWater(null), false);
  assertEquals(showsWater(undefined), false);
});

Deno.test("the water scene needs at least two water photos (waterPhotoIds)", () => {
  const data = days(week("07"), 43);
  data.photos[0].summary = "A beach at noon";
  assertEquals(waterPhotoIds(data), ["p0"]);
  data.photos[3].summary = "Swimming in a lake";
  assertEquals(waterPhotoIds(data), ["p0", "p3"]);
  // A photo left out of the film never counts.
  data.photos[3].use_in_wrap_up = false;
  assertEquals(waterPhotoIds(data), ["p0"]);
});

// A memory at [lat] in [date] with [water] beach photos (#551 winter sun).
const beachTrip = (date: string, lat: number, water: number) => {
  const m = memory(["Chill"], { date, lat });
  for (let i = 0; i < water; i++) {
    m.photos[i].summary = "People on a sandy beach by the sea";
  }
  return routeFilm(m, { firstSnow: true, sunkissed: true });
};

Deno.test("winter sun: up to 30° with 2+ water photos is warm in any month (#551)", () => {
  assertEquals(beachTrip("2026-12-12", 23.6, 3).template, "sunkissed"); // Muscat
  assertEquals(beachTrip("2026-12-12", 23.6, 0).template, "sky_story");
  assertEquals(beachTrip("2026-12-12", 23.6, 1).template, "sky_story");
  assertEquals(beachTrip("2026-12-12", 25.2, 4).template, "sunkissed"); // Dubai
  assertEquals(beachTrip("2027-01-10", 28.3, 4).template, "sunkissed"); // Tenerife
  assertEquals(beachTrip("2027-01-10", 28.6, 0).template, "sky_story"); // Delhi
  assertEquals(beachTrip("2027-01-10", 30.1, 4).template, "sky_story"); // boundary
  assertEquals(beachTrip("2027-01-10", 30, 4).template, "sunkissed");
  assertStringIncludes(beachTrip("2026-12-12", 23.6, 3).reason, "winter sun");
});
