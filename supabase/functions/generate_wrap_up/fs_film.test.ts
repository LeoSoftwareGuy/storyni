// First Snow cut by code, words picked (#508): the spec's examples
// (fs_fixtures.ts, FIRST_SNOW_SPEC.md §6–7) and the shared rules.
import {
  assert,
  assertEquals,
  assertStringIncludes,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import type { TripData } from "./gather.ts";
import { firstSnowFilm, fsChecks, fsLimitSeconds } from "./fs_film.ts";
import {
  buildFsBase,
  dayParts,
  FS_CAP,
  FS_MAX_QUESTS,
  FS_REVEALS,
  fsCandidates,
  fsGroupings,
} from "./fs_skeleton.ts";
import { buildFsNoteSlot, fsNoteScenes } from "./fs_slots.ts";
import { notAName, notePhrases, scopedId } from "./film_slots.ts";
import { sentencesOf } from "./excerpts.ts";
import { sameLine } from "./neon_night.ts";
import {
  birthday,
  fifteenFiveDays,
  type FsExample,
  lapland,
  norway,
  skiWeek,
  strongestPicks,
} from "./fs_fixtures.ts";

// [ex]'s film with the spec's strongest note on its note page.
function film(ex: FsExample, data: TripData = ex.tripData) {
  const options = { heroScores: ex.heroScores, bpm: ex.bpm };
  const first = firstSnowFilm(data, null, options);
  const note = first.slots.find((s) => s.slot === "note");
  const picks = note ? strongestPicks(ex, note.candidates) : null;
  return firstSnowFilm(data, picks, options);
}

const EXAMPLES: [string, () => FsExample][] = [
  ["birthday", birthday],
  ["ski week", skiWeek],
  ["norway", norway],
  ["15 photos · 5 days", fifteenFiveDays],
];

Deno.test("the spec's examples pass every rule check (§6)", () => {
  for (const [name, make] of EXAMPLES) {
    const f = film(make());
    for (const c of f.checks) {
      assert(c.ok, `${name}: ${c.rule} ${c.note ?? ""}`);
    }
    assert(f.seconds <= f.limit_seconds + 1e-9, `${name}: ${f.seconds}`);
    assertEquals(f.content!.seconds, f.seconds);
  }
});

Deno.test("lengths match the spec's stretch table within ±2 s (§6)", () => {
  const near = (name: string, actual: number, spec: number) =>
    assert(Math.abs(actual - spec) <= 2, `${name}: ${actual} vs ${spec}`);
  near("birthday", film(birthday()).seconds, 55.0);
  near("ski week", film(skiWeek()).seconds, 74.7);
  near("norway", film(norway()).seconds, 74.1);
  near("15 · 5", film(fifteenFiveDays()).seconds, 53.8);
  // The limits: up to 20 photos 55.5 s, else 75 s.
  assertEquals(fsLimitSeconds(15), 55.5);
  assertEquals(fsLimitSeconds(21), 75);
});

Deno.test("the ski week and Norway play the spec's scenes, in order (§7 B, C)", () => {
  const types = (ex: FsExample) => film(ex).content!.scenes.map((s) => s.type);
  assertEquals(types(skiWeek()), [
    "opening",
    "list",
    "snowday",
    "window",
    "pair",
    "icicle",
    "frozen",
    "warm",
    "snowday",
    "strip",
    "snowday",
    "hero",
    "note",
    "scattered",
    "finale",
    "ending",
  ]);
  assertEquals(types(norway()), [
    "opening",
    "footprints",
    "hero",
    "window",
    "strip",
    "footprints",
    "scattered",
    "note",
    "icicle",
    "frozen",
    "window",
    "pair",
    "warm",
    "finale",
    "ending",
  ]);
  // The spec's beats too (at its bpm).
  assertEquals(
    film(skiWeek()).content!.scenes.map((s) => s.beats),
    [8, 9, 3, 9, 7, 6.5, 6, 6, 3, 10, 3, 7, 13, 8, 9, 7],
  );
});

Deno.test("photos shown: every one under 30, ≥ 70 % above; all in the finale (§6.6)", () => {
  const shown = (ex: FsExample) => film(ex).shown;
  assertEquals(shown(birthday()), { scenes: 15, photos: 15 });
  assertEquals(shown(fifteenFiveDays()), { scenes: 15, photos: 15 });
  // v2 motion (#544): the strip's new length lets the ski week show 31.
  assertEquals(shown(skiWeek()), { scenes: 31, photos: 35 });
  assertEquals(shown(norway()), { scenes: 42, photos: 60 });
  // The snowflake holds every film photo: 15 and 60.
  assertEquals(film(birthday()).content!.finale_photo_ids.length, 15);
  assertEquals(film(norway()).content!.finale_photo_ids.length, 60);
});

Deno.test("no photo in two scenes, none twice in a montage", () => {
  for (const [name, make] of EXAMPLES) {
    const scenes = film(make()).content!.scenes.filter((s) =>
      s.type !== "finale"
    );
    const ids = scenes.flatMap((s) => s.photo_ids);
    assertEquals(new Set(ids).size, ids.length, name);
  }
});

Deno.test("footprints with 2+ places, snowfall at one place or none (§5.3)", () => {
  const n = film(norway());
  assertEquals(n.variant.variant, "footprints");
  assertStringIncludes(n.variant.reason, "7 distinct places");
  // The route presses the previous place, then the chapter's: up to 4.
  const prints = n.content!.scenes.filter((s) => s.type === "footprints");
  assertEquals(prints[0].places, [null, "Oslo", "Lillehammer", "Ålesund"]);
  // Ålesund, then four more: the last 4 (engine.js `slice(-4)`).
  assertEquals(prints[1].places, ["Trondheim", "Bodø", "Tromsø", "Alta"]);
  assertEquals(film(skiWeek()).variant.variant, "snowfall");
  assertEquals(film(birthday()).variant.variant, "snowfall");
  assertEquals(n.content!.counts.places, 7);
});

Deno.test("a one-day memory splits at its long breaks; one part has no transition (§6.1)", () => {
  const b = film(birthday());
  assertEquals(b.content!.multi_day, false);
  assertEquals(b.content!.chapters.map((c) => c.part), [1, 2]);
  assertEquals(
    b.content!.scenes.filter((s) => s.type === "snowday").length,
    2,
  );
  // Each part keeps 4 photos at least; a break under 2 h never splits.
  const base = buildFsBase(birthday().tripData);
  assertEquals(dayParts(base.photos).map((p) => p.length), [11, 4]);
  // A short day of photos without a 2 h break: one chapter, no transition.
  const ex = birthday();
  const close: TripData = {
    ...ex.tripData,
    photos: ex.tripData.photos.slice(0, 8),
  };
  const one = film(ex, close).content!;
  assertEquals(one.chapters.length, 1);
  assert(!one.scenes.some((s) => s.type === "snowday"));
  assertEquals(one.chapters[0].title, null);
});

Deno.test("chapter groupings: 1 day, ≤ 5 days, longer memories (§6.1)", () => {
  assertEquals(fsGroupings(1), [1]);
  assertEquals(fsGroupings(5), [1, 2]);
  assertEquals(fsGroupings(8), [2, 3, 4]);
  // A long memory also tries chapters that keep 5 transitions.
  assertEquals(fsGroupings(30), [2, 3, 4, 6]);
});

Deno.test("scene candidates follow the engine (§6.4)", () => {
  const at = (h: number, m = 0, q = 0.6, i = 0) => ({
    photo: {} as TripData["photos"][number],
    id: `p${i}`,
    t: h * 60 + m,
    dayKey: "2027-01-01",
    day: 1,
    q,
    caption: null,
    place: null,
    rank: 0,
  });
  assertEquals(fsCandidates([at(10, 0, 0.9)]), ["hero", "frozen"]);
  assertEquals(fsCandidates([at(10, 0, 0.5)]), ["frozen", "hero"]);
  assertEquals(fsCandidates([at(10), at(10, 5)]), ["pair", "warm"]);
  assertEquals(fsCandidates([at(19), at(19, 5)]), ["warm", "pair"]);
  assertEquals(
    fsCandidates([at(19, 0, .6, 1), at(19, 5, .6, 2), at(19, 9, .6, 3)]),
    ["warm", "icicle", "strip", "window"],
  );
  const six = [0, 5, 10, 20, 30, 40].map((m, i) => at(11, m, .6, i));
  assertEquals(fsCandidates(six), ["scattered", "window", "strip", "icicle"]);
});

Deno.test("reveals: at most 3, never back to back; never two scenes of a family in a row", () => {
  for (const [name, make] of EXAMPLES) {
    const scenes = film(make()).content!.scenes;
    const reveals = scenes.filter((s) => FS_REVEALS.has(s.type));
    assert(reveals.length <= 3, name);
    const fam = (t: string) => t === "note" ? "window" : t;
    scenes.forEach((s, i) => {
      if (i === 0) return;
      const p = scenes[i - 1];
      assert(fam(s.type) !== fam(p.type), `${name}: ${p.type} → ${s.type}`);
      assert(
        !(FS_REVEALS.has(s.type) && FS_REVEALS.has(p.type)),
        `${name}: reveals back to back at ${i}`,
      );
    });
  }
});

Deno.test("the note page: once, the strongest line, on the photo it belongs to (§5.11)", () => {
  const f = film(skiWeek());
  const notes = f.content!.scenes.filter((s) => s.type === "note");
  assertEquals(notes.length, 1);
  assertEquals(
    notes[0].line?.text,
    "Five days of falling over and laughing about it. Best week of the winter.",
  );
  // s30 carries that note.
  assertEquals(notes[0].photo_ids, ["s30"]);
  // The note page's note gives no other scene a line.
  const others = f.content!.scenes.filter((s) => s.type !== "note");
  assert(!others.some((s) => s.line?.note_id === notes[0].line!.note_id));
});

Deno.test("a line belongs to its scene's photos (#456)", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const f = film(ex);
    const where = fsNoteScenes(ex.tripData, f.cut!);
    f.content!.scenes.forEach((s, i) => {
      if (!s.line || s.type === "note") return;
      assertEquals(where.get(s.line.note_id), i, `${name}: ${s.line.text}`);
    });
  }
});

