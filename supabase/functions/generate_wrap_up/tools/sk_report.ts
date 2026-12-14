// Prints Sunkissed's length, coverage, scene types and note lines for the
// four reference films and the Oman memory (#557 phone-test follow-up).
//   deno run --allow-read tools/sk_report.ts
import { sunkissedFilm } from "../sk_film.ts";
import { skExamples } from "../write_sk_examples.ts";
import { memory } from "../sk_fixtures.ts";
import {
  arabicFilmMemory,
  arabicHeroScores,
  arabicSummaries,
} from "../arabic_retreat.ts";

type Film = ReturnType<typeof sunkissedFilm>;

function report(name: string, film: Film, notes: number) {
  const c = film.content!;
  const lines = new Set<string>();
  // deno-lint-ignore no-explicit-any
  for (const s of c.scenes as any[]) {
    if (s.note?.text) lines.add(s.note.text);
    if (s.line?.text) lines.add(s.line.text);
  }
  if (c.note) lines.add(c.note.text);
  const types = c.scenes.map((s) => s.type);
  const counts: Record<string, number> = {};
  for (const t of types) counts[t] = (counts[t] ?? 0) + 1;
  const repeats = Object.entries(counts).filter(([t, k]) =>
    k > 1 && t !== "day" && t !== "route" && !(t === "note" && k <= 2)
  );
  console.log(
    `${name}: ${
      c.seconds.toFixed(1)
    } s · ${film.shown.photos}/${c.counts.photos} photos · ` +
      `${lines.size} note lines (of ${notes} notes) · repeats: ${
        repeats.map(([t, k]) => `${t}×${k}`).join(" ") || "none"
      }`,
  );
  console.log(`  ${types.join(" ")}`);
  for (const l of lines) console.log(`  · ${l}`);
}

for (const e of skExamples()) {
  const n = Number(e.name.slice(1));
  const m = memory(n, {
    note: "We swam all afternoon and it was perfect.",
    quests: 3,
    places: n >= 25 ? 3 : 0,
  });
  report(e.name, sunkissedFilm(m, {}), m.notes.length);
}
const oman = arabicFilmMemory();
report(
  "oman",
  sunkissedFilm(oman, {
    heroScores: arabicHeroScores(),
    summaries: arabicSummaries(),
  }),
  oman.notes.length,
);
for (const n of [60]) {
  const m = memory(n, {
    note: "We swam all afternoon and it was perfect.",
    quests: 3,
    places: 3,
  });
  report(`n${n}`, sunkissedFilm(m, {}), 1);
}
