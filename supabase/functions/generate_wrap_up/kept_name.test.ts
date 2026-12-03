import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withMemoryName } from "./kept_name.ts";

Deno.test("withMemoryName puts the current name in every film's title (#484)", () => {
  const content = {
    keepsake: { title_line1: "Old", title_line2: "Name", closing_quote: "q" },
    sky: { title: "Old Name", pages: [1] },
    neon_night: { title: "Old Name", headline: "Kuko Unreal" },
    golden_vows: { names: "Old Name", occasion: "wedding" },
    moments: [],
  };

  const out = withMemoryName(content, "  Arabic retreat  ") as typeof content;

  assertEquals(out.keepsake, {
    title_line1: "Arabic",
    title_line2: "retreat",
    closing_quote: "q",
  });
  assertEquals(out.sky, { title: "Arabic retreat", pages: [1] });
  // The director's words stay: only the title changes.
  assertEquals(out.neon_night, {
    title: "Arabic retreat",
    headline: "Kuko Unreal",
  });
  assertEquals(out.golden_vows, {
    names: "Arabic retreat",
    occasion: "wedding",
  });
  assertEquals(out.moments, []);
  // The stored content itself is never changed.
  assertEquals(content.sky.title, "Old Name");
});

Deno.test("withMemoryName leaves films without those fields as they are", () => {
  const content = { moments: [], neon_night: { chapters: [] } };
  assertEquals(withMemoryName(content, "New"), {
    moments: [],
    neon_night: { chapters: [] },
  });
});

Deno.test("withMemoryName ignores a blank or missing name", () => {
  const content = { sky: { title: "Kept" } };
  assertEquals(withMemoryName(content, "   "), content);
  assertEquals(withMemoryName(content, null), content);
  assertEquals(withMemoryName(null, "New"), null);
});