Deno.test("no words twice in a film: lines and chapter titles", () => {
  for (const [name, make] of EXAMPLES) {
    const c = film(make()).content!;
    const words = [
      ...c.scenes.flatMap((s) => s.line ? [s.line.text] : []),
      ...c.chapters.flatMap((ch) => ch.title ? [ch.title] : []),
    ];
    words.forEach((w, i) =>
      words.slice(i + 1).forEach((o) =>
        assert(!sameLine(w, o), `${name}: "${w}" twice`)
      )
    );
  }
});

Deno.test("hero counter: its chapter of the film's chapters", () => {
  const c = film(skiWeek()).content!;
  const hero = c.scenes.find((s) => s.type === "hero")!;
  assertEquals(hero.counter, `0${hero.chapter! + 1} / 0${c.chapters.length}`);
});

Deno.test("the Journal day is the truth (#468): a photo stays on its day", () => {
  const ex = skiWeek();
  // s4 (day 1, 11:54) re-dated to day 2 in the Journal; its time unchanged.
  const data: TripData = {
    ...ex.tripData,
    photos: ex.tripData.photos.map((p) =>
      p.id === "s4" ? { ...p, day_date: "2027-02-09" } : p
    ),
  };
  const base = buildFsBase(data, { heroScores: ex.heroScores });
  assertEquals(base.byId.get("s4")!.day, 2);
  assertEquals(base.byId.get("s4")!.dayKey, "2027-02-09");
});

