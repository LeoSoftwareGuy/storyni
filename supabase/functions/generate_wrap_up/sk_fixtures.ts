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

// Seeded random warm memories (#557), as First Snow's: 15–60 photos over
// 1–12 days, 0–8 notes, 0–3 places, 0–4 quests; about a quarter of the
// photos show water, some are from the evening, 30 % have a caption.
export function randomWarmMemory(seed: number): TripData {
  let a = seed >>> 0;
  const r = () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const days = 1 + Math.floor(r() * 12);
  const count = 15 + Math.floor(r() * 46);
  const places = ["Muscat", "Nizwa", "Sur"].slice(0, Math.floor(r() * 4));
  const start = Date.parse("2026-07-10T00:00:00Z");
  const photos = Array.from({ length: count }, (_, i) => {
    const day = Math.floor(r() * days);
    const minute = 8 * 60 + Math.floor(r() * 15 * 60);
    const date = new Date(start + day * 86_400_000).toISOString().slice(0, 10);
    const at = new Date(start + day * 86_400_000 + minute * 60_000)
      .toISOString();
    const place = places.length
      ? places[Math.min(places.length - 1, Math.floor(day / 4))]
      : null;
    return {
      id: `w${seed}-${i}`,
      day_date: date,
      storage_path: `w${seed}-${i}.jpg`,
      caption: r() < 0.3 ? `Caption ${i}` : null,
      lat: 23.6 + (place ? places.indexOf(place) * 0.5 : 0),
      lng: 58.5,
      place_text: place,
      taken_at: at,
      created_at: at,
      use_in_wrap_up: null,
      utc_offset_minutes: 0,
      summary: r() < 0.25 ? "people swimming in the sea" : "a street",
    };
  });
  const notes = Array.from({ length: Math.floor(r() * 9) }, (_, i) => {
    const p = photos[Math.floor(r() * photos.length)];
    return {
      id: `wn${seed}-${i}`,
      day_date: p.day_date,
      content:
        `We walked down to the warm sea number ${i} and laughed for hours.`,
      taken_at: p.taken_at,
      photo_id: r() < 0.6 ? p.id : null,
      utc_offset_minutes: 0,
    };
  });
  const end = new Date(start + (days - 1) * 86_400_000).toISOString()
    .slice(0, 10);
  return {
    trip: {
      name: `Warm trip ${seed}`,
      destination: "Muscat, Oman",
      country_code: "OM",
      start_date: "2026-07-10",
      end_date: end,
      vibes: [],
      cover_image_path: null,
      time_zone: "UTC",
    },
    notes,
    photos,
    quests: Array.from({ length: Math.floor(r() * 5) }, (_, i) => ({
      id: `wq${seed}-${i}`,
      day_date: "2026-07-10",
      time: null,
      title: `Quest ${i}`,
      completed_at: null,
    })),
  } as unknown as TripData;
}
