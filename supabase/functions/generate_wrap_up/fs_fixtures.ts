// The design's example memories for First Snow (#508), rebuilt from
// engine.js `examples()` (docs/design/first-snow/) with its own seeded
// hash and generator, so the planner's port runs on the memories the spec
// measured (FIRST_SNOW_SPEC.md §6's stretch table and §7). Made up, not
// real data.
//
// What differs from the engine's input: no chapter titles (the user never
// writes one: titles are picked from their words, fs_slots.ts); a photo's
// quality is its hero score ((q × 4) + 1); notes are written on their
// photo, at its time; the strongest note is the director's `note` pick
// (strongestPicks), not a flag.

import type { TripData } from "./gather.ts";
import { noteLineId, scopedId, type SlotPicks } from "./film_slots.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

// engine.js `hash` and `rng`, exactly.
function hash(...args: unknown[]): number {
  let h = 2166136261 >>> 0;
  for (const a of args) {
    const s = String(a);
    for (let i = 0; i < s.length; i++) {
      h ^= s.charCodeAt(i);
      h = Math.imul(h, 16777619) >>> 0;
    }
    h ^= 0x2f;
    h = Math.imul(h, 16777619) >>> 0;
  }
  h ^= h >>> 15;
  h = Math.imul(h, 0x85ebca6b) >>> 0;
  h ^= h >>> 13;
  return h >>> 0;
}

