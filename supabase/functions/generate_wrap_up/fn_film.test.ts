// Field Notes cut by code, words picked (#495): the spec's examples
// (fn_fixtures.ts, FIELD_NOTES_SPEC.md §9–10) and the shared rules.
import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import type { TripData } from "./gather.ts";
import { fieldNotesFilm, fnLimitSeconds, fnMustShow } from "./fn_film.ts";
import { buildFnSkeleton, clusterize, placesOf, todOf } from "./fn_skeleton.ts";
import { buildFnSlots, fnNoteGroups, fnNoteScenes } from "./fn_slots.ts";
import { CLOCK, DAY_N, hasVerb, lineFitsHour, notAName } from "./film_slots.ts";
import { sameLine } from "./neon_night.ts";
import {
  fishing,
  type FnExample,
  hike,
  oneDay,
  roadtrip,
  thorofare,
  thorofareReal,
} from "./fn_fixtures.ts";

const film = (ex: FnExample, data: TripData = ex.tripData) =>
  fieldNotesFilm(data, null, {
    heroScores: ex.heroScores,
    orientations: ex.orientations,
  });

const EXAMPLES: [string, () => FnExample][] = [
  ["fishing", fishing],
  ["hike", hike],
  ["roadtrip", roadtrip],
  ["one day", oneDay],
  ["thorofare", thorofare],
  ["thorofare (real)", thorofareReal],
];

Deno.test("the spec's examples pass every rule check (§9)", () => {
  for (const [name, make] of EXAMPLES) {
    const f = film(make());
    for (const c of f.checks) {
      assert(c.ok, `${name}: ${c.rule} ${c.note ?? ""}`);
    }
    assert(f.seconds <= f.limit_seconds + 1e-9, `${name}: ${f.seconds}`);
    assertEquals(f.content!.seconds, f.seconds);
  }
});

Deno.test("lengths follow the photos: near the spec's measured films (§9)", () => {
  // The spec measured the prototype with user-written chapter titles;
  // ours are picked from the user's words, so a few seconds either way.
  const near = (actual: number, spec: number) =>
    assert(Math.abs(actual - spec) <= 5, `${actual} vs ${spec}`);
  near(film(fishing()).seconds, 51.9);
  near(film(hike()).seconds, 70.0);
  near(film(roadtrip()).seconds, 75.0);
  assertEquals(fnLimitSeconds(15), 53.5);
  assertEquals(fnLimitSeconds(60), 75);
  // The floor: a small film is never under 46 s.
  assert(film(oneDay()).seconds >= 46);
});

Deno.test("route with 2+ places, camp at one place or none (§7.3)", () => {
  assertEquals(film(fishing()).variant.variant, "camp");
  assertEquals(film(oneDay()).variant.variant, "camp");
  assertEquals(film(hike()).variant.variant, "route");
  assertEquals(film(roadtrip()).variant.variant, "route");
  // The route's stops are the user's place names, in day order.
  assertEquals(
    film(hike()).content!.groups.map((g) => g.place),
    ["Abisko", "Abiskojaure", "Alesjaure", "Tjäktja"],
  );
  // Places: hidden (0) when nothing is known.
  assertEquals(film(oneDay()).content!.counts.places, 0);
  assertEquals(film(hike()).content!.counts.places, 4);
});

Deno.test("the memory's picked place names a stop only near its GPS, never next to a photo's place", () => {
  const ex = hike();
  const data: TripData = {
    ...ex.tripData,
    trip: {
      ...ex.tripData.trip,
      destination: "Kiruna, Sweden",
      place_lat: 67.85,
      place_lng: 20.22,
    },
    photos: ex.tripData.photos.map((p) =>
      p.day_date === "2026-07-23" ? { ...p, place_text: null } : p
    ),
  };
  // Tjäktja is ~80 km from Kiruna: an unnamed stop, not "Kiruna".
  assertEquals(film(ex, data).content!.groups[3].place, null);
  const near: TripData = {
    ...data,
    trip: { ...data.trip, place_lat: 67.99, place_lng: 18.3 },
  };
  assertEquals(film(ex, near).content!.groups[3].place, "Kiruna");
});

