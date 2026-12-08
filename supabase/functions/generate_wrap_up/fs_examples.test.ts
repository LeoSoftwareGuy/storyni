import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { fsExamples } from "./fs_examples.ts";
import written from "./fs_examples.json" with { type: "json" };

// The app's copy (fs_examples_data.dart) is checked against this file by
// the app's own test.
Deno.test("fs_examples.json is up to date (deno run --allow-read --allow-write write_fs_examples.ts)", () => {
  assertEquals(written, JSON.parse(JSON.stringify(fsExamples())));
});

Deno.test("every First Snow example has a film at the spec's length (#508)", () => {
  const spec: Record<string, number> = {
    birthday: 55.0,
    ski: 74.7,
    norway: 74.1,
    fifteen_five: 53.8,
  };
  for (const e of fsExamples()) {
    assertEquals(e.content !== null, true);
    const s = e.content!.seconds;
    assertEquals(Math.abs(s - spec[e.name]) <= 2, true, `${e.name}: ${s}`);
  }
});
