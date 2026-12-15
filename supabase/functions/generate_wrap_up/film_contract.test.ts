// The film contract (#561): every template's planner, on the same
// memories — Oman ("Arabic retreat"), ADE, Budapest, Lapland, every
// spec's examples and 200 random memories — keeps the shared rules of
// film_contract.ts: the trip's days in order, one day page a chapter,
// no scene or carried photo or word from another chapter's days, no
// text twice in a scene, ≤ 75 s, coverage, variety and reveals.
//
// KNOWN lists the rules a template still breaks, each with its follow-up
// (#561's report): a new failure fails this test, and so does a known
// one that no longer happens (remove it from the list).

import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  CONTRACT_TEMPLATES,
  type ContractTemplate,
  runContract,
  type Violation,
} from "./film_contract.ts";
import {
  namedMemories,
  oman,
  randomMemories,
} from "./film_contract_fixtures.ts";

const KNOWN: Record<ContractTemplate, Record<string, string>> = {
  sky_story: {
    "coverage":
      "#561 question: pages hold 5 photos, 5 pages; the mosaic's 36 px tiles don't count",
  },
  golden_vows: {
    "coverage": "#561 question: the heart's small cells don't count",
  },
  neon_night: {
    "coverage":
      "#561 report: 7 memories of 54–62 photos can't show 70 % within 75 s",
    "no scene type twice in a row":
      "#561 report: a 2-photo day's card is too small for a moment (31 memories)",
  },
  field_notes: {},
  first_snow: {
    "coverage":
      "#561 report: Oman and random winter 31 can't show 70 % within 75 s at any tempo",
  },
  sunkissed: {},
};

const memories = [...namedMemories(), ...randomMemories()];

for (const template of CONTRACT_TEMPLATES) {
  Deno.test(`film contract: ${template}`, () => {
    const all: Violation[] = [];
    let films = 0;
    for (const m of memories) {
      const { film, violations } = runContract(template, m);
      if (film) films++;
      all.push(...violations);
    }
    assert(films >= memories.length / 2, `${template}: only ${films} films`);
    const known = KNOWN[template];
    const fresh = all.filter((v) => !(v.rule in known));
    assertEquals(
      fresh.slice(0, 12).map((v) => `${v.memory}: ${v.rule}: ${v.detail}`),
      [],
      `${fresh.length} new violations`,
    );
    const fixed = Object.keys(known).filter((rule) =>
      !all.some((v) => v.rule === rule)
    );
    assertEquals(fixed, [], "known failures that no longer happen");
  });
}

// #562: Sunkissed on Oman's structure (8 days, notes on days 1–7) follows
// the trip: the days in order, one day page a chapter, no scene, carried
// photo or word from another chapter.
Deno.test("Sunkissed on Oman: chapters in day order, one day page each, nothing crosses chapters (#562)", () => {
  const input = oman();
  const { film, violations } = runContract("sunkissed", input);
  assert(film);
  assertEquals(
    film.chapters.map((c) => c.days),
    [[1, 2], [3], [4], [5, 6], [7, 8]],
    "Sky Story's split",
  );
  const rules = [
    "day labels never go backwards",
    "each chapter has exactly one day page",
    "every day with photos is in a chapter",
    "no scene mixes chapters",
    "no carry crosses chapters",
    "every word comes from its scene's own days",
    "no text twice in one scene",
  ];
  assertEquals(
    violations.filter((v) => rules.includes(v.rule)).map((v) =>
      `${v.rule}: ${v.detail}`
    ),
    [],
  );
  // Each chapter opens with its day page, then its own scenes.
  film.chapters.forEach((_, i) => {
    const mine = film.scenes.filter((s) => s.chapter === i);
    assert(mine[0]?.dayPage, `chapter ${i + 1} opens with its day page`);
  });
});