Deno.test("places: every photo's typed place, else its GPS; the stops are the map's (#494)", () => {
  // The road trip's 9 typed places, though its 5 day groups are 5 stops.
  const road = film(roadtrip()).content!;
  assertEquals(road.counts.places, 9);
  assertEquals(road.groups.length, 5);
  assertEquals(placesOf(roadtrip().tripData), 9);

  const ex = oneDay();
  const at = (lat: number, lng: number, i: number) => ({
    ...ex.tripData.photos[i],
    place_text: null,
    lat,
    lng,
  });
  const gps = (trip: Partial<TripData["trip"]>, photos: TripData["photos"]) =>
    placesOf({
      ...ex.tripData,
      trip: { ...ex.tripData.trip, ...trip },
      photos,
    });
  // GPS alone: within 10 km is one place, farther another.
  assertEquals(gps({}, [at(59.43, 24.75, 0), at(59.44, 24.76, 1)]), 1);
  assertEquals(gps({}, [at(59.43, 24.75, 0), at(58.38, 26.72, 1)]), 2);
  // Near the picked place (50 km) GPS is that place, also next to its name.
  const tallinn = {
    destination: "Tallinn, Estonia",
    place_lat: 59.437,
    place_lng: 24.754,
  };
  const named = { ...at(59.40, 24.70, 2), place_text: "Tallinn" };
  assertEquals(gps(tallinn, [at(59.6, 25.0, 0), named]), 1);
  // A typed name joins unnamed GPS near it; two names are two places.
  assertEquals(
    gps({}, [at(59.43, 24.75, 0), {
      ...at(59.431, 24.751, 1),
      place_text: "Old town",
    }]),
    1,
  );
  assertEquals(
    gps({}, [{ ...at(59.43, 24.75, 0), place_text: "Old town" }, {
      ...at(59.431, 24.751, 1),
      place_text: "Kalamaja",
    }]),
    2,
  );
  // Nothing on the photos: the picked place is the memory's one place.
  assertEquals(gps(tallinn, ex.tripData.photos), 1);
  assertEquals(gps({}, ex.tripData.photos), 0);
});

Deno.test("quests: timed ones by day and time, then untimed in the user's order (#494)", () => {
  const ex = hike();
  const q = (title: string, day: string, time: string | null) => ({
    title,
    day_date: day,
    time,
    completed_at: null,
  });
  // As gather.ts reads them: day, time (untimed last), position.
  const quests = [
    q("Pack the stove", "2026-07-20", null),
    q("Reach Abiskojaure", "2026-07-20", "17:00:00"),
    q("Spot a reindeer", "2026-07-21", "09:10:00"),
    q("Swim in a glacier lake", "2026-07-21", "14:20:00"),
    q("Write a postcard", "2026-07-21", null),
    q("Train to Abisko", "2026-07-20", "08:30:00"),
  ];
  const content = film(ex, { ...ex.tripData, quests }).content!;
  assertEquals(content.quests.map((x) => [x.text, x.time, x.day]), [
    ["Train to Abisko", "08:30", 1],
    ["Reach Abiskojaure", "17:00", 1],
    ["Spot a reindeer", "09:10", 2],
    ["Swim in a glacier lake", "14:20", 2],
    ["Pack the stove", null, 1],
    ["Write a postcard", null, 2],
  ]);
});

Deno.test("days follow the Journal; more than 5 days in pairs, never one dropped (§8.1)", () => {
  const f = film(roadtrip());
  const groups = f.content!.groups;
  assertEquals(groups.length, 5);
  assertEquals(groups.map((g) => g.days.length), [2, 2, 2, 2, 2]);
  assertEquals(groups.flatMap((g) => g.days).length, 10);
  const trans = f.content!.scenes.filter((s) => s.type === "daytrans");
  assertEquals(trans.map((s) => s.group), [0, 1, 2, 3, 4]);
  // A photo's scene is in its own day group; groups play in order.
  const groupOf = new Map(
    f.skeleton.groups.flatMap((g, k) =>
      g.photos.map((p) => [p.id, k] as const)
    ),
  );
  let last = -1;
  for (const s of f.content!.scenes) {
    if (s.group === null) continue;
    assert(s.group >= last, "groups play in order");
    last = s.group;
    for (const id of s.photo_ids) assertEquals(groupOf.get(id), s.group, id);
  }
  // A photo the user put on another Journal day plays there (#468).
  const ex = fishing();
  const moved = ex.tripData.photos.map((p) =>
    p.id === "fishing-3" ? { ...p, day_date: "2026-08-16" } : p
  );
  const sk = buildFnSkeleton({ ...ex.tripData, photos: moved }, ex);
  assert(sk.groups[1].photos.some((p) => p.id === "fishing-3"));
});

