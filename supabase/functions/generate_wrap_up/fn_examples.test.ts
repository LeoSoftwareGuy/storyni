import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { fnExamples } from "./fn_examples.ts";
import written from "./fn_examples.json" with { type: "json" };

// The app's copy (fn_examples_data.dart) is checked against this file by
// the app's own test.
Deno.test("fn_examples.json is up to date (deno run --allow-write write_fn_examples.ts)", () => {
  assertEquals(written, JSON.parse(JSON.stringify(fnExamples())));
});

Deno.test("every example has a film, and the spec's mix of sizes (#494)", () => {
  const ex = Object.fromEntries(fnExamples().map((e) => [e.name, e]));
  for (const e of Object.values(ex)) assertEquals(e.content !== null, true);
  assertEquals(ex.one_day.content!.groups.length, 1);
  assertEquals(ex.hike.content!.groups.length, 4);
  assertEquals(ex.roadtrip.content!.counts.days, 10);
  // The engine's example says 8 places; the server counts one stop per
  // day group (5). Open question for #494 — kept as the server has it.
  assertEquals(ex.roadtrip.content!.counts.places, 5);
  assertEquals(ex.roadtrip.photos.length, 60);
  assertEquals(ex.quiet.photos.length, 15);
  assertEquals(ex.quiet.content!.counts.notes, 0);
  assertEquals(ex.quiet.content!.quests.length, 0);
  assertEquals(ex.fishing.content!.counts.places, 1);
});
