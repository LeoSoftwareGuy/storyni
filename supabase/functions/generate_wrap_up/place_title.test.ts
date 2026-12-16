import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { nameInTitle, placeTitlesFor } from "./film_slots.ts";
import type { TripData } from "./gather.ts";

type Photo = TripData["photos"][number];

// #564: a title nothing else fits takes the place, the day label small
// above it; the day label alone only without a place.
Deno.test("nameInTitle takes the name out of a short place phrase (#564)", () => {
  assertEquals(nameInTitle("На Куко Unreal"), "Куко Unreal");
  assertEquals(nameInTitle("At Paradiso"), "Paradiso");
  assertEquals(nameInTitle("Куко Unreal"), null); // already a name
  assertEquals(nameInTitle("на вечеринке"), null); // not a name
  assertEquals(nameInTitle("At the Old Town Square"), null); // too long
});

Deno.test("placeTitlesFor: the photos' place first, then names in candidates (#564)", () => {
  const p = (id: string, place: string | null) =>
    ({ id, place_text: place }) as unknown as Photo;
  const titles = placeTitlesFor([
    { photos: [p("a", "Kuko"), p("b", "Kuko"), p("c", "Dam")], days: [] },
    { photos: [p("d", null)], days: [] },
  ]);
  assertEquals(titles(0, ["На Куко Unreal"]), ["Kuko", "Dam", "Куко Unreal"]);
  assertEquals(titles(1, ["На Куко Unreal"]), ["Куко Unreal"]);
  assertEquals(titles(1, []), []);
});
