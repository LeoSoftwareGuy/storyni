/* Three example memories for Field Notes. Every word is "the user's own":
 * captions, note lines, place names and chapter titles are written as if by the user. */
(function (root) {
  'use strict';
  function rng(seed) { let a = seed >>> 0; return function () { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

  /* days: [{date:[y,m,d], place, gps, kinds, clusters:[[hh,mm,size,gapMin], ...], captions:{k:text}}]
     caption keys are the photo's index within that day */
  function build(id, base, days, seed) {
    const g = rng(seed); const photos = [];
    days.forEach((d, di) => {
      let k = 0;
      d.clusters.forEach(([hh, mm, n, gap]) => {
        for (let j = 0; j < n; j++) {
          const t = new Date(d.date[0], d.date[1] - 1, d.date[2], hh, mm + j * (gap || 2) + Math.floor(g() * 2)).getTime();
          const kinds = d.kinds; const kind = kinds[Math.floor(g() * kinds.length)];
          const o = g(); const orientation = o < 0.55 ? 'landscape' : o < 0.9 ? 'portrait' : 'square';
          photos.push({ id: id + '-' + (photos.length + 1), time: t, day: di + 1, orientation, quality: Math.round((0.42 + g() * 0.5) * 100) / 100,
            caption: (d.captions && d.captions[k]) || null, place: d.place || null,
            gps: d.gps ? [d.gps[0] + (g() - 0.5) * 0.01, d.gps[1] + (g() - 0.5) * 0.01] : null, kind });
          k++;
        }
      });
      // captioned photos are usually the ones the user liked: lift their quality a little
      photos.filter(p => p.day === di + 1 && p.caption).forEach(p => { p.quality = Math.max(p.quality, 0.78); });
    });
    return Object.assign({ id, photos }, base, { counts: Object.assign({ photos: photos.length }, base.counts) });
  }

  const fishing = build('fishing', {
    name: 'Weekend at Lake Kuremaa', dateLabel: 'Aug 15–16, 2026', monthLabel: 'August 2026', firstName: 'Mark', lang: 'en',
    days: 2, places: 1,
    chapters: [{ day: 1, title: 'Saturday on the water', place: 'Lake Kuremaa' }, { day: 2, title: 'Sunday mist', place: 'Lake Kuremaa' }],
    quests: [],
    notes: [
      { text: 'Dad still ties the knot faster than me.', day: 1, weight: 0.6 },
      { text: 'Fish soup on the fire, nobody talks, everybody eats.', day: 1, weight: 0.7 },
      { text: 'Mist so thick we fished by sound. Best morning of the whole summer.', day: 2, weight: 0.95, photoId: 'fishing-12' },
    ],
    counts: { days: 2, notes: 3, places: 1 },
  }, [
    { date: [2026, 8, 15], place: 'Lake Kuremaa', kinds: ['lake', 'fishing', 'forest'], clusters: [[10, 20, 1], [11, 0, 5, 9], [14, 10, 2, 2], [18, 40, 1], [21, 5, 2, 3]],
      captions: { 0: 'Our spot for the weekend', 2: 'First cast of the trip', 8: 'Pike, 62 cm. Released.', 9: 'Fire’s going' } },
    { date: [2026, 8, 16], place: 'Lake Kuremaa', kinds: ['lake', 'fishing'], clusters: [[5, 40, 3, 2], [8, 30, 1], [12, 0, 2, 3], [15, 30, 1]],
      captions: { 3: 'Dad and the thermos', 6: 'Packing up, already planning next year' } },
  ], 11);

  const hike = build('hike', {
    name: 'Kungsleden, four days', dateLabel: 'Jul 20–23, 2026', monthLabel: 'July 2026', firstName: 'Lena', lang: 'en',
    days: 4, places: 4,
    chapters: [
      { day: 1, title: 'Into the birch forest', place: 'Abisko', gps: [68.35, 18.83] },
      { day: 2, title: 'Abiskojaure blues', place: 'Abiskojaure', gps: [68.29, 18.62] },
      { day: 3, title: 'The long valley', place: 'Alesjaure', gps: [68.13, 18.43] },
      { day: 4, title: 'Over the pass', place: 'Tjäktja', gps: [67.99, 18.30] },
    ],
    quests: [
      { text: 'Swim in a glacier lake', time: '14:20', done: true },
      { text: 'Spot a reindeer', time: '09:10', done: true },
      { text: 'Sunrise from Tjäktja pass', time: '04:30', done: false },
      { text: 'Cook on the Trangia every night', time: '19:00', done: true },
      { text: 'Reach Tjäktja hut', time: '17:45', done: true },
    ],
    notes: [
      { text: 'Boots laced, packs too heavy, nobody cares.', day: 1, weight: 0.5 },
      { text: 'The water is a colour I don’t have a word for.', day: 2, weight: 0.7 },
      { text: 'Олени вышли прямо к палатке — никто не дышал.', day: 2, weight: 0.72 },
      { text: 'Day three. Legs gone, heart full. I’d walk all of it again tomorrow.', day: 3, weight: 0.96, photoId: 'hike-22' },
      { text: 'Lunch on a rock the size of a bus.', day: 3, weight: 0.4 },
      { text: 'Wind at the pass took my hat and my breath.', day: 4, weight: 0.6 },
      { text: 'Last coffee with a view.', day: 4, weight: 0.45 },
      { text: 'Сауна в хижине — лучшее изобретение человечества.', day: 4, weight: 0.55 },
    ],
    counts: { days: 4, notes: 8, places: 4 },
  }, [
    { date: [2026, 7, 20], place: 'Abisko', gps: [68.35, 18.83], kinds: ['forest', 'mountain', 'lake'], clusters: [[8, 10, 1], [9, 30, 3, 2], [12, 0, 4, 8], [16, 20, 1]],
      captions: { 0: 'Kilometre zero', 4: 'Canyon below the bridge', 8: 'Tent with a view' } },
    { date: [2026, 7, 21], place: 'Abiskojaure', gps: [68.29, 18.62], kinds: ['lake', 'mountain', 'wildlife'], clusters: [[7, 15, 1], [9, 10, 2, 2], [11, 40, 1], [14, 20, 3, 3], [20, 10, 2, 4]],
      captions: { 0: 'Morning swim, very short', 1: 'Reindeer!', 3: 'Glacier water, actually swam', 7: 'Dinner on the Trangia' } },
    { date: [2026, 7, 22], place: 'Alesjaure', gps: [68.13, 18.43], kinds: ['mountain', 'lake'], clusters: [[6, 50, 2, 3], [10, 0, 5, 9], [13, 30, 1], [18, 20, 1]],
      captions: { 2: 'The valley opens up', 7: 'Halfway, officially', 8: 'Golden hour at camp' } },
    { date: [2026, 7, 23], place: 'Tjäktja', gps: [67.99, 18.30], kinds: ['mountain', 'camp'], clusters: [[7, 30, 3, 2], [11, 20, 1], [13, 0, 3, 6], [17, 45, 1]],
      captions: { 3: 'At the top of the pass', 7: 'Tjäktja hut. We made it.' } },
  ], 23);

  const roadtrip = build('road', {
    name: 'Грузия на машине', dateLabel: '5–14 сентября 2026', monthLabel: 'сентябрь 2026', firstName: 'Аня', lang: 'ru',
    days: 10, places: 8,
    chapters: [
      { day: 1, title: 'Тбилиси, первые шаги', place: 'Тбилиси', gps: [41.69, 44.80] },
      { day: 3, title: 'Дорога в Казбеги', place: 'Казбеги', gps: [42.66, 44.64] },
      { day: 5, title: 'Боржоми и Вардзия', place: 'Боржоми', gps: [41.84, 43.39] },
      { day: 7, title: 'Kutaisi & the canyons', place: 'Кутаиси', gps: [42.27, 42.70] },
      { day: 9, title: 'Море и Сигнахи', place: 'Батуми', gps: [41.64, 41.63] },
    ],
    quests: [],
    notes: [
      { text: 'Хачапури размером с колесо. Съели всё.', day: 1, weight: 0.5 },
      { text: 'Старый город пахнет хлебом и дождём.', day: 2, weight: 0.6 },
      { text: 'Серпантин, туман, коровы на дороге — и абсолютное счастье.', day: 3, weight: 0.8 },
      { text: 'Церковь над облаками. Тишина такая, что слышно сердце.', day: 3, weight: 0.97, photoId: 'road-16' },
      { text: 'Gudauri: paragliding chickened out, coffee didn’t.', day: 4, weight: 0.4 },
      { text: 'Минеральная вода прямо из источника, на вкус как железо.', day: 5, weight: 0.45 },
      { text: 'Вардзия: город, вырезанный в скале.', day: 6, weight: 0.7 },
      { text: 'Сломали дворник, починили скотчем.', day: 6, weight: 0.35 },
      { text: 'Kutaisi market, bought too many spices again.', day: 7, weight: 0.4 },
      { text: 'Каньон Мартвили — бирюза, которую не передать фото.', day: 8, weight: 0.65 },
      { text: 'Батуми: первый раз в море в сентябре.', day: 9, weight: 0.55 },
      { text: 'Закат на набережной, мороженое тает быстрее, чем мы едим.', day: 9, weight: 0.5 },
      { text: 'Сигнахи — город любви, говорят. Похоже на правду.', day: 10, weight: 0.6 },
      { text: 'Last glass of Saperavi, looking at the whole Alazani valley.', day: 10, weight: 0.75 },
      { text: 'Две тысячи километров, ноль ссор. Почти.', day: 10, weight: 0.85 },
    ],
    counts: { days: 10, notes: 15, places: 8 },
  }, [
    { date: [2026, 9, 5], place: 'Тбилиси', gps: [41.69, 44.80], kinds: ['city'], clusters: [[11, 0, 1], [13, 0, 3, 2], [19, 40, 2, 3]], captions: { 0: 'Прилетели!', 3: 'Хачапури по-аджарски' } },
    { date: [2026, 9, 6], place: 'Тбилиси', gps: [41.69, 44.81], kinds: ['city', 'mountain'], clusters: [[9, 30, 4, 8], [15, 0, 1], [20, 30, 1]], captions: { 4: 'Нарикала сверху' } },
    { date: [2026, 9, 7], place: 'Казбеги', gps: [42.66, 44.64], kinds: ['road', 'mountain'], clusters: [[8, 0, 2, 2], [11, 0, 1], [14, 0, 4, 9]], captions: { 2: 'Военно-Грузинская дорога', 6: 'Гергети над облаками' } },
    { date: [2026, 9, 8], place: 'Гудаури', gps: [42.47, 44.48], kinds: ['mountain', 'road'], clusters: [[9, 0, 3, 2], [16, 0, 2, 3]], captions: { 0: 'Panorama point' } },
    { date: [2026, 9, 9], place: 'Боржоми', gps: [41.84, 43.39], kinds: ['forest', 'road'], clusters: [[10, 0, 1], [13, 30, 4, 7], [18, 0, 1]], captions: { 0: 'Источник', 5: 'Парк Боржоми' } },
    { date: [2026, 9, 10], place: 'Вардзия', gps: [41.38, 43.28], kinds: ['mountain'], clusters: [[10, 0, 5, 8], [17, 0, 1]], captions: { 2: 'Пещерный город', 5: 'Дорога назад' } },
    { date: [2026, 9, 11], place: 'Кутаиси', gps: [42.27, 42.70], kinds: ['city', 'forest'], clusters: [[9, 0, 2, 2], [12, 0, 3, 3], [19, 30, 1]], captions: { 2: 'Market colours' } },
    { date: [2026, 9, 12], place: 'Мартвили', gps: [42.46, 42.38], kinds: ['lake', 'forest'], clusters: [[10, 0, 4, 6], [15, 0, 2, 2]], captions: { 1: 'Каньон Мартвили' } },
    { date: [2026, 9, 13], place: 'Батуми', gps: [41.64, 41.63], kinds: ['sea', 'city'], clusters: [[11, 0, 3, 3], [19, 10, 3, 3]], captions: { 0: 'Море!', 4: 'Закат на набережной' } },
    { date: [2026, 9, 14], place: 'Сигнахи', gps: [41.62, 45.92], kinds: ['mountain', 'city'], clusters: [[10, 0, 4, 9], [18, 30, 2, 3]], captions: { 1: 'Alazani valley', 5: 'Последний вечер' } },
  ], 57);

  const api = { fishing, hike, roadtrip, list: [
    { key: 'fishing', label: '2-day fishing weekend', sub: '18 photos · 3 notes · 1 place · no quests', mem: fishing },
    { key: 'hike', label: '4-day hike', sub: '35 photos · 8 notes · 4 places · 5 quests', mem: hike },
    { key: 'roadtrip', label: '10-day road trip', sub: '60 photos · 15 notes · 8 places', mem: roadtrip },
  ] };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.FieldNotesExamples = api;
})(typeof window !== 'undefined' ? window : globalThis);
