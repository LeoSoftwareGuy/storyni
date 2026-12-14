import { assert, assertEquals } from "jsr:@std/assert@1";
import { sunkissedFilm } from "./sk_film.ts";
import { memory, randomWarmMemory } from "./sk_fixtures.ts";
import stored from "./sk_examples.json" with { type: "json" };
import { skExamples } from "./write_sk_examples.ts";
import { formatSkDates } from "./sk_film.ts";
import { finaleCount, SK_BPM, SK_MAX_SECONDS } from "./sk_skeleton.ts";
import {
  arabicFilmMemory,
  arabicHeroScores,
  arabicSummaries,
} from "./arabic_retreat.ts";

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
  // Weak shots go first (#557: 0.7 s beats hold fewer photos than there
  // are weak ones here, so every weak one goes, then the fewest strong).
  if (unshown.length <= weak.size) {
    for (const id of unshown) {
      assert(weak.has(id), `${id} left out but not weak`);
    }
  } else {
    for (const id of weak) assert(!shown.has(id), `weak ${id} shown`);
  }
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

Deno.test("sk_examples.json is the planner's current cut (regenerate with write_sk_examples.ts)", () => {
  assertEquals(stored, JSON.parse(JSON.stringify(skExamples())));
});

// #557: every scene type once, except the day pages (day, route) and up
// to two note pages, at least 3 scenes apart — the reference films, 30 and
// 60 photos, and the Oman memory.
function assertNoRepeats(types: readonly string[], name: string) {
  const counts = new Map<string, number>();
  for (const t of types) counts.set(t, (counts.get(t) ?? 0) + 1);
  for (const [t, k] of counts) {
    if (t === "day" || t === "route") continue;
    assert(k <= (t === "note" ? 2 : 1), `${name}: ${t} ×${k}`);
  }
  const notes = types.flatMap((t, i) => t === "note" ? [i] : []);
  if (notes.length === 2) {
    assert(notes[1] - notes[0] - 1 >= 3, `${name}: note pages too close`);
  }
}

for (const n of [5, 12, 18, 25, 30, 40, 60]) {
  Deno.test(`${n} photos: no scene type repeats but the day pages (#557)`, () => {
    for (const places of [0, 3]) {
      const film = sunkissedFilm(
        memory(n, {
          note: "We swam all afternoon and it was perfect.",
          quests: 3,
          places,
        }),
      );
      const types = film.content!.scenes.map((s) => s.type);
      assertNoRepeats(types, `${n}/${places}`);
      assert(film.seconds <= SK_MAX_SECONDS + 1e-9, `${n}: ${film.seconds}`);
    }
  });
}

// Two notes on different days: a long memory's film may play two note
// pages; every photo scene line is from a note of one of its photos' days.
// A Journal day's number in [m] (day 1 = its start date).
function noteDayNumber(
  m: { trip: { start_date: string | null } },
  day: string,
) {
  return Math.round(
    (Date.parse(`${day}T00:00:00Z`) -
      Date.parse(`${m.trip.start_date!}T00:00:00Z`)) / 86_400_000,
  ) + 1;
}

function twoNoteMemory(n: number) {
  const m = memory(n, { quests: 0 });
  m.notes = [
    {
      id: "n1",
      day_date: "2026-07-11",
      content:
        "We swam all afternoon and it was perfect. The water was warmer than the pool at home.",
      photo_id: null,
      taken_at: "2026-07-11T12:00:00Z",
    },
    {
      id: "n2",
      day_date: "2026-07-12",
      content:
        "Lunch at the harbour lasted three hours. We found a tiny bakery behind the church.",
      photo_id: null,
      taken_at: "2026-07-12T12:00:00Z",
    },
    {
      id: "n3",
      day_date: "2026-07-13",
      content:
        "The last sunset from the terrace was the best one. Nobody wanted to pack.",
      photo_id: null,
      taken_at: "2026-07-13T12:00:00Z",
    },
  ];
  return m;
}

