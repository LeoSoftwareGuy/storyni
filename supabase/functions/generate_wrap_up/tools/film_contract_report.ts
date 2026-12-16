// Prints which templates break the film contract (#561), rule by rule,
// with a few examples each.
//   deno run --allow-read tools/film_contract_report.ts [template…] [--random N]
import {
  CONTRACT_RULES,
  CONTRACT_TEMPLATES,
  type ContractTemplate,
  runContract,
  type Violation,
} from "../film_contract.ts";
import { namedMemories, randomMemories } from "../film_contract_fixtures.ts";

const args = [...Deno.args];
const at = args.indexOf("--random");
const random = at >= 0 ? Number(args.splice(at, 2)[1]) : 100;
const only = args.filter((a) => !a.startsWith("--")) as ContractTemplate[];
const templates = only.length ? only : CONTRACT_TEMPLATES;
const memories = [...namedMemories(), ...randomMemories(random)];

for (const t of templates) {
  const started = performance.now();
  const all: Violation[] = [];
  let films = 0;
  for (const m of memories) {
    try {
      const { film, violations } = runContract(t, m);
      if (film) films++;
      all.push(...violations);
    } catch (e) {
      all.push({
        template: t,
        memory: m.name,
        rule: "crash",
        detail: String(e).slice(0, 160),
      });
    }
  }
  const ms = performance.now() - started;
  console.log(
    `\n## ${t}: ${films} films, ${
      new Set(all.map((v) => v.memory)).size
    } with violations (${(ms / 1000).toFixed(1)} s)`,
  );
  for (const rule of [...CONTRACT_RULES, "crash"]) {
    const hits = all.filter((v) => v.rule === rule);
    const mems = new Set(hits.map((v) => v.memory));
    console.log(
      `- ${hits.length ? "FAIL" : "ok  "} ${rule}${
        hits.length ? `: ${mems.size} memories` : ""
      }`,
    );
    const named = hits.filter((v) => !v.memory.startsWith("random"));
    for (
      const v of [...named, ...hits].filter((v, i, a) => a.indexOf(v) === i)
        .slice(0, 4)
    ) {
      console.log(`    ${v.memory}: ${v.detail}`);
    }
  }
}
