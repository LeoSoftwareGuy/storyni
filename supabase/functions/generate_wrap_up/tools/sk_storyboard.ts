// Prints Sunkissed's storyboard for the Oman memory ("Arabic retreat"),
// in the Plan inspector's Copy storyboard format, from the server's cut
// with code's words (on the phone the director picks them) (#562). Each
// photo is shown as its Journal day and a short id: D3·5d80.
//   deno run --allow-read tools/sk_storyboard.ts
import { sunkissedFilm } from "../sk_film.ts";
import { beatsToSeconds } from "../sk_skeleton.ts";
import {
  arabicFilmMemory,
  arabicHeroScores,
  arabicSummaries,
} from "../arabic_retreat.ts";
import { dayNumberOf } from "../sky_story.ts";

const memory = arabicFilmMemory();
const film = sunkissedFilm(memory, {
  heroScores: arabicHeroScores(),
  summaries: arabicSummaries(),
});
const c = film.content!;
const start = memory.trip.start_date!;
const day = new Map(
  memory.photos.map((p) => [p.id, dayNumberOf(start, p.day_date!)]),
);
const band = (n: number) =>
  n <= 0 ? "none" : n === 1 ? "solo" : n <= 3 ? "small" : "crowd";
const label = (days: number[]) =>
  days.length === 1
    ? `Day ${days[0]}`
    : `Days ${days[0]}–${days[days.length - 1]}`;

const out: string[] = [
  `# Sunkissed · ${c.title}`,
  "",
  `${c.scenes.length} scenes · ${
    c.seconds.toFixed(1)
  } s · ${film.shown.photos}/${c.counts.photos} photos · chapters: ${
    c.chapters.map((x) => label(x.days)).join(", ")
  }`,
  "",
  "| # | at | s | scene | ch | in | band | photos | words |",
  "|---|---|---|---|---|---|---|---|---|",
];
let at = 0;
c.scenes.forEach((s, i) => {
  const words = [
    ...(s.type === "day" || s.type === "route"
      ? [label(s.days), ...(s.title ? [`# ${s.title.text}`] : [])]
      : []),
    ...s.lines.map((l) => `✎ ${l.text}`),
    ...(s.note ? [`“${s.note.text}”`] : []),
    ...(s.line ? [`✎ ${s.line.text}`] : []),
    ...(s.type === "quest" ? [`${c.quests.length} quests`] : []),
    ...(["opening", "quest", "finale", "ending", "note"].includes(s.type)
      ? []
      : s.photo_ids.flatMap((id) => {
        const w = s.captions[id]?.text ??
          (id === s.carry_in ? c.photos[id]?.place : c.photos[id]?.caption);
        return w ? [w] : [];
      })),
  ];
  const seconds = beatsToSeconds(s.beats);
  out.push(
    `| ${i + 1} | ${at.toFixed(1)} | ${seconds.toFixed(1)} | ${s.type} | ${
      s.chapter === null ? "—" : s.chapter + 1
    } | ${s.transition_in ?? "—"} | ${band(s.photo_ids.length)} | ${
      s.photo_ids.map((id) =>
        `${id === s.carry_in ? "←" : ""}D${day.get(id)}·${id.slice(0, 4)}`
      ).join(" ")
    } | ${words.join(" / ")} |`,
  );
  at += seconds;
});
out.push("", "Checks:");
for (const k of film.checks) {
  out.push(
    `- ${k.ok ? "ok" : "FAIL"} ${k.rule}${k.note ? ` (${k.note})` : ""}`,
  );
}
out.push("", "Why:");
for (const [k, v] of Object.entries(film.features)) out.push(`- ${k}: ${v}`);
console.log(out.join("\n"));