function rng(seed: string) {
  let a = hash(seed);
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const hm = (s: string) => {
  const [h, m] = s.split(":").map(Number);
  return h * 60 + m;
};

export interface FsExample {
  tripData: TripData;
  heroScores: Record<string, number>;
  // The track the spec measured it at.
  bpm: number;
  // The note the spec marks strongest.
  strongestNoteId: string | null;
}

interface RawPhoto {
  id: string;
  // Minutes from the first day's midnight.
  t: number;
  day: number;
  q: number;
  caption?: string;
  place?: string;
}

interface RawNote {
  photo: string;
  text: string;
  strongest?: boolean;
}

function addDays(date: string, days: number): string {
  const d = new Date(`${date}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}

function build(
  id: string,
  meta: {
    name: string;
    user: string;
    start: string;
    end: string;
    destination?: string;
    bpm: number;
    quests?: { text: string; time?: string; done: boolean }[];
  },
  raw: RawPhoto[],
  rawNotes: RawNote[],
): FsExample {
  const heroScores: Record<string, number> = {};
  const startMs = Date.parse(`${meta.start}T00:00:00Z`);
  const at = (t: number) => new Date(startMs + t * 60_000).toISOString();
  const photos: Photo[] = raw.map((p) => {
    heroScores[p.id] = 1 + p.q * 4;
    return {
      id: p.id,
      day_date: addDays(meta.start, p.day - 1),
      taken_at: at(p.t),
      created_at: at(p.t),
      storage_path: `u/${id}/${p.id}.jpg`,
      caption: p.caption ?? null,
      use_in_wrap_up: null,
      place_text: p.place ?? null,
      lat: null,
      lng: null,
      utc_offset_minutes: 0,
      summary: "snow and people in winter coats",
    };
  });
  const byId = new Map(raw.map((p) => [p.id, p]));
  const notes: Note[] = rawNotes.map((n, i) => {
    const p = byId.get(n.photo)!;
    return {
      id: `${id}-note-${i + 1}`,
      day_date: addDays(meta.start, p.day - 1),
      content: n.text,
      created_at: at(p.t),
      taken_at: at(p.t),
      photo_id: n.photo,
      utc_offset_minutes: 0,
    };
  });
  const strongest = rawNotes.findIndex((n) => n.strongest);
  return {
    bpm: meta.bpm,
    heroScores,
    strongestNoteId: strongest >= 0 ? `${id}-note-${strongest + 1}` : null,
    tripData: {
      trip: {
        name: meta.name,
        destination: meta.destination ?? null,
        country_code: null,
        start_date: meta.start,
        end_date: meta.end,
        vibes: [],
        cover_image_path: null,
      },
      notes,
      photos,
      completedBonusTasks: [],
      starsEarned: 0,
      latestAchievement: null,
      quests: (meta.quests ?? []).map((q) => ({
        title: q.text,
        day_date: meta.start,
        time: q.time ? `${q.time}:00` : null,
        completed_at: q.done ? at(0) : null,
      })),
      username: meta.user,
      utc_offset_minutes: 0,
    },
  };
}

// A. Winter birthday at home — 1 day · 15 photos · 2 notes · 1 place · no
// quests (84 bpm, 55.0 s).
export function birthday(): FsExample {
  const ph: RawPhoto[] = [];
  let n = 0;
  const P = (time: string, q: number, caption?: string) =>
    ph.push({ id: `b${++n}`, t: hm(time), day: 1, q, caption, place: "Home" });
  P("13:10", .96, "Birthday girl");
  P("14:05", .7);
  P("14:12", .8, "Snowball ambush");
  P("14:20", .75, "Rex found the snow");
  P("14:31", .6);
  P("14:44", .7);
  P("15:40", .82, "Us, frozen");
  P("15:52", .78, "First sparkler");
  P("18:05", .7, "Cake table");
  P("18:09", .74);
  P("18:14", .6);
  P("20:30", .65);
  P("20:46", .7, "Tea refill #4");
  P("21:10", .66);
  P("22:40", .9);
  return build(
    "b",
    {
      name: "Mira turns 30",
      user: "Mira",
      start: "2027-01-16",
      end: "2027-01-16",
      bpm: 84,
    },
    ph,
    [
      {
        photo: "b15",
        text:
          "Thirty candles and every person I love squeezed into one small kitchen",
        strongest: true,
      },
      { photo: "b3", text: "Snowball fight before cake. Nobody won." },
    ],
  );
}

// B. Ski week — 5 days · 35 photos · 8 notes · 1 place · 4 quests (92 bpm,
// 74.7 s).
export function skiWeek(): FsExample {
  const ph: RawPhoto[] = [];
  let n = 0;
  const r = rng("ski");
  const D = (
    day: number,
    time: string,
    count: number,
    gap: number,
    caps: (string | null)[] = [],
  ) => {
    for (let i = 0; i < count; i++) {
      n++;
      ph.push({
        id: `s${n}`,
        t: (day - 1) * 1440 + hm(time) + i * gap,
        day,
        q: .55 + r() * .4,
        caption: caps[i] ?? undefined,
        place: "Levi",
      });
    }
  };
  D(1, "10:02", 1, 0, ["First chair"]);
  D(1, "11:30", 4, 12, [null, "Goggle tan"]);
  D(1, "16:10", 2, 4, ["Frozen mitten, again"]);
  D(2, "09:30", 3, 3, [null, "Whiteout"]);
  D(2, "13:00", 1, 0, ["Lost a pole here"]);
  D(2, "19:00", 2, 30, ["Hot chocolate rescue"]);
  D(3, "10:00", 4, 2);
  D(3, "12:00", 4, 12, ["Black run, done"]);
  D(4, "15:00", 3, 10, ["Sauna ladder"]);
  D(4, "20:00", 4, 18, [null, "Card night"]);
  D(5, "09:00", 1, 0);
  D(5, "11:00", 6, 7, ["Last lift up"]);
  ph.find((p) => p.id === "s1")!.q = .95;
  ph.find((p) => p.id === "s30")!.q = .92;
  return build(
    "s",
    {
      name: "Powder week",
      user: "Anna",
      start: "2027-02-08",
      end: "2027-02-12",
      destination: "Levi, Finland",
      bpm: 92,
      quests: [
        { text: "First black run", time: "12:20", done: true },
        { text: "Sauna + snow jump", time: "15:10", done: true },
        { text: "Ski at sunrise", done: false },
        { text: "Learn to carve", time: "10:40", done: true },
      ],
    },
    ph,
    [
      {
        photo: "s30",
        text:
          "Five days of falling over and laughing about it. Best week of the winter.",
        strongest: true,
      },
      { photo: "s3", text: "Первый спуск — и сразу в сугроб" },
      { photo: "s8", text: "Couldn't see my own skis. Kept going anyway." },
      { photo: "s12", text: "Горячий шоколад спас этот день" },
      { photo: "s16", text: "Legs shaking at the top, grinning at the bottom" },
      {
        photo: "s22",
        text:
          "Snow jump straight out of the sauna. Never again. Again tomorrow.",
      },
      { photo: "s24", text: "Карты, чай и никто не хочет спать" },
      { photo: "s33", text: "One more run. Then one more." },
    ],
  );
}

// C. Norway road trip — 8 days · 60 photos · 15 notes · 7 places (100 bpm,
// 74.1 s).
export function norway(): FsExample {
  const ph: RawPhoto[] = [];
  let n = 0;
  const r = rng("nor");
  const places = [
    "Oslo",
    "Lillehammer",
    "Ålesund",
    "Ålesund",
    "Trondheim",
    "Bodø",
    "Tromsø",
    "Alta",
  ];
  const plan: [string, number, number?][][] = [
    [["09:10", 1], ["13:00", 4, 9], ["18:30", 3, 20]],
    [["10:00", 3, 3], ["14:00", 5, 8]],
    [["08:40", 1], ["12:00", 6, 10]],
    [["11:00", 3, 5], ["19:30", 5, 12]],
    [["09:30", 5, 6], ["15:00", 3, 4]],
    [["10:30", 1], ["13:30", 6, 9]],
    [["09:00", 4, 3], ["17:30", 3, 20]],
    [["10:00", 2, 6], ["21:00", 4, 12], ["23:30", 1]],
  ];
  const caps: Record<number, string> = {
    2: "Ferry coffee",
    6: "Road closed. Snowball break.",
    9: "Fjord, finally",
    14: "Brunost tasting",
    19: "Ålesund rooftops",
    23: "Petrol station waffles",
    27: "Северное сияние? Почти.",
    31: "Hurtigruten wave",
    35: "Reindeer crossing",
    40: "Tromsø bridge at 2 pm, already dark",
    44: "Hotel window",
    49: "Мы доехали!",
    52: "Last fika",
    56: "Alta, -22",
  };
  plan.forEach((day, di) =>
    day.forEach(([time, count, gap = 0]) => {
      for (let i = 0; i < count; i++) {
        n++;
        ph.push({
          id: `n${n}`,
          t: di * 1440 + hm(time) + i * gap,
          day: di + 1,
          q: .5 + r() * .45,
          caption: caps[n],
          place: places[di],
        });
      }
    })
  );
  ph.find((p) => p.id === "n1")!.q = .95;
  ph.find((p) => p.id === "n16")!.q = .93;
  ph.find((p) => p.id === "n36")!.q = .9;
  const nt = [
    "Leaving Oslo in the dark at 9 am",
    "Дорога вдоль фьорда — я забыла дышать",
    "Ferry at dawn, coffee in paper cups",
    "Сорок минут ждали оленей. Олени не пришли.",
    "The car smells like wet wool and oranges",
    "Ålesund from the top of 418 steps",
    "Every tunnel came out somewhere whiter",
    "Trondheim: cathedral, rain, then snow",
    "Снег до самого моря",
    "Bodø ferry rocked so much we sang to stay calm",
    "Two hours of daylight and we used all of it",
    "Tromsø at 2 pm already looked like midnight",
    "Финиш. Руки не отогреваются, сердце — да.",
    "Alta: the last road on the map",
  ];
  const notePh = [
    "n1",
    "n9",
    "n2",
    "n13",
    "n6",
    "n19",
    "n22",
    "n29",
    "n33",
    "n31",
    "n38",
    "n40",
    "n57",
    "n56",
  ];
  const notes: RawNote[] = nt.map((text, i) => ({ photo: notePh[i], text }));
  notes.push({
    photo: "n36",
    text:
      "Eight days, one tiny car, and the whole country turned white around us",
    strongest: true,
  });
  return build(
    "n",
    {
      name: "Norway by road",
      user: "Lena",
      start: "2027-01-02",
      end: "2027-01-09",
      destination: "Norway",
      bpm: 100,
    },
    ph,
    notes,
  );
}

// 15 photos over 5 days at one place, 3 notes, no quests (92 bpm): the
// spec's "15 photos · 5 days" row (53.8 s), in a shape of our own.
export function fifteenFiveDays(): FsExample {
  const ph: RawPhoto[] = [];
  let n = 0;
  const r = rng("fifteen");
  const D = (
    day: number,
    time: string,
    count: number,
    gap: number,
    cap?: string,
  ) => {
    for (let i = 0; i < count; i++) {
      n++;
      ph.push({
        id: `f${n}`,
        t: (day - 1) * 1440 + hm(time) + i * gap,
        day,
        q: .5 + r() * .45,
        caption: i === 0 ? cap : undefined,
        place: "Rovaniemi",
      });
    }
  };
  D(1, "11:20", 1, 0, "Frozen river");
  D(1, "15:05", 2, 6);
  D(2, "10:40", 3, 9, "Husky team");
  D(3, "13:15", 1, 0);
  D(3, "19:30", 2, 25, "Sauna steam");
  D(4, "10:10", 4, 4);
  D(5, "12:00", 2, 40, "Last snowman");
  ph[0].q = .93;
  return build(
    "f",
    {
      name: "Lapland in five days",
      user: "Ilya",
      start: "2027-12-27",
      end: "2027-12-31",
      destination: "Rovaniemi, Finland",
      bpm: 92,
    },
    ph,
    [
      {
        photo: "f4",
        text: "The dogs screamed with joy the second we stopped.",
      },
      { photo: "f8", text: "Сауна, снег, сауна, снег — и так до полуночи" },
      {
        photo: "f1",
        text: "Minus twenty-eight and the river still moved under the ice",
        strongest: true,
      },
    ],
  );
}

// The director's `note` pick for [ex]'s strongest note: its longest line
// as a candidate (the whole note when it fits), as the spec's examples
// mark it.
export function strongestPicks(
  ex: FsExample,
  candidates: readonly { id: string; text: string; note_id: string | null }[],
): SlotPicks | null {
  if (!ex.strongestNoteId) return null;
  const own = candidates.filter((c) => c.note_id === ex.strongestNoteId)
    .sort((a, b) => b.text.length - a.text.length);
  if (!own.length) return null;
  return { note: { ids: [scopedId("note", own[0].id)], free_title: null } };
}

export { noteLineId };

// Lapland (#512): the shape of the real memory the first device review
// ran on — 17 photos over 4 days, a lone 18:30 sauna photo and a lone
// 19:30 cabin photo, five notes. Made up in its shape, not its words.
export function lapland(): FsExample {
  const ph: RawPhoto[] = [];
  let n = 0;
  const r = rng("lapland");
  const D = (
    day: number,
    time: string,
    count: number,
    gap: number,
    cap?: string,
  ) => {
    for (let i = 0; i < count; i++) {
      n++;
      ph.push({
        id: `l${n}`,
        t: (day - 1) * 1440 + hm(time) + i * gap,
        day,
        q: .5 + r() * .4,
        caption: i === 0 ? cap : undefined,
        place: "Rovaniemi",
      });
    }
  };
  D(1, "15:30", 1, 0);
  D(1, "16:40", 1, 0);
  D(2, "10:00", 4, 5, "Husky team");
  D(2, "13:30", 1, 0);
  D(2, "18:30", 1, 0, "Sauna");
  D(2, "19:30", 1, 0);
  D(3, "11:00", 2, 10);
  D(3, "14:00", 1, 0);
  D(3, "22:00", 2, 15);
  D(4, "10:00", 2, 20);
  D(4, "12:30", 1, 0);
  ph[1].q = .9;
  ph[11].q = .92;
  return build(
    "l",
    {
      name: "Lapland",
      user: "Ilya",
      start: "2027-01-10",
      end: "2027-01-13",
      destination: "Rovaniemi, Finland",
      bpm: 92,
    },
    ph,
    [
      {
        photo: "l2",
        text:
          "Trees under the snow look like ghosts. Nobody spoke on the walk back.",
      },
      {
        photo: "l3",
        text:
          "The huskies screamed when we stopped, and they pulled like mad on the first kilometre",
      },
      { photo: "l7", text: "I cried a little. Then the cold snow felt warm." },
      {
        photo: "l12",
        text: "We skied across the frozen lake until the light went blue.",
      },
      {
        photo: "l13",
        text:
          "The aurora came at ten and we lay in the snow watching it move, nobody saying a word.",
        strongest: true,
      },
    ],
  );
}

// Seeded random winter memories: 15–60 photos over 1–12 days, 0–8 notes,
// 0–3 places. Every rule check holds.
export function randomWinterMemory(seed: number): FsExample {
  let a = seed >>> 0;
  const r = () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const days = 1 + Math.floor(r() * 12);
  const count = 15 + Math.floor(r() * 46);
  const places = ["Levi", "Ivalo", "Inari"].slice(0, Math.floor(r() * 4));
  const start = "2027-01-10";
  const photos: TripData["photos"] = [];
  const heroScores: Record<string, number> = {};
  for (let i = 0; i < count; i++) {
    const day = Math.floor(r() * days);
    const minute = 8 * 60 + Math.floor(r() * 15 * 60);
    const date = new Date(Date.parse(`${start}T00:00:00Z`) + day * 86_400_000);
    const at = new Date(date.getTime() + minute * 60_000).toISOString();
    const id = `r${seed}-${i}`;
    heroScores[id] = 1 + r() * 4;
    photos.push({
      id,
      day_date: date.toISOString().slice(0, 10),
      taken_at: at,
      created_at: at,
      storage_path: `u/${id}.jpg`,
      caption: r() < 0.3 ? `Caption ${i}` : null,
      use_in_wrap_up: null,
      place_text: places.length
        ? places[Math.min(places.length - 1, Math.floor(day / 4))]
        : null,
      utc_offset_minutes: 0,
    });
  }
  const notes: TripData["notes"] = Array.from(
    { length: Math.floor(r() * 9) },
    (_, i) => {
      const p = photos[Math.floor(r() * photos.length)];
      return {
        id: `rn${seed}-${i}`,
        day_date: p.day_date!,
        content: `We walked to the frozen lake number ${i} and laughed.`,
        taken_at: p.taken_at,
        photo_id: r() < 0.6 ? p.id : null,
        utc_offset_minutes: 0,
      };
    },
  );
  const quests = Array.from({ length: Math.floor(r() * 5) }, (_, i) => ({
    title: `Quest ${i}`,
    day_date: start,
    time: null,
    completed_at: null,
  }));
  return {
    bpm: 92,
    heroScores,
    strongestNoteId: null,
    tripData: {
      trip: {
        name: `Winter ${seed}`,
        destination: null,
        country_code: null,
        start_date: start,
        end_date: new Date(
          Date.parse(`${start}T00:00:00Z`) + (days - 1) * 86_400_000,
        )
          .toISOString().slice(0, 10),
        vibes: [],
        cover_image_path: null,
      },
      notes,
      photos,
      completedBonusTasks: [],
      starsEarned: 0,
      latestAchievement: null,
      quests,
      utc_offset_minutes: 0,
    },
  };
}
