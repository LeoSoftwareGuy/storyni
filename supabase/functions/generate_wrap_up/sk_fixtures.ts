// Made-up memories for Sunkissed's tests and examples (#551): [n] photos
// over three summer days in Tuscany, some of them showing water, the last
// ones from the evening.
import type { TripData } from "./gather.ts";

// A memory of [n] photos over [days] days with water and evening photos.
export function memory(
  n: number,
  opts: {
    water?: number;
    evening?: number;
    places?: number;
    note?: string;
    quests?: number;
  } = {},
): TripData {
  const water = opts.water ?? 4;
  const evening = opts.evening ?? 4;
  const photos = Array.from({ length: n }, (_, i) => {
    const day = 1 + Math.floor(i / Math.ceil(n / 3));
    const evenings = i >= n - evening;
    const hour = evenings ? 20 : 9 + (i % 8);
    const d = `2026-07-${String(10 + day).padStart(2, "0")}`;
    return {
      id: `p${String(i).padStart(2, "0")}`,
      day_date: d,
      storage_path: `p${i}.jpg`,
      caption: null,
      lat: 41 + (opts.places ? (i % opts.places) * 0.5 : 0),
      lng: 12,
      place_text: opts.places ? `Town ${i % opts.places}` : null,
      taken_at: `${d}T${String(hour).padStart(2, "0")}:${
        String(i % 60).padStart(2, "0")
      }:00Z`,
      created_at: `${d}T${String(hour).padStart(2, "0")}:00:00Z`,
      use_in_wrap_up: null,
      summary: i < water ? "people swimming in the sea" : "a street",
    };
  });
  return {
    trip: {
      name: "Sunny trip",
      destination: "Tuscany, Italy",
      country_code: "IT",
      start_date: "2026-07-11",
      end_date: "2026-07-13",
      vibes: [],
      cover_image_path: null,
      time_zone: "UTC",
    },
    notes: opts.note
      ? [{
        id: "n1",
        day_date: "2026-07-11",
        content: opts.note,
        photo_id: null,
        taken_at: "2026-07-11T12:00:00Z",
      }]
      : [],
    photos,
    quests: Array.from({ length: opts.quests ?? 0 }, (_, i) => ({
      id: `q${i}`,
      day_date: "2026-07-11",
      time: null,
      title: `Quest ${i}`,
      completed_at: null,
    })),
  } as unknown as TripData;
}
