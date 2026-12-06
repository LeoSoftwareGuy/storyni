// The design's three example memories for Field Notes (#495), rebuilt from
// field-notes-examples.js (docs/design/field-notes/) with the same seeded
// generator, so the planner's port runs on the memories the spec measured
// (FIELD_NOTES_SPEC.md §9's table and §10). Made up, not real data: the
// real-data tests run on exported fixtures (tools/export_director_input.ts).
//
// What differs from the prototype's input: no chapter titles (the user
// never writes one — titles are picked from their words, fn_slots.ts), a
// photo's quality is its hero score ((q × 4) + 1), its "kind" a summary
// word, and notes carry a time (noon of their day) instead of a weight.

import type { TripData } from "./gather.ts";

type Photo = TripData["photos"][number];
type Note = TripData["notes"][number];

function rng(seed: number) {
  let a = seed >>> 0;
  return () => {
    a |= 0;
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

interface Day {
  date: [number, number, number];
  place?: string;
  gps?: [number, number];
  kinds: string[];
  // [hour, minute, photos, minutes apart]
  clusters: [number, number, number, number?][];
  captions?: Record<number, string>;
}

interface ExampleNote {
  text: string;
  day: number;
  photoId?: string;
  // When it was written on its day; noon by default.
  at?: [number, number];
}

interface Example {
  name: string;
  destination?: string;
  notes: ExampleNote[];
  quests: { text: string; time: string; done: boolean }[];
}

export interface FnExample {
  tripData: TripData;
  heroScores: Record<string, number>;
  orientations: Record<string, string>;
}

const SUMMARY: Record<string, string> = {
  lake: "a calm lake under the trees",
  sea: "the sea from the shore",
  fishing: "fishing rods over the lake",
  mountain: "mountains above the trail",
  forest: "a path through the forest",
  camp: "a tent at the camp",
  wildlife: "an animal in the grass",
  city: "old houses on a street",
  road: "a road through the hills",
};

const iso = (d: [number, number, number], h: number, m: number) =>
  new Date(Date.UTC(d[0], d[1] - 1, d[2], h, m)).toISOString();
const day = (d: [number, number, number]) => iso(d, 0, 0).slice(0, 10);

function build(
  id: string,
  base: Example,
  days: Day[],
  seed: number,
): FnExample {
  const g = rng(seed);
  const photos: Photo[] = [];
  const heroScores: Record<string, number> = {};
  const orientations: Record<string, string> = {};
  days.forEach((d) => {
    let k = 0;
    const own: Photo[] = [];
    for (const [hh, mm, n, gap] of d.clusters) {
      for (let j = 0; j < n; j++) {
        const minute = mm + j * (gap || 2) + Math.floor(g() * 2);
        const kind = d.kinds[Math.floor(g() * d.kinds.length)];
        const o = g();
        const orientation = o < 0.55
          ? "landscape"
          : o < 0.9
          ? "portrait"
          : "square";
        const quality = Math.round((0.42 + g() * 0.5) * 100) / 100;
        const caption = d.captions?.[k] ?? null;
        const lat = d.gps ? d.gps[0] + (g() - 0.5) * 0.01 : null;
        const lng = d.gps ? d.gps[1] + (g() - 0.5) * 0.01 : null;
        const pid = `${id}-${photos.length + 1}`;
        const at = iso(d.date, hh, minute);
        const p: Photo = {
          id: pid,
          day_date: day(d.date),
          taken_at: at,
          created_at: at,
          storage_path: `u/${id}/${pid}.jpg`,
          caption,
          use_in_wrap_up: null,
          place_text: d.place ?? null,
          lat,
          lng,
          utc_offset_minutes: 0,
          summary: SUMMARY[kind] ?? null,
        };
        photos.push(p);
        own.push(p);
        heroScores[pid] = 1 + quality * 4;
        orientations[pid] = orientation;
        k++;
      }
    }
    // Captioned photos are usually the ones the user liked.
    for (const p of own) {
      if (p.caption) {
        heroScores[p.id] = Math.max(heroScores[p.id], 1 + 0.78 * 4);
      }
    }
  });
  const notes: Note[] = base.notes.map((n, i) => ({
    id: `${id}-note-${i + 1}`,
    day_date: day(days[n.day - 1].date),
    content: n.text,
    taken_at: iso(days[n.day - 1].date, n.at?.[0] ?? 12, n.at?.[1] ?? 0),
    created_at: iso(days[n.day - 1].date, n.at?.[0] ?? 12, n.at?.[1] ?? 0),
    photo_id: n.photoId ?? null,
    utc_offset_minutes: 0,
  }));
  const first = day(days[0].date);
  const last = day(days[days.length - 1].date);
  return {
    heroScores,
    orientations,
    tripData: {
      trip: {
        name: base.name,
        destination: base.destination ?? null,
        country_code: null,
        start_date: first,
        end_date: last,
        vibes: ["Hiking & camping"],
        cover_image_path: null,
      },
      notes,
      photos,
      completedBonusTasks: [],
      starsEarned: 0,
      latestAchievement: null,
      quests: base.quests.map((q) => ({
        title: q.text,
        day_date: first,
        time: `${q.time}:00`,
        completed_at: q.done ? `${first}T20:00:00Z` : null,
      })),
      username: "Lena Explorer",
      utc_offset_minutes: 0,
    },
  };
}

// A · Weekend at Lake Kuremaa: 18 photos · 3 notes · 1 place · no quests.
export const fishing = (): FnExample =>
  build("fishing", {
    name: "Weekend at Lake Kuremaa",
    quests: [],
    notes: [
      { text: "Dad still ties the knot faster than me.", day: 1 },
      { text: "Fish soup on the fire, nobody talks, everybody eats.", day: 1 },
      {
        text:
          "Mist so thick we fished by sound. Best morning of the whole summer.",
        day: 2,
        photoId: "fishing-12",
      },
    ],
  }, [
    {
      date: [2026, 8, 15],
      place: "Lake Kuremaa",
      kinds: ["lake", "fishing", "forest"],
      clusters: [[10, 20, 1], [11, 0, 5, 9], [14, 10, 2, 2], [18, 40, 1], [
        21,
        5,
        2,
        3,
      ]],
      captions: {
        0: "Our spot for the weekend",
        2: "First cast of the trip",
        8: "Pike, 62 cm. Released.",
        9: "Fire’s going",
      },
    },
    {
      date: [2026, 8, 16],
      place: "Lake Kuremaa",
      kinds: ["lake", "fishing"],
      clusters: [[5, 40, 3, 2], [8, 30, 1], [12, 0, 2, 3], [15, 30, 1]],
      captions: {
        3: "Dad and the thermos",
        6: "Packing up, already planning next year",
      },
    },
  ], 11);

// B · Kungsleden, four days: 35 photos · 8 notes · 4 places · 5 quests.
export const hike = (): FnExample =>
  build("hike", {
    name: "Kungsleden, four days",
    quests: [
      { text: "Swim in a glacier lake", time: "14:20", done: true },
      { text: "Spot a reindeer", time: "09:10", done: true },
      { text: "Sunrise from Tjäktja pass", time: "04:30", done: false },
      { text: "Cook on the Trangia every night", time: "19:00", done: true },
      { text: "Reach Tjäktja hut", time: "17:45", done: true },
    ],
    notes: [
      { text: "Boots laced, packs too heavy, nobody cares.", day: 1 },
      { text: "The water is a colour I don’t have a word for.", day: 2 },
      { text: "Олени вышли прямо к палатке — никто не дышал.", day: 2 },
      {
        text:
          "Day three. Legs gone, heart full. I’d walk all of it again tomorrow.",
        day: 3,
        photoId: "hike-22",
      },
      { text: "Lunch on a rock the size of a bus.", day: 3 },
      { text: "Wind at the pass took my hat and my breath.", day: 4 },
      { text: "Last coffee with a view.", day: 4 },
      { text: "Сауна в хижине — лучшее изобретение человечества.", day: 4 },
    ],
  }, [
    {
      date: [2026, 7, 20],
      place: "Abisko",
      gps: [68.35, 18.83],
      kinds: ["forest", "mountain", "lake"],
      clusters: [[8, 10, 1], [9, 30, 3, 2], [12, 0, 4, 8], [16, 20, 1]],
      captions: {
        0: "Kilometre zero",
        4: "Canyon below the bridge",
        8: "Tent with a view",
      },
    },
    {
      date: [2026, 7, 21],
      place: "Abiskojaure",
      gps: [68.29, 18.62],
      kinds: ["lake", "mountain", "wildlife"],
      clusters: [[7, 15, 1], [9, 10, 2, 2], [11, 40, 1], [14, 20, 3, 3], [
        20,
        10,
        2,
        4,
      ]],
      captions: {
        0: "Morning swim, very short",
        1: "Reindeer!",
        3: "Glacier water, actually swam",
        7: "Dinner on the Trangia",
      },
    },
    {
      date: [2026, 7, 22],
      place: "Alesjaure",
      gps: [68.13, 18.43],
      kinds: ["mountain", "lake"],
      clusters: [[6, 50, 2, 3], [10, 0, 5, 9], [13, 30, 1], [18, 20, 1]],
      captions: {
        2: "The valley opens up",
        7: "Halfway, officially",
        8: "Golden hour at camp",
      },
    },
    {
      date: [2026, 7, 23],
      place: "Tjäktja",
      gps: [67.99, 18.30],
      kinds: ["mountain", "camp"],
      clusters: [[7, 30, 3, 2], [11, 20, 1], [13, 0, 3, 6], [17, 45, 1]],
      captions: {
        3: "At the top of the pass",
        7: "Tjäktja hut. We made it.",
      },
    },
  ], 23);

// C · Грузия на машине: 60 photos · 15 notes · 8 places, Russian.
export const roadtrip = (): FnExample =>
  build("road", {
    name: "Грузия на машине",
    quests: [],
    notes: [
      { text: "Хачапури размером с колесо. Съели всё.", day: 1 },
      { text: "Старый город пахнет хлебом и дождём.", day: 2 },
      {
        text: "Серпантин, туман, коровы на дороге — и абсолютное счастье.",
        day: 3,
      },
      {
        text: "Церковь над облаками. Тишина такая, что слышно сердце.",
        day: 3,
        photoId: "road-16",
      },
      { text: "Gudauri: paragliding chickened out, coffee didn’t.", day: 4 },
      {
        text: "Минеральная вода прямо из источника, на вкус как железо.",
        day: 5,
      },
      { text: "Вардзия: город, вырезанный в скале.", day: 6 },
      { text: "Сломали дворник, починили скотчем.", day: 6 },
      { text: "Kutaisi market, bought too many spices again.", day: 7 },
      { text: "Каньон Мартвили — бирюза, которую не передать фото.", day: 8 },
      { text: "Батуми: первый раз в море в сентябре.", day: 9 },
      {
        text: "Закат на набережной, мороженое тает быстрее, чем мы едим.",
        day: 9,
      },
      { text: "Сигнахи — город любви, говорят. Похоже на правду.", day: 10 },
      {
        text: "Last glass of Saperavi, looking at the whole Alazani valley.",
        day: 10,
      },
      { text: "Две тысячи километров, ноль ссор. Почти.", day: 10 },
    ],
  }, [
    {
      date: [2026, 9, 5],
      place: "Тбилиси",
      gps: [41.69, 44.80],
      kinds: ["city"],
      clusters: [[11, 0, 1], [13, 0, 3, 2], [19, 40, 2, 3]],
      captions: { 0: "Прилетели!", 3: "Хачапури по-аджарски" },
    },
    {
      date: [2026, 9, 6],
      place: "Тбилиси",
      gps: [41.69, 44.81],
      kinds: ["city", "mountain"],
      clusters: [[9, 30, 4, 8], [15, 0, 1], [20, 30, 1]],
      captions: { 4: "Нарикала сверху" },
    },
    {
      date: [2026, 9, 7],
      place: "Казбеги",
      gps: [42.66, 44.64],
      kinds: ["road", "mountain"],
      clusters: [[8, 0, 2, 2], [11, 0, 1], [14, 0, 4, 9]],
      captions: { 2: "Военно-Грузинская дорога", 6: "Гергети над облаками" },
    },
    {
      date: [2026, 9, 8],
      place: "Гудаури",
      gps: [42.47, 44.48],
      kinds: ["mountain", "road"],
      clusters: [[9, 0, 3, 2], [16, 0, 2, 3]],
      captions: { 0: "Panorama point" },
    },
    {
      date: [2026, 9, 9],
      place: "Боржоми",
      gps: [41.84, 43.39],
      kinds: ["forest", "road"],
      clusters: [[10, 0, 1], [13, 30, 4, 7], [18, 0, 1]],
      captions: { 0: "Источник", 5: "Парк Боржоми" },
    },
    {
      date: [2026, 9, 10],
      place: "Вардзия",
      gps: [41.38, 43.28],
      kinds: ["mountain"],
      clusters: [[10, 0, 5, 8], [17, 0, 1]],
      captions: { 2: "Пещерный город", 5: "Дорога назад" },
    },
    {
      date: [2026, 9, 11],
      place: "Кутаиси",
      gps: [42.27, 42.70],
      kinds: ["city", "forest"],
      clusters: [[9, 0, 2, 2], [12, 0, 3, 3], [19, 30, 1]],
      captions: { 2: "Market colours" },
    },
    {
      date: [2026, 9, 12],
      place: "Мартвили",
      gps: [42.46, 42.38],
      kinds: ["lake", "forest"],
      clusters: [[10, 0, 4, 6], [15, 0, 2, 2]],
      captions: { 1: "Каньон Мартвили" },
    },
    {
      date: [2026, 9, 13],
      place: "Батуми",
      gps: [41.64, 41.63],
      kinds: ["sea", "city"],
      clusters: [[11, 0, 3, 3], [19, 10, 3, 3]],
      captions: { 0: "Море!", 4: "Закат на набережной" },
    },
    {
      date: [2026, 9, 14],
      place: "Сигнахи",
      gps: [41.62, 45.92],
      kinds: ["mountain", "city"],
      clusters: [[10, 0, 4, 9], [18, 30, 2, 3]],
      captions: { 1: "Alazani valley", 5: "Последний вечер" },
    },
  ], 57);

// A one-day hike with no places at all (camp, no GPS): for the camp
// variant and the floor.
export const oneDay = (): FnExample => {
  const ex = fishing();
  const first = ex.tripData.photos[0].day_date!;
  return {
    ...ex,
    tripData: {
      ...ex.tripData,
      trip: { ...ex.tripData.trip, end_date: first },
      photos: ex.tripData.photos.map((p) => ({
        ...p,
        day_date: first,
        taken_at: `${first}${p.taken_at!.slice(10)}`,
        created_at: `${first}${p.taken_at!.slice(10)}`,
        place_text: null,
        lat: null,
        lng: null,
      })),
      notes: ex.tripData.notes.map((n) => ({ ...n, day_date: first })),
    },
  };
};

// The smallest film: the fishing weekend's first 15 photos, no notes, no
// quests (#494: 15 photos, no notes).
export const quiet = (): FnExample => {
  const ex = fishing();
  const photos = ex.tripData.photos.slice(0, 15);
  return {
    ...ex,
    tripData: { ...ex.tripData, photos, notes: [], quests: [] },
  };
};

// Thorofare's shape (#500, after the real memory): 15 photos, 3 days of 5
// spread over the day, no captions, one note a day — the film showed 7
// photos in scenes and one note line.
export const thorofare = (): FnExample =>
  build(
    "thor",
    {
      name: "Thorofare",
      destination: "Thorofare",
      quests: [],
      notes: [
        {
          text: "Packs on at dawn, the trail all ours. Cold hands, big grins.",
          day: 1,
        },
        {
          text:
            "Forded the river twice before lunch. Boots never dried and nobody minded.",
          day: 2,
        },
        {
          text: "Elk at the edge of the meadow, then the long way home.",
          day: 3,
        },
      ],
    },
    [8, 9, 10].map((d) => ({
      date: [2026, 9, d] as [number, number, number],
      kinds: ["forest", "mountain", "lake", "wildlife"],
      clusters: [[7, 40, 1], [10, 15, 1], [12, 50, 1], [15, 30, 1], [
        18,
        10,
        1,
      ]] as [
        number,
        number,
        number,
      ][],
    })),
    31,
  );

// The real Thorofare's shape (#503): 3 days of 5 lone photos, day 2 at
// 06:00, 10:00, 14:00, 17:00 and 17:20, and its note about the sunset
// written mid-morning — the film played two clotheslines, no blanket, 12
// of 15 photos, and that line under the 10:00 photo.
export const thorofareReal = (): FnExample =>
  build(
    "thor2",
    {
      name: "Thorofare",
      destination: "Thorofare",
      quests: [],
      notes: [
        {
          text: "Packs on at dawn, the trail all ours. Cold hands, big grins.",
          day: 1,
          at: [8, 0],
        },
        {
          text: "Sunset that evening was really something else.",
          day: 2,
          at: [10, 20],
        },
        {
          text: "Elk at the edge of the meadow, then the long way home.",
          day: 3,
          at: [13, 0],
        },
      ],
    },
    [
      [[7, 40, 1], [10, 15, 1], [12, 50, 1], [15, 30, 1], [18, 10, 1]],
      [[6, 0, 1], [10, 0, 1], [14, 0, 1], [17, 0, 1], [17, 20, 1]],
      [[8, 10, 1], [11, 0, 1], [13, 20, 1], [16, 0, 1], [19, 0, 1]],
    ].map((clusters, k) => ({
      date: [2026, 9, 8 + k] as [number, number, number],
      kinds: ["forest", "mountain", "lake", "wildlife"],
      clusters: clusters as [number, number, number][],
    })),
    47,
  );

// Thorofare's words (#505), made up in the shape of a trip report: long
// sentences with clauses after "and", run-ons, and one note a day — the
// real export stays out of git.
export const thorofareWords = (): FnExample => {
  const ex = thorofareReal();
  const texts: [string, number, number][] = [
    [
      "Left the trailhead at first light with the packs far too heavy. " +
      "The river crossing was colder than anyone admitted and we laughed about it for an hour.",
      8,
      0,
    ],
    [
      "Lost the trail twice in the old burn and found a way through by noon. " +
      "Sunset that evening was really something else.",
      10,
      20,
    ],
    [
      "Camped by the meadow and found one of the more stunning night skies " +
      "any of us had seen. Elk at the edge of the trees at dawn.",
      21,
      30,
    ],
  ];
  const notes = ex.tripData.notes.map((n, i) => {
    const [content, h, m] = texts[i];
    const at = `${n.day_date}T${String(h).padStart(2, "0")}:${
      String(m).padStart(2, "0")
    }:00.000Z`;
    return { ...n, content, taken_at: at, created_at: at };
  });
  return { ...ex, tripData: { ...ex.tripData, notes } };
};
