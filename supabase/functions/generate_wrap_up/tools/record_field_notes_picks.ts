// Records one real pick_field_notes_lines answer for an exported memory
// (#495), so tests replay what the director actually picks on the real
// data. Calls Anthropic once with exactly the input the edge function
// sends. Export the memory first (tools/export_director_input.ts), then run
// locally (never commit the key):
//
//   ANTHROPIC_API_KEY=… deno run -A tools/record_field_notes_picks.ts \
//     --in fixtures/<memory>.json --out fixtures/<memory>_fn_picks.json
//
// --dry: no call — code's own picks, to look at the cut first.
//
// Prints the film (its day groups, route or camp and why, every scene with
// its photos and words, the photos in scenes, the length and what it gave
// up for it, the rule checks), each slot's pick, whether it holds and its
// candidates, the notes shown nowhere and why; then writes
// `{ recorded_at, model, picks, usage }`.

import { callAnthropicTool } from "../anthropic_tool.ts";
import { DIRECTOR_MODEL, localClock } from "../director.ts";
import { withFilmPhotos } from "../film_photos.ts";
import type { TripData } from "../gather.ts";
import { parseWrapUpLanguage } from "../language.ts";
import { parsePicks, type SlotPicks } from "../film_slots.ts";
import { withLocalTimes } from "../time_zones.ts";
import { fieldNotesFilm } from "../fn_film.ts";
import {
  buildFnPickInput,
  buildFnPickSystemPrompt,
  fnLanguage,
  pickFieldNotesLinesTool,
} from "../fn_slots.ts";

function arg(name: string): string | undefined {
  const at = Deno.args.indexOf(`--${name}`);
  return at >= 0 ? Deno.args[at + 1] : undefined;
}

const dry = Deno.args.includes("--dry");
const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
if (!apiKey && !dry) {
  console.error("Set ANTHROPIC_API_KEY (or pass --dry).");
  Deno.exit(1);
}
const input = arg("in");
const out = arg("out");
if (!input || (!out && !dry)) {
  console.error("Pass --in <exported memory> --out <picks file>.");
  Deno.exit(1);
}
const language = parseWrapUpLanguage(arg("language") ?? "en");

const fixture = JSON.parse(await Deno.readTextFile(input)) as {
  trip_data: TripData;
  analyses: {
    photo_id: string;
    summary: string;
    hero_score: number;
    orientation: string;
  }[];
};
const analyses = new Map(fixture.analyses.map((a) => [a.photo_id, a]));
const heroScores = Object.fromEntries(
  fixture.analyses.map((a) => [a.photo_id, a.hero_score]),
);
const options = {
  heroScores,
  orientations: Object.fromEntries(
    fixture.analyses.map((a) => [a.photo_id, a.orientation]),
  ),
  summaries: new Map(fixture.analyses.map((a) => [a.photo_id, a.summary])),
  language,
};
// As the edge function sees it: each photo on its place's clock (#461),
// with its analysis summary (#468), the film's photos, analysed ones only.
const local = withLocalTimes(fixture.trip_data);
local.photos = local.photos.map((p) => ({
  ...p,
  summary: analyses.get(p.id)?.summary ?? null,
}));
const memory = withFilmPhotos(local, heroScores);
const seen = {
  ...memory,
  photos: memory.photos.filter((p) =>
    analyses.has(p.id) || p.use_in_wrap_up === false
  ),
};
const cut = fieldNotesFilm(seen, null, options);

let picks: SlotPicks | null = null;
let usage: unknown = null;
if (!dry) {
  const result = await callAnthropicTool({
    apiKey: apiKey!,
    model: DIRECTOR_MODEL,
    maxTokens: 8192,
    system: buildFnPickSystemPrompt(fnLanguage(seen, language)),
    content: `Pick the words for this film:\n${
      JSON.stringify(
        buildFnPickInput(
          seen,
          cut.skeleton,
          cut.slots,
          analyses,
          (iso, item) => localClock(iso, seen, item),
        ),
      )
    }`,
    tool: pickFieldNotesLinesTool,
    label: "field_notes",
  });
  picks = parsePicks(result.input);
  usage = result.usage;
  if (!picks) {
    console.error("The answer isn't a list of picks:", result.input);
    Deno.exit(1);
  }
}
const film = fieldNotesFilm(seen, picks, options);
const content = film.content;
if (!content) {
  console.error("No film photos: no Field Notes film.");
  Deno.exit(1);
}
const at = (id: string) => {
  const p = seen.photos.find((x) => x.id === id);
  return p ? localClock(p.taken_at ?? p.created_at, seen, p) : null;
};
console.log(
  `${content.groups.length} day group(s): ${
    content.groups.map((g) => `${g.days.join("+")} ${g.place ?? "—"}`).join(
      " · ",
    )
  }\n${film.variant.variant}: ${film.variant.reason}\n` +
    `${film.shown.scenes} / ${film.shown.photos} photos in scenes · ` +
    `${film.seconds} s of ${film.limit_seconds} s\n` +
    `trims: ${film.trims.join(" · ") || "nothing"}\n` +
    `checks: ${
      film.checks.map((c) => `${c.ok ? "✓" : "✗"} ${c.rule}`).join(" · ")
    }\n`,
);
for (const s of content.scenes) {
  const photos = s.photo_ids.map((id) => {
    const p = seen.photos.find((x) => x.id === id);
    return p?.caption?.trim() ? `«${p.caption.trim()}»` : at(id) ?? id;
  });
  console.log(
    `${s.type.padEnd(9)} ${s.group === null ? "  " : `d${s.group + 1}`} ${
      String(s.beats).padStart(2)
    }b ${s.tod.padEnd(7)} ${s.title ? `“${s.title}” ` : ""}${
      s.line ? `“${s.line.text}” ` : ""
    }${photos.join(", ")}`,
  );
}
// Each slot: what plays and why, the director's pick, then its
// candidates — ✓ what plays, → what the director picked.
for (const r of film.report) {
  console.log(
    `\n${r.slot}  [${r.source}]  ${
      r.chosen.map((c) => c.text).join(" | ") || "—"
    }\n  ${r.reason}`,
  );
  if (r.pick?.free_title) console.log(`  free_title: ${r.pick.free_title}`);
  const chosen = new Set(r.chosen.map((c) => c.id));
  const picked = new Set(
    (r.pick?.ids ?? []).map((id) =>
      id.startsWith(`${r.slot}/`) ? id.slice(r.slot.length + 1) : id
    ),
  );
  for (const c of r.candidates) {
    const mark = `${chosen.has(c.id) ? "✓" : " "}${
      picked.has(c.id) ? "→" : " "
    }`;
    console.log(`  ${mark} ${String(c.score).padStart(4)}  ${c.text}`);
  }
}
console.log(`\nnotes shown nowhere: ${film.unlisted.length}`);
for (const n of film.unlisted) console.log(`  ${n.reason}: ${n.text}`);
if (!dry && out) {
  await Deno.writeTextFile(
    out,
    `${
      JSON.stringify(
        {
          recorded_at: new Date().toISOString(),
          model: DIRECTOR_MODEL,
          picks,
          usage,
        },
        null,
        2,
      )
    }\n`,
  );
  console.log(`${out}: ${Object.keys(picks!).length} picks`);
}
