// Variety first (#503): the shared chooser, and Sky Story's page layouts.
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { pickVaried } from "./scene_variety.ts";
import { skyLayouts } from "./sky_film.ts";

Deno.test("pickVaried: the least used fitting type; a tie to the preference", () => {
  assertEquals(pickVaried(["a", "b", "c"], []).type, "a");
  assertEquals(pickVaried(["a", "b", "c"], ["a"]).type, "b");
  assertEquals(pickVaried(["a", "b"], ["a", "c"]).type, "b");
  const shown: string[] = [];
  for (let i = 0; i < 6; i++) {
    shown.push(pickVaried(["a", "b", "c"], shown).type);
  }
  assertEquals(shown, ["a", "b", "c", "a", "b", "c"]);
});

Deno.test("pickVaried: never the scene before while another fits; says why", () => {
  const p = pickVaried(["a", "b"], ["b", "b", "a"], "a");
  assertEquals(p.type, "b");
  assertEquals(p.why, "fits a/b (used: a 1, b 2) → b: not a twice in a row");
  assertEquals(pickVaried(["a"], ["a"], "a").type, "a");
  assertEquals(pickVaried(["c"], []).why, "only c fits");
});

Deno.test("Sky Story: pages between take each fitting layout before repeating, as the app (#503)", () => {
  assertEquals(skyLayouts([3, 4, 3]), ["fan", "taped", "flyOut"]);
  // Page 2 can't be taped (1 photo besides its hero); page 3 takes it.
  assertEquals(skyLayouts([3, 1, 3, 3, 0]), [
    "fan",
    "fan",
    "taped",
    "fan",
    "flyOut",
  ]);
  assertEquals(skyLayouts([2]), ["fan"]);
});
