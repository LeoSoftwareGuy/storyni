// The memories the film contract runs every template on (#561): the real
// exports (Oman's "Arabic retreat", ADE, Budapest), Lapland, the specs'
// examples of every template and 200 random memories (100 warm, 100
// winter). Test-only.

import type { ContractInput } from "./film_contract.ts";
import {
  arabicFilmMemory,
  arabicHeroScores,
  arabicSummaries,
} from "./arabic_retreat.ts";
import { adeFilmMemory } from "./ade_amsterdam.ts";
import {
  budapestFilmMemory,
  budapestHeroScores,
  budapestOrientations,
  budapestSummaries,
} from "./budapest_birthday.ts";
import {
  birthday,
  fifteenFiveDays,
  type FsExample,
  lapland,
  norway,
  randomWinterMemory,
  skiWeek,
} from "./fs_fixtures.ts";
import {
  fishing,
  type FnExample,
  hike,
  oneDay,
  quiet,
  roadtrip,
  thorofare,
  thorofareReal,
  thorofareWords,
} from "./fn_fixtures.ts";
import { gvHeroScores, gvMemory } from "./gv_fixtures.ts";
import { memory as warmMemory, randomWarmMemory } from "./sk_fixtures.ts";

export const CONTRACT_RANDOM = 100;

// The Day 6 note of "Arabic retreat", as dictated (#569).
export const OMAN_DAY_6_NOTE =
  "My friends invited me to their house where them they and their mom used to live it's absolutely astonishing. I've never seen as a person from Europe of course I've never seen anything like that. It's it's really nice.";

const fromFs = (name: string, ex: FsExample): ContractInput => ({
  name,
  tripData: ex.tripData,
  heroScores: ex.heroScores,
});

const fromFn = (name: string, ex: FnExample): ContractInput => ({
  name,
  tripData: ex.tripData,
  heroScores: ex.heroScores,
  orientations: ex.orientations,
});

export function oman(): ContractInput {
  return {
    name: "oman (Arabic retreat)",
    tripData: arabicFilmMemory(),
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  };
}

// The named memories, real and made up.
export function namedMemories(): ContractInput[] {
  const ade = adeFilmMemory();
  return [
    oman(),
    { name: "ade", tripData: ade.memory, heroScores: ade.heroScores },
    {
      name: "budapest",
      tripData: budapestFilmMemory(),
      heroScores: budapestHeroScores(),
      summaries: budapestSummaries(),
      orientations: budapestOrientations(),
    },
    fromFs("lapland", lapland()),
    fromFs("fs birthday", birthday()),
    fromFs("fs ski week", skiWeek()),
    fromFs("fs norway", norway()),
    fromFs("fs 15 photos 5 days", fifteenFiveDays()),
    fromFn("fn fishing", fishing()),
    fromFn("fn hike", hike()),
    fromFn("fn roadtrip", roadtrip()),
    fromFn("fn one day", oneDay()),
    fromFn("fn quiet", quiet()),
    fromFn("fn thorofare", thorofare()),
    fromFn("fn thorofare real", thorofareReal()),
    fromFn("fn thorofare words", thorofareWords()),
    { name: "gv memory", tripData: gvMemory(), heroScores: gvHeroScores() },
    {
      name: "gv wedding",
      tripData: gvMemory({ wedding: true }),
      heroScores: gvHeroScores(),
    },
    // The Oman Day 6 note (#569): its lines are "My friends invited me
    // to their house" and "I've never seen anything like that.", never
    // "It's it's really nice.".
    {
      name: "sk day 6 note",
      tripData: warmMemory(18, { note: OMAN_DAY_6_NOTE, quests: 2 }),
    },
    ...[5, 12, 18, 30].map((n) => ({
      name: `sk reference n${n}`,
      tripData: warmMemory(n, {
        note: "We swam all afternoon and it was perfect.",
        quests: 3,
        places: n >= 25 ? 3 : 0,
      }),
    })),
  ];
}

export function randomMemories(count = CONTRACT_RANDOM): ContractInput[] {
  return [
    ...Array.from({ length: count }, (_, s) => ({
      name: `random warm ${s}`,
      tripData: randomWarmMemory(s),
    })),
    ...Array.from({ length: count }, (_, s) => {
      const ex = randomWinterMemory(s);
      return {
        name: `random winter ${s}`,
        tripData: ex.tripData,
        heroScores: ex.heroScores,
      };
    }),
  ];
}