Deno.test("director picks: kept by id; a pick off its list or a free title that names nothing take code's", () => {
  const ex = skiWeek();
  const code = film(ex);
  const lineSlot = code.report.find((r) => r.slot.endsWith(".line"))!;
  const second = lineSlot.candidates[1] ?? lineSlot.candidates[0];
  const title = code.report.find((r) => r.slot === "ch1.title")!;
  const picks = {
    note: { ids: ["note/n:made-up"], free_title: null },
    [lineSlot.slot]: {
      ids: [scopedId(lineSlot.slot, second.id)],
      free_title: null,
    },
    [title.slot]: { ids: [], free_title: "Volcano summit" },
  };
  const f = firstSnowFilm(ex.tripData, picks, {
    heroScores: ex.heroScores,
    bpm: ex.bpm,
  });
  const note = f.report.find((r) => r.slot === "note")!;
  assertEquals(note.source, "code");
  assertStringIncludes(note.reason, "not in this slot's list");
  const t = f.report.find((r) => r.slot === "ch1.title")!;
  assert(t.source !== "director");
  assertStringIncludes(t.reason, "Volcano summit");
  assertEquals(f.content!.source, "director");
});

Deno.test("the note page follows the director's note pick: its photo stands alone", () => {
  const ex = norway();
  const options = { heroScores: ex.heroScores, bpm: ex.bpm };
  const code = firstSnowFilm(ex.tripData, null, options);
  const slot = code.slots.find((s) => s.slot === "note")!;
  // Ålesund's 418 steps, written on n19.
  const steps = slot.candidates.find((c) => c.text.includes("418 steps"))!;
  const f = firstSnowFilm(ex.tripData, {
    note: { ids: [scopedId("note", steps.id)], free_title: null },
  }, options);
  const page = f.content!.scenes.find((s) => s.type === "note")!;
  assertEquals(page.photo_ids, ["n19"]);
  assertEquals(page.line?.text, steps.text);
  for (const c of f.checks) assert(c.ok, `${c.rule} ${c.note ?? ""}`);
});

