// First Snow's length and coverage at the track's tempo (#557): each
// example memory cut at FS_BPM (first_snow.json) and at a tempo given on
// the command line, for comparing a tempo change.
//   deno run --allow-read tools/fs_report.ts [otherBpm]
import { firstSnowFilm, FS_BPM } from "../fs_film.ts";
import {
  birthday,
  fifteenFiveDays,
  lapland,
  norway,
  skiWeek,
} from "../fs_fixtures.ts";

const other = Number(Deno.args[0] ?? 92);
const examples = [
  ["birthday", birthday],
  ["fifteen_five", fifteenFiveDays],
  ["lapland", lapland],
  ["ski", skiWeek],
  ["norway", norway],
] as const;

for (const [name, make] of examples) {
  const row = [name];
  for (const bpm of [other, undefined]) {
    const ex = make();
    const f = firstSnowFilm(ex.tripData, null, {
      heroScores: ex.heroScores,
      ...(bpm === undefined ? {} : { bpm }),
    });
    const tried = f.tempos.map((t) => `${t.bpm}${t.ok ? "" : "✗"}`);
    const n = f.base.photos.length;
    const types = f.content!.scenes.map((s) => s.type).join(" ");
    row.push(
      `${f.content!.bpm} bpm${
        bpm === undefined ? ` (tried ${tried.join(" ")})` : ""
      }: ${f.seconds.toFixed(1)} s (limit ${f.limit_seconds}) · ` +
        `${f.shown.photos}/${n} · ${f.content!.scenes.length} scenes` +
        `${f.fallback ? " · LAST RESORT" : ""}\n    ${types}` +
        (f.trims.length ? `\n    trims: ${f.trims.join("; ")}` : ""),
    );
  }
  console.log(row.join("\n  "));
}