Deno.test("scenes show their photos in time order; every film photo is in the finale", () => {
  for (const [, make] of EXAMPLES) {
    const ex = make();
    const f = film(ex);
    const at = new Map(
      ex.tripData.photos.map((p) => [p.id, Date.parse(p.taken_at!)]),
    );
    for (const s of f.content!.scenes) {
      const times = s.photo_ids.map((id) => at.get(id)!);
      assertEquals(times, [...times].sort((a, b) => a - b), s.type);
    }
    assertEquals(
      f.content!.finale_photo_ids.length,
      ex.tripData.photos.length,
    );
  }
});

Deno.test("the blanket guarantee: an hour of 4+ photos plays a picnic blanket (§8.3.3)", () => {
  for (const [name, make] of EXAMPLES) {
    const f = film(make());
    if (!f.skeleton.needs_board) continue;
    assert(
      f.content!.scenes.some((s) => s.type === "specimen"),
      `${name}: no blanket`,
    );
  }
});

Deno.test("big films get a roll of 12; small ones don't (§8.4)", () => {
  const road = film(roadtrip()).content!.scenes.filter((s) =>
    s.type === "roll"
  );
  assertEquals(road.length, 1);
  assertEquals(road[0].photo_ids.length, 12);
  assertEquals(
    film(hike()).content!.scenes.some((s) => s.type === "roll"),
    false,
  );
});

Deno.test("the note page plays once, in its note's day group, on its photo", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const f = film(ex);
    const notes = f.content!.scenes.filter((s) => s.type === "note");
    assertEquals(notes.length, 1, name);
    const note = notes[0];
    const groups = fnNoteGroups(ex.tripData, f.skeleton);
    assertEquals(note.group, groups.get(note.line!.note_id), name);
    const own = ex.tripData.notes.find((n) => n.id === note.line!.note_id)!;
    if (own.photo_id) assertEquals(note.photo_ids, [own.photo_id]);
  }
});

Deno.test("every line plays on its own scene (#456)", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const f = film(ex);
    const homes = fnNoteScenes(ex.tripData, f.skeleton);
    const slots = buildFnSlots(ex.tripData, f.skeleton, "en");
    for (const s of slots.filter((x) => x.kind === "line")) {
      for (const c of s.candidates) {
        assertEquals(homes.get(c.note_id!), s.scene, `${name} ${s.slot}`);
      }
    }
  }
});

Deno.test("no words twice; titles are names, never a clock time or Day N", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const f = film(ex);
    // A day page's fallback title may repeat (#505: never blank) and may
    // be the memory's name.
    const fallback = new Set(
      f.report.filter((x) => x.reason.includes("no usable title")).map((x) =>
        x.slot
      ),
    );
    const isFallback = (s: { type: string; group: number | null }) =>
      s.type === "daytrans" && fallback.has(`d${s.group! + 1}.title`);
    const again = new Set(
      f.report.filter((x) => x.reason.includes(", again")).map((x) => x.slot),
    );
    const shown = f.content!.scenes.flatMap((s) => [
      ...(s.title &&
          !(s.type === "daytrans" && again.has(`d${s.group! + 1}.title`))
        ? [s.title]
        : []),
      ...(s.line ? [s.line.text] : []),
    ]);
    shown.forEach((a, i) =>
      shown.slice(i + 1).forEach((b) =>
        assert(!sameLine(a, b), `${name}: "${a}" twice`)
      )
    );
    for (const s of f.content!.scenes) {
      if (!s.title) continue;
      assert(!hasVerb(s.title), `${name}: "${s.title}" is half a sentence`);
      assert(!CLOCK.test(s.title) && !DAY_N.test(s.title), s.title);
      if (!isFallback(s)) {
        assert(!sameLine(s.title, ex.tripData.trip.name), s.title);
      }
    }
  }
});