Deno.test("labels follow the notes' language; quests: timed first, at most 8", () => {
  const ex = skiWeek();
  assertEquals(film(ex).content!.language, "en");
  const ru: TripData = {
    ...ex.tripData,
    notes: ex.tripData.notes.map((n) => ({
      ...n,
      content: "Снег до самого моря, и мы смеялись весь день",
    })),
  };
  assertEquals(
    firstSnowFilm(ru, null, { bpm: ex.bpm }).content!.language,
    "ru",
  );
  const quests = film(ex).content!.quests;
  assertEquals(quests.map((q) => q.time), ["10:40", "12:20", "15:10", null]);
  assertEquals(quests[3].text, "Ski at sunrise");
  const many: TripData = {
    ...ex.tripData,
    quests: Array.from({ length: 12 }, (_, i) => ({
      title: `Quest ${i + 1}`,
      day_date: "2027-02-08",
      time: null,
      completed_at: null,
    })),
  };
  const c = firstSnowFilm(many, null, { bpm: ex.bpm }).content!;
  assertEquals(c.quests.length, FS_MAX_QUESTS);
  assertEquals(c.scenes[1].type, "list");
  assertEquals(c.scenes[1].beats, 3 + 1.5 * FS_MAX_QUESTS);
});

Deno.test("code alone (no picks) plays a valid film for every example", () => {
  for (const [name, make] of EXAMPLES) {
    const ex = make();
    const f = firstSnowFilm(ex.tripData, null, {
      heroScores: ex.heroScores,
      bpm: ex.bpm,
    });
    assertEquals(f.content!.source, "code", name);
    for (const c of f.checks) assert(c.ok, `${name}: ${c.rule}`);
  }
});

Deno.test("no film photo: no content", () => {
  const ex = birthday();
  const f = firstSnowFilm({ ...ex.tripData, photos: [], notes: [] }, null);
  assertEquals(f.content, null);
});

