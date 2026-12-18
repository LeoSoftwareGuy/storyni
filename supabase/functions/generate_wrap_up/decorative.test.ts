import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { decorativePhotos } from "./decorative.ts";
import type { TripData } from "./gather.ts";

type Photo = TripData["photos"][number];

// [shown] per photo: false = "Don't show" (#577).
function photos(shown: boolean[]): Photo[] {
  return shown.map((use, k) => ({
    id: `p${k}`,
    day_date: "2026-06-01",
    taken_at: `2026-06-01T${String(k % 24).padStart(2, "0")}:${
      String(Math.floor(k / 24)).padStart(2, "0")
    }:00Z`,
    created_at: "2026-06-01T23:59:00Z",
    storage_path: `u/t/p${k}.jpg`,
    caption: null,
    use_in_wrap_up: use,
  }));
}

const ids = (list: Photo[]) => list.map((p) => p.id);

Deno.test("decorativePhotos: every shown photo, in order; left-out never", () => {
  const all = photos([true, true, false, true]);
  assertEquals(ids(decorativePhotos(all, 100)), ["p0", "p1", "p3"]);
});

Deno.test("decorativePhotos: capped at max, spread, chronological", () => {
  const all = photos(Array(50).fill(true));
  const picked = decorativePhotos(all, 10);
  assertEquals(picked.length, 10);
  const times = picked.map((p) => p.taken_at!);
  assertEquals([...times].sort(), times);
  // Spread over the memory, not just its first photos.
  assertEquals(ids(picked).some((id) => Number(id.slice(1)) >= 40), true);
});