Deno.test("a lake hero only for a strong landscape of water or mountains", () => {
  const ex = fishing();
  const sk = buildFnSkeleton(ex.tripData, ex);
  for (const s of sk.scenes.filter((x) => x.type === "lake")) {
    // The skeleton's lakes (the rhythm rule may turn a second hero later).
    const p = s.photos[0];
    assertEquals(ex.orientations[p.id], "landscape");
    assert(sk.quality(p) >= 0.72);
    assert(/lake|mountain|sea/.test(p.summary ?? ""));
  }
  // No water in the summary: a hero, never a lake.
  const dry: TripData = {
    ...ex.tripData,
    photos: ex.tripData.photos.map((p) => ({ ...p, summary: "a tent" })),
  };
  assertEquals(
    buildFnSkeleton(dry, ex).scenes.some((s) => s.type === "lake"),
    false,
  );
});

Deno.test("hours and bursts: clusters cut at their gaps", () => {
  const ex = fishing();
  const day1 = ex.tripData.photos.filter((p) => p.day_date === "2026-08-15");
  assertEquals(clusterize(day1, 60).map((c) => c.length), [6, 2, 1, 2]);
  assertEquals(todOf(5.5), "dawn");
  assertEquals(todOf(20), "fire");
  assertEquals(todOf(22), "night");
});

Deno.test("an evening's 'yesterday' note written during the trip goes to the day before", () => {
  const ex = hike();
  const data: TripData = {
    ...ex.tripData,
    notes: [
      ...ex.tripData.notes,
      {
        id: "yesterday",
        day_date: "2026-07-22",
        content: "Yesterday the reindeer came right up to the tent.",
        taken_at: "2026-07-22T08:00:00Z",
        utc_offset_minutes: 0,
      },
    ],
  };
  const sk = buildFnSkeleton(data, ex);
  assertEquals(fnNoteGroups(data, sk).get("yesterday"), 1);
});

Deno.test("director picks hold by id; a pick off its slot's list takes code's", () => {
  const ex = hike();
  const code = film(ex);
  const chLine = code.report.find((r) => r.slot.endsWith(".line"))!;
  const other = chLine.candidates.find((c) => c.id !== chLine.chosen[0]?.id);
  const picks = {
    [chLine.slot]: { ids: other ? [`${chLine.slot}/${other.id}`] : [] },
    note: { ids: ["ch1.line/n:x"] },
  };
  const f = fieldNotesFilm(ex.tripData, picks, {
    heroScores: ex.heroScores,
    orientations: ex.orientations,
  });
  const r = f.report.find((x) => x.slot === chLine.slot)!;
  if (other) {
    assertEquals(r.source, "director");
    assertEquals(r.chosen[0]?.text ?? other.text, other.text);
  }
  const note = f.report.find((x) => x.slot === "note")!;
  assertEquals(note.source, "code");
  assert(note.reason.includes("valid only there"), note.reason);
  assertEquals(f.content!.source, "director");
});

Deno.test("notes shown nowhere say why", () => {
  const f = film(roadtrip());
  assert(f.unlisted.length > 0);
  for (const u of f.unlisted) assert(u.reason.length > 0);
  const shown = new Set(
    f.content!.scenes.flatMap((s) => s.line ? [s.line.note_id] : []),
  );
  for (const u of f.unlisted) assert(!shown.has(u.note_id));
});

Deno.test("the film is the same every time (deterministic)", () => {
  assertEquals(
    JSON.stringify(film(roadtrip()).content),
    JSON.stringify(film(roadtrip()).content),
  );
});

Deno.test("no film photos: no content", () => {
  const ex = fishing();
  const f = film(ex, { ...ex.tripData, photos: [] });
  assertEquals(f.content, null);
});