// Seeded random winter memories: 15–60 photos over 1–12 days, 0–8 notes,
// 0–3 places. Every rule check holds.
function randomMemory(seed: number): FsExample {
  let a = seed >>> 0;
  const r = () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const days = 1 + Math.floor(r() * 12);
  const count = 15 + Math.floor(r() * 46);
  const places = ["Levi", "Ivalo", "Inari"].slice(0, Math.floor(r() * 4));
  const start = "2027-01-10";
  const photos: TripData["photos"] = [];
  const heroScores: Record<string, number> = {};
  for (let i = 0; i < count; i++) {
    const day = Math.floor(r() * days);
    const minute = 8 * 60 + Math.floor(r() * 15 * 60);
    const date = new Date(Date.parse(`${start}T00:00:00Z`) + day * 86_400_000);
    const at = new Date(date.getTime() + minute * 60_000).toISOString();
    const id = `r${seed}-${i}`;
    heroScores[id] = 1 + r() * 4;
    photos.push({
      id,
      day_date: date.toISOString().slice(0, 10),
      taken_at: at,
      created_at: at,
      storage_path: `u/${id}.jpg`,
      caption: r() < 0.3 ? `Caption ${i}` : null,
      use_in_wrap_up: null,
      place_text: places.length
        ? places[Math.min(places.length - 1, Math.floor(day / 4))]
        : null,
      utc_offset_minutes: 0,
    });
  }
  const notes: TripData["notes"] = Array.from(
    { length: Math.floor(r() * 9) },
    (_, i) => {
      const p = photos[Math.floor(r() * photos.length)];
      return {
        id: `rn${seed}-${i}`,
        day_date: p.day_date!,
        content: `We walked to the frozen lake number ${i} and laughed.`,
        taken_at: p.taken_at,
        photo_id: r() < 0.6 ? p.id : null,
        utc_offset_minutes: 0,
      };
    },
  );
  const quests = Array.from({ length: Math.floor(r() * 5) }, (_, i) => ({
    title: `Quest ${i}`,
    day_date: start,
    time: null,
    completed_at: null,
  }));
  return {
    bpm: 92,
    heroScores,
    strongestNoteId: null,
    tripData: {
      trip: {
        name: `Winter ${seed}`,
        destination: null,
        country_code: null,
        start_date: start,
        end_date: new Date(
          Date.parse(`${start}T00:00:00Z`) + (days - 1) * 86_400_000,
        )
          .toISOString().slice(0, 10),
        vibes: [],
        cover_image_path: null,
      },
      notes,
      photos,
      completedBonusTasks: [],
      starsEarned: 0,
      latestAchievement: null,
      quests,
      utc_offset_minutes: 0,
    },
  };
}

Deno.test("random winter memories: every rule check holds", () => {
  const failures: string[] = [];
  let lastResort = 0;
  for (let seed = 1; seed <= 200; seed++) {
    const ex = randomMemory(seed);
    const f = firstSnowFilm(ex.tripData, null, {
      heroScores: ex.heroScores,
      bpm: ex.bpm,
    });
    for (const c of f.checks) {
      if (c.ok) continue;
      // v2 motion (#544) makes a strip cost 2 + (n + 5) · step beats: a
      // dense 50–60 photo memory can no longer hold 70 % of its photos in
      // 75 s. The planner's documented last resort says so ("Coverage
      // below rule … film too long"); it must stay that, and rare.
      const flagged = c.rule.startsWith("At least 70 %") &&
        f.fallback !== null && f.fallback.photos_below_coverage > 0 &&
        (c.note ?? "").includes("film too long");
      if (flagged) lastResort++;
      else failures.push(`seed ${seed}: ${c.rule} ${c.note ?? ""}`);
    }
  }
  assertEquals(failures, []);
  assert(lastResort <= 6, `${lastResort} of 200 memories fall below coverage`);
});

// Every scene plays after its chapter's transition, with that chapter's
// photos only: [problems] lists what breaks it.
function chapterOrderProblems(f: ReturnType<typeof firstSnowFilm>): string[] {
  const out: string[] = [];
  const c = f.content!;
  const transitions = new Set(["snowday", "footprints"]);
  const shows = c.scenes.some((s) => transitions.has(s.type));
  let open = shows ? -1 : 0;
  c.scenes.forEach((s, i) => {
    if (transitions.has(s.type)) {
      open = s.chapter!;
      return;
    }
    if (!s.photo_ids.length || s.type === "finale") return;
    if (s.chapter !== open) {
      out.push(`${i} ${s.type}: chapter ${s.chapter}, open ${open}`);
    }
    const own = new Set(f.cut!.chapters[open]?.photos.map((p) => p.id) ?? []);
    for (const id of s.photo_ids) {
      if (!own.has(id)) {
        out.push(`${i} ${s.type}: ${id} not in chapter ${open}`);
      }
    }
  });
  return out;
}

Deno.test("a transition opens its chapter: no scene plays another chapter's photos", () => {
  for (const [name, make] of EXAMPLES) {
    assertEquals(chapterOrderProblems(film(make())), [], name);
  }
  const failures: string[] = [];
  for (let seed = 1; seed <= 200; seed++) {
    const ex = randomMemory(seed);
    const f = firstSnowFilm(ex.tripData, null, {
      heroScores: ex.heroScores,
      bpm: ex.bpm,
    });
    for (const p of chapterOrderProblems(f)) {
      failures.push(`seed ${seed}: ${p}`);
    }
  }
  assertEquals(failures, []);
});