Deno.test("note pages: up to two, 3+ scenes apart, from different notes (#557)", () => {
  const film = sunkissedFilm(twoNoteMemory(18));
  const sc = film.content!.scenes;
  const pages = sc.filter((s) => s.type === "note");
  assertEquals(pages.length, 2);
  assert(pages[0].note && pages[1].note);
  assert(pages[0].note.note_id !== pages[1].note.note_id);
  assertEquals(film.content!.note, pages[0].note);
  assertNoRepeats(sc.map((s) => s.type), "two notes");
});

for (const n of [12, 18, 30]) {
  Deno.test(`${n} photos: scene lines belong to their photos' days, each once (#557)`, () => {
    const m = twoNoteMemory(n);
    const film = sunkissedFilm(m);
    const c = film.content!;
    const dayOf = new Map(m.photos.map((p) => [p.id, p.day_date]));
    const noteDay = new Map(m.notes.map((x) => [x.id!, x.day_date]));
    const seen = new Set<string>();
    let lines = 0;
    for (const s of c.scenes) {
      // A day page's opener lines are its days' notes' (#557, part 2).
      for (const l of s.lines) {
        assert(["day", "route"].includes(s.type));
        assert(
          s.days.some((d) => noteDayNumber(m, noteDay.get(l.note_id)!) === d),
          `${s.type}: "${l.text}" is from another day`,
        );
        lines++;
      }
      // A print's caption from a note is that photo's day's (#557).
      for (const [id, w] of Object.entries(s.captions)) {
        if (!w.note_id) continue;
        assert(["hero", "pair"].includes(s.type));
        assertEquals(noteDay.get(w.note_id), dayOf.get(id));
        lines++;
      }
      for (
        const w of [
          s.line,
          s.note,
          ...s.lines,
          ...Object.values(s.captions).filter((w) => w.note_id),
        ]
      ) {
        if (!w) continue;
        assert(!seen.has(w.text), `"${w.text}" twice`);
        seen.add(w.text);
      }
      if (!s.line) continue;
      lines++;
      assert(
        ["hero", "pair", "water", "night", "rack"].includes(s.type),
        `${s.type} wrote a line`,
      );
      const days = new Set(s.photo_ids.map((id) => dayOf.get(id)));
      assert(
        days.has(noteDay.get(s.line.note_id)),
        `${s.type}: "${s.line.text}" is from another day`,
      );
      assert([...s.line.text].length <= 56);
    }
    assert(lines >= 2, `${n}: only ${lines} scene lines`);
  });
}

Deno.test("Oman (Arabic retreat): ≤ 75 s, 70 % shown, many note lines, no repeats (#557)", () => {
  const film = sunkissedFilm(arabicFilmMemory(), {
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  });
  const c = film.content!;
  assert(film.seconds <= SK_MAX_SECONDS + 1e-9);
  assert(film.shown.photos >= Math.ceil(c.counts.photos * 0.7));
  assertNoRepeats(c.scenes.map((s) => s.type), "oman");
  // Every day page opens its chapter with a title from the notes, and
  // the film shows at least as many note lines as Sky Story did (#557,
  // part 2: 7 before, Sky Story about 11).
  for (const s of c.scenes) {
    if (s.type !== "day" && s.type !== "route") continue;
    assert(s.title?.note_id, `${s.type} days ${s.days}: no title from notes`);
  }
  assert(film.note_words >= 11, `${film.note_words} note lines`);
  for (const s of c.scenes) {
    if (s.type === "water") assert(s.photo_ids.length <= 4);
    if (s.type === "night") assert(s.photo_ids.length <= 3);
  }
});