Deno.test("the fixed labels follow the notes' language; counts hide nothing known", () => {
  const road = film(roadtrip()).content!;
  assertEquals(road.language, "ru");
  assertEquals(road.counts.days, 10);
  assertEquals(road.counts.notes, 15);
  const hk = film(hike()).content!;
  assertEquals(hk.language, "en");
  assertEquals(hk.quests.length, 5);
  assertEquals(hk.quests.filter((q) => q.done).length, 4);
  assertEquals(
    hk.scenes.filter((s) => s.type === "plan").length,
    1,
  );
  assertEquals(film(fishing()).content!.quests, []);
});

Deno.test("every film photo carries its hero score for the film roll (#494)", () => {
  const ex = roadtrip();
  const content = film(ex).content!;
  assertEquals(
    Object.keys(content.photo_scores).sort(),
    [...content.finale_photo_ids].sort(),
  );
  for (const id of content.finale_photo_ids) {
    assertEquals(content.photo_scores[id], ex.heroScores[id] ?? 3);
  }
  // Without an analysis: 3.
  const bare = fieldNotesFilm(ex.tripData, null, {}).content!;
  assert(Object.values(bare.photo_scores).every((s) => s === 3));
});

// --- After Thorofare (#500) ---

Deno.test("Thorofare: every photo in a scene, a line wherever one belongs (#500, #503)", () => {
  const ex = thorofare();
  const f = film(ex);
  const scenes = f.content!.scenes;
  // Was 7 / 15: now every photo plays in a scene.
  assertEquals(f.shown, { scenes: 15, photos: 15 });
  // Days of 5 lone photos spread from morning to evening: a clothesline,
  // a picnic blanket and a film strip — each once (#503).
  assertEquals(
    scenes.filter((s) => ["chapter", "specimen", "filmstrip"].includes(s.type))
      .map((s) => `${s.group}:${s.type}`),
    ["0:chapter", "1:specimen", "2:filmstrip"],
  );
  // Days 1 and 2 show a line besides the note page; day 3's note was
  // written at noon, near no photo but the cover: no hero takes it (#503).
  for (const g of [0, 1]) {
    assert(
      scenes.some((s) => s.group === g && s.type !== "note" && s.line),
      `day group ${g + 1}`,
    );
  }
  for (const c of f.checks) assert(c.ok, `${c.rule} ${c.note ?? ""}`);
});

// --- Variety first (#503) ---

Deno.test("the real Thorofare: clothesline, blanket and film strip; 15 / 15; no evening line on a morning photo (#503)", () => {
  const ex = thorofareReal();
  const f = film(ex);
  const scenes = f.content!.scenes;
  assertEquals(f.shown, { scenes: 15, photos: 15 });
  const kinds = scenes.map((s) => s.type).filter((t) =>
    ["chapter", "specimen", "filmstrip"].includes(t)
  );
  assertEquals(new Set(kinds).size, 3, kinds.join(","));
  assertEquals(kinds.length, 3, "no type twice while another fits");
  // "Sunset that evening…" was written at 10:20: it belongs to the 10:00
  // photo by time, but names the evening — it goes under no hero.
  const photos = new Map(ex.tripData.photos.map((p) => [p.id, p]));
  for (const s of scenes) {
    if ((s.type === "hero" || s.type === "lake") && s.line) {
      assert(!/sunset/i.test(s.line.text), s.line.text);
      const p = photos.get(s.photo_ids[0])!;
      const n = ex.tripData.notes.find((x) => x.id === s.line!.note_id)!;
      const gap = Math.abs(Date.parse(n.taken_at!) - Date.parse(p.taken_at!));
      assert(n.photo_id === p.id || gap <= 90 * 60_000, s.line.text);
    }
  }
  for (const c of f.checks) assert(c.ok, `${c.rule} ${c.note ?? ""}`);
  // The Plan inspector says why each scene is what it is.
  const day2 = f.variety.find((v) => v.startsWith("specimen · day 2"));
  assert(day2?.includes("fits chapter") || day2?.includes("fits specimen"));
});

