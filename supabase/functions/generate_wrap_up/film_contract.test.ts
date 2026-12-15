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
    "no text twice in one scene":
      "#561 follow-up: a headline that is one of the page's lines",
    "coverage":
      "#561 question: at most 5 photos a page, the mosaic holds the rest",
  },
  golden_vows: {
    "no text twice in one scene":
      "#561 follow-up: a chapter title equal to its page line, a label to its note",
    "coverage": "#561 question: the heart holds every photo",
  },
  neon_night: {
    "no scene mixes chapters":
      "#561 question: the Note scene moves past its chapter (#473)",
    "every word comes from its scene's own days":
      "#561 question: the Note scene moves past its chapter (#473)",
    "no text twice in one scene":
      "#561 follow-up: a chapter title equal to its card line",
    "coverage": "#561 follow-up: random memories of 38–57 photos",
    "no scene type twice in a row":
      "#561 question: Neon's own rule is never 3 in a row (#473)",
  },
  field_notes: {
    "every word comes from its scene's own days":
      '#561 follow-up: Budapest\'s Day 4 "Travis Fimmel" note heads Day 3',
    "length ≤ 75 s": "#561 follow-up: random warm 43 runs 77.5 s",
  },
  first_snow: {
    "every word comes from its scene's own days":
      '#561 follow-up: Budapest\'s Day 4 "Travis Fimmel" note heads Day 3',
    "coverage": "#561 follow-up: Oman 38 / 62, random winter 31",
  },
  sunkissed: {
    "coverage":
      "#561 question: Sunkissed's 70 % counts the finale's ring (#557)",
  },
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