// #557: 200 random warm memories at 86 bpm keep every rule — coverage, the
// 42–75 s length, no repeats, carries, reveals — so Sunkissed needs no
// adaptive tempo (First Snow does). "Photo bands alternate" is a soft
// preference, broken as often at 100 bpm, and left out as above.
Deno.test("random warm memories: every rule holds at 86 bpm (#557)", () => {
  assertEquals(SK_BPM, 86);
  const failures: string[] = [];
  for (let seed = 1; seed <= 200; seed++) {
    const film = sunkissedFilm(randomWarmMemory(seed));
    assert(film.content, `seed ${seed}`);
    assertEquals(film.content.bpm, SK_BPM);
    for (const c of film.checks) {
      if (c.rule.startsWith("photo bands")) continue;
      if (!c.ok) failures.push(`seed ${seed}: ${c.rule} ${c.note ?? ""}`);
    }
    assertNoRepeats(film.content.scenes.map((s) => s.type), `seed ${seed}`);
  }
  console.log("Sunkissed tempo spread (200 random memories): 86 bpm 200");
  assertEquals(failures, []);
});

// #557, part 2: the director picks by id from each slot's own list; a pick
// that names another slot's id, or repeats words, takes code's top.
Deno.test("Sunkissed picks: re-applied by id; another slot's id falls back (#557)", () => {
  const options = {
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  };
  const code = sunkissedFilm(arabicFilmMemory(), options);
  assertEquals(code.content!.source, "code");
  const slot = code.slots.find((s) =>
    s.kind === "title" && s.candidates.length > 1
  )!;
  const other = code.slots.find((s) => s.slot !== slot.slot)!;
  const second = slot.candidates[1];
  const picked = sunkissedFilm(arabicFilmMemory(), {
    ...options,
    picks: {
      [slot.slot]: { ids: [`${slot.slot}/${second.id}`], free_title: null },
      [other.slot]: {
        ids: [`${slot.slot}/${slot.candidates[0].id}`],
        free_title: null,
      },
    },
  });
  assertEquals(picked.content!.source, "director");
  assertEquals(picked.content!.scenes[slot.scene].title?.text, second.text);
  const r = picked.report.find((x) => x.slot === other.slot)!;
  assertEquals(r.source, "code");
  // No words twice anywhere in the film.
  const texts = picked.report.filter((x) => x.text).map((x) => x.text!);
  assertEquals(new Set(texts).size, texts.length);
});

// #559: a page's only line may run to 56 characters, read from its earlier
// start; a page that takes one shows no second line. Oman's second Day 3
// page (4.2 s) gets a line this way.
Deno.test("an opener's only line: up to 56 characters, no second line (#559)", () => {
  const film = sunkissedFilm(arabicFilmMemory(), {
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  });
  const pages = film.content!.scenes.filter((s) =>
    s.type === "day" || s.type === "route"
  );
  for (const s of pages) {
    assert(s.lines.length >= 1, `days ${s.days}: no line`);
    for (const l of s.lines) {
      assert([...l.text].length <= (s.lines.length === 1 ? 56 : 44), l.text);
    }
  }
  for (const r of film.report) {
    if (!r.slot.endsWith(".line2") || r.text) continue;
    const first = film.report.find((x) =>
      x.slot === r.slot.replace("line2", "line1")
    );
    assert(first, r.slot);
  }
});

Deno.test("every picked word says who picked it (#559)", () => {
  const options = {
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  };
  const code = sunkissedFilm(arabicFilmMemory(), options);
  const slot = code.slots.find((s) => s.kind === "title")!;
  const film = sunkissedFilm(arabicFilmMemory(), {
    ...options,
    picks: {
      [slot.slot]: {
        ids: [`${slot.slot}/${slot.candidates[0].id}`],
        free_title: null,
      },
    },
  });
  for (const s of film.content!.scenes) {
    const words = [
      s.title,
      s.note,
      s.line,
      ...s.lines,
      ...Object.values(s.captions),
    ].filter((w) => w);
    for (const w of words) assert(w!.by === "director" || w!.by === "code");
  }
  assertEquals(film.content!.scenes[slot.scene].title?.by, "director");
  const other = film.content!.scenes.find((s, i) =>
    i !== slot.scene && s.title
  );
  assertEquals(other?.title?.by, "code");
});