Deno.test("the line rule drops the line, never the scene: the road trip keeps its 6 scene types (#503)", () => {
  const ex = roadtrip();
  const f = film(ex);
  const scenes = f.content!.scenes;
  const moments = new Set(
    scenes.map((s) => s.type).filter((t) =>
      ["chapter", "specimen", "filmstrip", "campfire", "hero", "lake"]
        .includes(t)
    ),
  );
  assertEquals(moments.size, 6, [...moments].join(","));
  assertEquals(f.seconds, 75);
  // Its lake hero's note was written the day before: no line, still there
  // — the app writes the photo's time (and place) under it instead.
  const photos = new Map(ex.tripData.photos.map((p) => [p.id, p]));
  const lake = scenes.find((s) => s.type === "lake")!;
  assertEquals(lake.line ?? null, null);
  assert(!photos.get(lake.photo_ids[0])!.caption);
  // Every hero line that does show belongs to its photo.
  for (const s of scenes) {
    if ((s.type === "hero" || s.type === "lake") && s.line) {
      const p = photos.get(s.photo_ids[0])!;
      const n = ex.tripData.notes.find((x) => x.id === s.line!.note_id)!;
      const gap = Math.abs(Date.parse(n.taken_at!) - Date.parse(p.taken_at!));
      assert(n.photo_id === p.id || gap <= 90 * 60_000, s.line.text);
    }
  }
  // The real Thorofare's day 2: the 10:00 hero plays, without the sunset
  // line.
  const thor = film(thorofareReal()).content!.scenes;
  const day2 = thor.filter((s) => s.group === 1 && s.type === "hero");
  assertEquals(day2.length, 1);
  assertEquals(day2[0].line ?? null, null);
});

Deno.test("titles are names: no verb fragment, no interjection (#503)", () => {
  for (const bad of ["found a way through", "Wow", "Wow!", "Oh wow", "Ура!"]) {
    assert(notAName(bad), bad);
  }
  for (const ok of ["Lost Lake", "Thorofare", "Elk meadow", "Broken Hill"]) {
    assertEquals(notAName(ok), false, ok);
  }
});

Deno.test("a line names its photo's part of the day (#503)", () => {
  const sunset = "Sunset that evening was really something else.";
  assertEquals(lineFitsHour(sunset, 10), false);
  assertEquals(lineFitsHour(sunset, 17.3), true);
  assertEquals(lineFitsHour("Coffee at dawn", 6), true);
  assertEquals(lineFitsHour("Coffee at dawn", 18), false);
  assertEquals(lineFitsHour("Elk at the edge of the meadow", 10), true);
  assertEquals(lineFitsHour("Закат над озером", 20), true);
  assertEquals(lineFitsHour("Закат над озером", 9), false);
});

Deno.test("big films show at least 70 % of their photos in scenes (#500)", () => {
  for (const make of [hike, roadtrip]) {
    const f = film(make());
    assert(
      f.shown.scenes >= fnMustShow(f.shown.photos),
      `${f.shown.scenes} / ${f.shown.photos}`,
    );
  }
  assertEquals(fnMustShow(15), 15);
  assertEquals(fnMustShow(29), 29);
  assertEquals(fnMustShow(30), 21);
  assertEquals(fnMustShow(60), 42);
});

Deno.test("no more than 2 single photos in a row; no photo in neighbouring scenes (#500)", () => {
  for (const [name, make] of EXAMPLES) {
    const scenes = film(make()).content!.scenes;
    const single = (t: string) => t === "hero" || t === "lake";
    scenes.forEach((s, i) => {
      if (i < 2) return;
      assert(
        !(single(s.type) && single(scenes[i - 1].type) &&
          single(scenes[i - 2].type)),
        `${name}: 3 singles at ${i}`,
      );
      const prev = scenes[i - 1];
      if (
        s.type === "finale" || prev.type === "finale" || s.type === "closing"
      ) return;
      assert(
        !s.photo_ids.some((id) => prev.photo_ids.includes(id)),
        `${name}: ${prev.type} and ${s.type} share a photo`,
      );
    });
  }
});

Deno.test("a hero shows a line only when its photo has no caption (#500)", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const caption = new Map(ex.tripData.photos.map((p) => [p.id, p.caption]));
    for (const s of film(ex).content!.scenes) {
      if ((s.type === "hero" || s.type === "lake") && s.line) {
        assert(!caption.get(s.photo_ids[0])?.trim(), name);
      }
    }
  }
});
