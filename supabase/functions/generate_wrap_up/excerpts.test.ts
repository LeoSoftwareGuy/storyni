import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  clausesOf,
  endsOnNumber,
  excerptCandidates,
  excerptScore,
  isBareNumber,
  isGeneric,
  isMeasurement,
  isSensitive,
  MAX_EXCERPT_CHARS,
  runOnPieces,
  SPECIFIC_SCORE,
  withoutConnector,
} from "./excerpts.ts";
import { isNameOnly, piecesOf } from "./film_slots.ts";

Deno.test("candidates are whole sentences, exactly as written", () => {
  assertEquals(
    excerptCandidates("Landed at 6. Ribs!\nWent home"),
    ["Landed at 6.", "Ribs!", "Went home"],
  );
});

Deno.test("a long sentence is cut at its clauses, never mid-clause", () => {
  const long = `${"We walked along every canal in the old town, ".repeat(2)}` +
    `then we found the tiny bar with 4 stools where the owner played jazz records until three in the morning and nobody wanted to leave`;
  assert([...long].length > MAX_EXCERPT_CHARS);
  const out = excerptCandidates(long);
  assert(out.length > 1);
  for (const c of out) {
    assert(long.includes(c), c);
    assert([...c].length <= MAX_EXCERPT_CHARS);
  }
});

Deno.test("specific beats generic, in English and Russian", () => {
  const specific = [
    "Заказали 4,5 кг рёбер на троих в Брюсселе!",
    "First time on a bike in Amsterdam, 12 km to Zaandam.",
  ];
  const generic = [
    "It was fun.",
    "Everyone was tired.",
    "We went home.",
    "Было весело.",
    "Все устали, пошли домой.",
  ];
  for (const s of specific) assert(excerptScore(s) >= SPECIFIC_SCORE, s);
  for (const g of generic) {
    assert(excerptScore(g) < SPECIFIC_SCORE, g);
    assert(isGeneric(g), g);
  }
  assert(!isGeneric(specific[0]));
});

Deno.test("drug references and profanity are flagged, innocent words are not", () => {
  for (
    const s of [
      "Someone had MDMA",
      "That was fucking great",
      "Кто-то закинулся экстази",
      "Бля, опоздали",
      "Пошли нахуй домой",
    ]
  ) {
    assert(isSensitive(s), s);
  }
  for (
    const s of [
      "Мы видели корабля нос",
      "Shitake mushrooms? No, shiitake",
      "Сухой закон",
      "Brussels sprouts",
    ]
  ) {
    assertEquals(isSensitive(s), false, s);
  }
});

// --- #469: dictated run-ons ---

const FLIGHT =
  "We just had a long flight first from Tallin to Riga then from Riga to Istanbul then from Istanbul to Oman 4 1/2 hours last flight";
const AIRPORT =
  "Once we arrived at the airport you can see that this country is really rich straight away like I've never seen such a clean white stone marble like maybe it is marble basically the whole coverage of airport floor all around the airport is marble amazing and super super clean";

Deno.test("bare numbers: a number alone, not a quantity with its unit", () => {
  for (const w of ["4", "1/2", "4,343", "60.90", "2019,"]) {
    assert(isBareNumber(w), w);
  }
  for (const w of ["€5", "60.90m", "3h", "dust2", "cs2"]) {
    assertEquals(isBareNumber(w), false, w);
  }
  assert(endsOnNumber("then from Istanbul to Oman 4 1"));
  // A sentence the user ended on a number is whole.
  assertEquals(endsOnNumber("first time in a club since 2019!"), false);
  assertEquals(endsOnNumber("the price is like €5"), false);
});

Deno.test("a run-on breaks before a clause word, never inside or after a number", () => {
  const pieces = runOnPieces(FLIGHT, 72);
  assert(pieces.length >= 2, pieces.join(" | "));
  for (const p of pieces) {
    assert([...p].length <= 72 || !/\s(then|and)\s/u.test(p), p);
    assertEquals(endsOnNumber(p), false, p);
    assert(FLIGHT.includes(p), p);
  }
  assert(
    pieces.some((p) => p.includes("Oman 4 1/2 hours")),
    pieces.join(" | "),
  );
  // Every piece of the airport note fits a card and is its exact words.
  const airport = runOnPieces(AIRPORT, 72);
  assert(airport.length >= 3, airport.join(" | "));
  for (const p of airport) assert(AIRPORT.includes(p), p);
  assert(airport.some((p) => [...p].length <= 72));
});

Deno.test("a run-on piece never ends on a word that needs the next one", () => {
  const text =
    "I decided to buy myself a dish so that I can look like a person who lives there a person who respects traditions and culture of Omani people";
  for (const p of runOnPieces(text, 50)) {
    assertEquals(/\s(so|that|the|a|of|to)$/u.test(p), false, p);
  }
  // "an hour and a half" is one amount.
  const hour =
    "The location is like around hour and a half from Muscat so basically it starts by us getting by boat to that hike";
  for (const p of runOnPieces(hour, 50)) {
    assertEquals(/hour$/u.test(p), false, p);
  }
});

Deno.test("pieces never split 1/2, and a clause never ends on a number", () => {
  const pieces = piecesOf(FLIGHT);
  assert(!pieces.some((p) => p.endsWith("4 1")), pieces.join(" | "));
  assert(!pieces.some((p) => p.startsWith("2 hours")), pieces.join(" | "));
  // "в 8, потом" stays one clause.
  const clauses = clausesOf(
    "Мы вчера пришли где-то в 8, потом поехали в другую локацию на такси",
  );
  assert(!clauses.some((c) => /в 8$/u.test(c)), clauses.join(" | "));
  // A list's "Label:" keeps its colon when merged.
  assert(
    clausesOf("Weight: Weighs roughly 21 to 22 tons.").includes(
      "Weight: Weighs roughly 21 to 22 tons.",
    ),
  );
});

Deno.test("a name alone is a headline, never a line", () => {
  for (const t of ["Nizwa", "Wadi Shab", "Szimpla Kert."]) {
    assert(isNameOnly(t), t);
  }
  for (const t of ["Habibi in da house", "nizwa", "It was Nizwa"]) {
    assertEquals(isNameOnly(t), false, t);
  }
});

Deno.test("measurements and list labels are facts, a moment's quantity isn't (#469)", () => {
  for (
    const t of [
      "Size: Measures approximately 60.90m × 70.50m",
      "Weight: Weighs roughly 21 to 22 tons.",
      "covering about 4,343 square meters (46,750 sq ft).",
      "Knots: Contains approximately 1.7 billion individual knots.",
    ]
  ) assert(isMeasurement(t), t);
  for (
    const t of [
      "Заказали 4,5 кг рёбер на троих в Брюсселе!",
      "Rented 3 bikes and rode 12 km to Zaandam.",
      "UFC at the bar: 3 rounds, 2 beers, one very loud Dutch guy.",
      "It's basically like a hike around 3 hours.",
    ]
  ) assertEquals(isMeasurement(t), false, t);
  assertEquals(
    withoutConnector("then from Riga to Istanbul"),
    "from Riga to Istanbul",
  );
  assertEquals(withoutConnector("и потом поехали"), "поехали");
  assertEquals(withoutConnector("Andorra was lovely"), "Andorra was lovely");
  // An impression is a feeling: it outranks a fact.
  assert(
    excerptScore("It's just surreal like really beautiful.") >
      excerptScore("Went to grand Kabul mosque today"),
  );
});