Deno.test("no cut fits: the plan shortens a quest at a time, latest not-done first", () => {
  // Seed 59: 43 photos over several days and 3 quests — no cut fits 75 s,
  // one quest less does (v2 motion's longer strips, #544, moved this from
  // seed 74).
  const ex = randomMemory(59);
  const options = { heroScores: ex.heroScores, bpm: ex.bpm };
  const f = firstSnowFilm(ex.tripData, null, options);
  assertEquals(f.fallback, {
    quests_removed: 1,
    plan_dropped: false,
    photos_below_coverage: 0,
  });
  assertEquals(f.content!.quests.map((q) => q.text), ["Quest 0", "Quest 1"]);
  const list = f.content!.scenes.find((s) => s.type === "list")!;
  assertEquals(list.beats, 3 + 1.5 * 2);
  assert(f.trims.includes(`the plan's quest "Quest 2" gave way for length`));
  assert(f.seconds <= 75);
  // Done quests go last: with Quest 2 done, Quest 1 gives way.
  const done: TripData = {
    ...ex.tripData,
    quests: ex.tripData.quests!.map((q) =>
      q.title === "Quest 2" ? { ...q, completed_at: "2027-01-10T12:00:00Z" } : q
    ),
  };
  assertEquals(
    firstSnowFilm(done, null, options).content!.quests.map((q) => q.text),
    ["Quest 0", "Quest 2"],
  );
});

Deno.test("no cut fits even with one quest: the plan goes and says so", () => {
  // Seed 9: 54 photos over 3 days and 3 quests.
  const ex = randomMemory(9);
  const f = firstSnowFilm(ex.tripData, null, {
    heroScores: ex.heroScores,
    bpm: ex.bpm,
  });
  assertEquals(f.fallback, {
    quests_removed: 2,
    plan_dropped: true,
    photos_below_coverage: 0,
  });
  assertEquals(f.content!.quests, []);
  assert(!f.content!.scenes.some((s) => s.type === "list"));
  assert(f.trims.includes("the plan gave way for length (no cut fits)"));
  assert(f.seconds <= 75);
  assertEquals(f.runs.filter((r) => r.chosen).length, 1);
  // A film that fits has none.
  assertEquals(film(skiWeek()).fallback, null);
});

Deno.test("coverage below the rule shows in the check (last resort)", () => {
  const f = film(skiWeek());
  const scenes = f.cut!.scenes.map((s) => ({ ...s, beats: 1 }));
  // Photos off the scenes until 2 fewer than the rule's 25 of 35 play.
  const count = () => new Set(scenes.flatMap((s) => s.photos)).size;
  for (const s of scenes) {
    while (s.photos.length > 1 && count() > 23) s.photos = s.photos.slice(1);
  }
  assertEquals(count(), 23);
  const checks = fsChecks(scenes, f.base, 70, 0.652, {
    quests_removed: 0,
    plan_dropped: true,
    photos_below_coverage: 2,
  });
  const coverage = checks.find((c) => c.rule.startsWith("At least 70 %"))!;
  assertEquals(coverage.ok, false);
  assertEquals(coverage.note, "Coverage below rule: 23/25, film too long");
  // Without the last resort it reads as a count.
  const plain = fsChecks(scenes, f.base, 70, 0.652);
  assertEquals(
    plain.find((c) => c.rule.startsWith("At least 70 %"))!.note,
    "23 / 35",
  );
});

// Every photo scene's photo count within FS_CAP (#512): [problems] lists
// the ones outside.
function capProblems(f: ReturnType<typeof firstSnowFilm>): string[] {
  return f.content!.scenes.flatMap((s, i) => {
    const cap = FS_CAP[s.type];
    const n = s.photo_ids.length;
    return cap && (n < cap[0] || n > cap[1])
      ? [`${i} ${s.type}: ${n} photos (${cap[0]}–${cap[1]})`]
      : [];
  });
}

Deno.test("every scene's photo count is within its limits (#512)", () => {
  for (const [name, make] of [...EXAMPLES, ["lapland", lapland] as const]) {
    assertEquals(capProblems(film(make())), [], name);
  }
  const failures: string[] = [];
  for (let seed = 1; seed <= 200; seed++) {
    const ex = randomMemory(seed);
    const f = firstSnowFilm(ex.tripData, null, {
      heroScores: ex.heroScores,
      bpm: ex.bpm,
    });
    for (const p of capProblems(f)) failures.push(`seed ${seed}: ${p}`);
  }
  assertEquals(failures, []);
});

Deno.test("Lapland's shape: a warm evening, variety first, every photo (#512)", () => {
  const ex = lapland();
  const f = film(ex);
  const scenes = f.content!.scenes;
  // The 18:30 sauna (l8) and the 19:30 cabin (l9) are one warm evening.
  const warm = scenes.find((s) => s.type === "warm");
  assert(warm, scenes.map((s) => s.type).join(" "));
  assertEquals(warm.photo_ids, ["l8", "l9"]);
  // Variety first: a photo scene type repeats only once every type that
  // fits has been used (the report says "least used" for it). v2 motion
  // (#544) makes a strip cost 2 + (n + 5) · step beats, so Lapland's
  // 55.5 s now cuts day one as one 7-photo strip and a second warm
  // evening ends the film: every type that fits had played once.
  const photoTypes = scenes.filter((s) => FS_CAP[s.type] && s.type !== "note")
    .map((s) => s.type);
  for (const type of new Set(photoTypes)) {
    const times = photoTypes.filter((t) => t === type).length;
    if (times < 2) continue;
    const repeats = f.variety.filter((v) => v.startsWith(`${type} ·`));
    assert(
      repeats.some((v) => v.includes(`${type}: least used`)),
      `${type} twice without a reason: ${f.variety.join(" / ")}`,
    );
  }
  assertEquals(f.shown.photos, 17);
  for (const c of f.checks) assert(c.ok, `${c.rule} ${c.note ?? ""}`);
});

Deno.test("the note page writes the strongest line in full, never a clause (#512)", () => {
  const ex = lapland();
  const base = buildFsBase(ex.tripData, { heroScores: ex.heroScores });
  const slot = buildFsNoteSlot(ex.tripData, base)!;
  // Whole sentences or whole notes only.
  for (const c of slot.candidates) {
    const note = ex.tripData.notes.find((n) => n.id === c.note_id)!;
    const whole = [note.content.trim(), ...sentencesOf(note.content)];
    assert(whole.includes(c.text), c.text);
  }
  // The aurora sentence (86 characters) is there whole, and plays whole
  // with its reading time.
  const aurora =
    "The aurora came at ten and we lay in the snow watching it move, nobody saying a word.";
  assert(slot.candidates.some((c) => c.text === aurora));
  const f = film(ex);
  const page = f.content!.scenes.find((s) => s.type === "note")!;
  assertEquals(page.line?.text, aurora);
  const beat = 60 / ex.bpm;
  const reading = 0.8 + [...aurora].length / 12;
  assert(
    (page.beats - 1.6) * beat >= reading,
    `${page.beats} beats for ${reading.toFixed(1)} s`,
  );
});

Deno.test("chapter titles are names: no 'Snow look', no 'Lake until' (#512)", () => {
  for (const bad of ["Snow look", "Lake until", "Trees look", "Walk to"]) {
    assert(notAName(bad), bad);
  }
  for (const ok of ["Frozen lake", "Niagara Falls", "Husky team", "Lookout"]) {
    assertEquals(notAName(ok), false, ok);
  }
  const phrases = notePhrases(
    "Trees under the snow look like ghosts. We skied across the frozen lake until the light went blue.",
  ).map((p) => p.toLowerCase());
  assert(!phrases.includes("snow look"), phrases.join(" | "));
  assert(!phrases.some((p) => p.endsWith(" until")), phrases.join(" | "));
  const f = film(lapland());
  for (const sl of f.slots.filter((s) => s.kind === "title")) {
    for (const c of sl.candidates) {
      assertEquals(notAName(c.text), false, c.text);
    }
  }
});
