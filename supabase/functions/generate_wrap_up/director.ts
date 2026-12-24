// The Director (#328, docs/design/wrap-up-film-v2-design.md, Part 1):
// photos (analysed, call 1) + notes + memory facts in, a validated film plan
// (call 2) out. Invalid plan → one retry with the problems fed back → a
// fallback record, and the film plays today's template.
//
// The result is stored as wrap_ups.director (a DirectorRecord). A plan that
// still matches the memory is merged into a draft's content as
// `plan_version: 2` + `plan`, next to everything the current player reads,
// so the current film keeps playing until the plan-driven player lands.
//
// The film's template is routed in code before the director runs (#433;
// facts over vibes since #507, film_template.ts) — the director can never
// change it. Every film is
// cut by code — Neon Night (#454), Golden Vows (#458), Sky Story (#463),
// Field Notes (#495): pages or chapters, scenes, length — and one call
// after the photo analysis only picks its words from code's candidates
// (pick_neon_lines, pick_golden_vows_lines, pick_sky_lines,
// pick_field_notes_lines); a pick that isn't in its
// slot's list takes code's top candidate. One AI call per film. Since
// #463 there is no classic plan call (emit_film_plan) and no call for the
// classic film's four lines: those come from the notes (code_lines.ts).
//
// Model: claude-sonnet-5 for every call.

import { localMs } from "./time_zones.ts";
import type { TripData } from "./gather.ts";
import { sortPhotosChronologically } from "./assemble.ts";
import { type FetchLike, logEvent, type LogLike } from "./anthropic.ts";
import {
  callAnthropicTool,
  type TokenUsage,
  type ToolDefinition,
} from "./anthropic_tool.ts";
import type { WrapUpLanguage } from "./language.ts";
import { WRAP_UP_LIMITS } from "./wrap_up_limits.ts";
import { skyPhotos } from "./sky_story.ts";
import { type SkySlotReport, skyStoryFilm } from "./sky_film.ts";
import {
  buildSkyPickInput,
  buildSkyPickSystemPrompt,
  pickSkyLinesTool,
  skyLanguage,
} from "./sky_slots.ts";
import { goldenVowsFilm, type GvSlotReport } from "./gv_film.ts";
import {
  buildGvPickInput,
  buildGvPickSystemPrompt,
  gvLanguage,
  pickGoldenVowsLinesTool,
} from "./gv_slots.ts";
import { type GvOccasionTrigger, gvVariety } from "./gv_skeleton.ts";
import { hash, parsePicks, type SlotPicks } from "./film_slots.ts";
import {
  buildNeonPickInput,
  buildNeonPickSystemPrompt,
  isPicksRecord,
  type NeonNightPicksRecord,
  type NnPicks,
  pickNeonLinesTool,
} from "./neon_slots.ts";
import { neonNightFilm, type NnSlotReport, nnVariety } from "./neon_film.ts";
import {
  type FilmRoute,
  type FilmTemplate,
  playedOf,
  routeFilm,
} from "./film_template.ts";
import { fieldNotesFilm, type FnSlotReport } from "./fn_film.ts";
import {
  buildFnPickInput,
  buildFnPickSystemPrompt,
  fnLanguage,
  pickFieldNotesLinesTool,
} from "./fn_slots.ts";
import { firstSnowFilm, type FsSlotReport } from "./fs_film.ts";
import { type SkSlotReport, sunkissedFilm } from "./sk_film.ts";
import {
  buildSkPickInput,
  buildSkPickSystemPrompt,
  pickSunkissedLinesTool,
} from "./sk_slots.ts";
import {
  buildFsPickInput,
  buildFsPickSystemPrompt,
  fsLanguage,
  pickFirstSnowLinesTool,
} from "./fs_slots.ts";
import { withFilmPhotos } from "./film_photos.ts";
import {
  analysePhotos,
  type ImageUrlSigner,
  loadCachedAnalysis,
  type PhotoAnalysis,
  photosNeedingAnalysis,
  plannablePhotos,
  saveAnalysis,
} from "./photo_analysis.ts";

// deno-lint-ignore no-explicit-any
type SupabaseClient = any;

export const DIRECTOR_MODEL = "claude-sonnet-5";
// Claude Sonnet 5 list price, USD per million tokens — the inspector's
// cost estimate only.
const PRICE_PER_MTOK = { input: 2, output: 10 };
const PLAN_MAX_TOKENS = 8192;
const PLAN_ATTEMPTS = 2;
// Below this many analysed photos there's nothing for a director to shape.
export const MIN_PLANNABLE_PHOTOS = 6;
// When the director runs again on its own: directorIsStale (#596,
// docs/film-refresh-rules.md); how often: refresh_budget.ts.
// The director's rules (#398: logical days, excerpts, chronology; #433:
// the template from vibes; #454 / #458: Neon Night and Golden Vows pick
// from code's lists; #460: Golden Vows' new pages and slot lists;
// #461: photo and note times on their own place's clock; #463: Sky Story
// picks from code's lists, no classic plan call; #468: the Journal day
// is the film's day; #469: readable clauses of run-on notes, headlines
// that match their page; #508: First Snow picks from code's lists; #562:
// Sunkissed's scenes follow the trip's chapters, so its slots moved;
// #569: every film's note-line candidates are filtered and cut anew). A
// record made under older rules runs again once, within the day's budget
// (refresh_budget.ts).
export const DIRECTOR_VERSION = 18;

export type DirectorCall = TokenUsage & {
  call: "analysis" | "plan" | "section";
};

export interface DirectorRecord {
  // DIRECTOR_VERSION when it ran; absent = before #398.
  director_version?: number;
  // "planned": the director's picks came back (#463: Sky Story; Golden
  // Vows and Neon Night keep "fallback", as before — the word was the
  // classic plan's).
  status: "planned" | "fallback";
  // Before #463: the classic plan (emit_film_plan). No longer written or
  // read.
  plan?: unknown;
  // Why the plan fell back (or what the first attempt got wrong).
  problems: string[];
  attempts: number;
  model: string;
  ran_at: string;
  photos: {
    plannable: number;
    analysed_now: number;
    cached: number;
    failed: number;
  };
  // Photos that couldn't be analysed this run — not required by the
  // "Always" rule when the stored plan is checked again.
  failed_ids: string[];
  // id → storage path of every photo the plan could use (inspector
  // thumbnails).
  photo_paths: Record<string, string>;
  // Before #463: the director's own Sky Story pages. No longer read.
  sky_story?: unknown;
  // Sky Story's words (#463): the director's picks by slot, or null (code
  // picks every slot); every slot when it ran, what the film gave up for
  // its length, its photos on pages and the notes on no page (Plan
  // inspector).
  sky?: { picks_version: 2; picks: SlotPicks } | null;
  sky_slots?: SkySlotReport[];
  sky_trims?: string[];
  sky_shown?: { pages: number; photos: number };
  sky_unlisted?: { note_id: string; text: string; reason: string }[];
  sky_problems?: string[];
  // Golden Vows' words (#458): the director's picks by slot, or null
  // (code picks every slot). Records before #458 hold a whole section
  // here; it is no longer read (DIRECTOR_VERSION 6 re-runs them).
  golden_vows?: { picks_version: 2; picks: SlotPicks } | unknown | null;
  golden_vows_problems?: string[];
  // Every Golden Vows slot when it ran (#458, Plan inspector), what the
  // album gave up for its length, its photos on pages, the notes on no
  // page and why, and the word that made it a wedding (or null).
  gv_slots?: GvSlotReport[];
  gv_trims?: string[];
  gv_shown?: { pages: number; photos: number };
  gv_unlisted?: { note_id: string; text: string; reason: string }[];
  gv_trigger?: GvOccasionTrigger | null;
  // Neon Night's words (#454): the director's picks by slot, or null
  // (code picks every slot). Records before #454 hold a whole plan here;
  // it is no longer read (DIRECTOR_VERSION 5 re-runs them).
  neon_night?: NeonNightPicksRecord | unknown | null;
  // Every Neon slot when it ran (#454, Plan inspector): its candidates,
  // the director's pick, what plays and why.
  neon_slots?: NnSlotReport[];
  neon_night_problems?: string[];
  // Field Notes' words (#495): the director's picks by slot, or null (code
  // picks every slot); every slot when it ran, what the film gave up for
  // its rhythm and length, its photos in scenes, the notes shown nowhere,
  // route or camp and why, and the spec's rule checks (Plan inspector).
  field_notes?: { picks_version: 2; picks: SlotPicks } | null;
  field_notes_source?: "director" | "code";
  field_notes_repairs?: string[];
  fn_slots?: FnSlotReport[];
  fn_trims?: string[];
  fn_shown?: { scenes: number; photos: number };
  fn_unlisted?: { note_id: string; text: string; reason: string }[];
  fn_variant?: { variant: "route" | "camp"; reason: string };
  fn_checks?: { rule: string; ok: boolean; note?: string }[];
  // First Snow's words (#508): the director's picks by slot, or null (code
  // picks every slot); every slot when it ran, what the film gave up for
  // its length, its photos in scenes, the notes shown nowhere, footprints
  // or snowfall and why, the rule checks, its reveals and the cuts the
  // planner tried (Plan inspector).
  first_snow?: { picks_version: 2; picks: SlotPicks } | null;
  // Sunkissed (#551): code cuts it; since #557 the director picks its
  // openers', captions' and note pages' words by id (null: code picks
  // every slot); every slot, the rule checks, why a feature scene is in
  // or out, its photos in scenes, length and how many note words show.
  sunkissed?: { picks_version: 2; picks: SlotPicks } | null;
  sunkissed_source?: "director" | "code";
  sunkissed_repairs?: string[];
  sk_slots?: SkSlotReport[];
  sk_note_words?: number;
  sk_checks?: { rule: string; ok: boolean; note?: string }[];
  sk_features?: Record<string, string>;
  sk_shown?: { scenes: number; photos: number };
  sk_seconds?: number;
  first_snow_source?: "director" | "code";
  first_snow_repairs?: string[];
  fs_slots?: FsSlotReport[];
  fs_trims?: string[];
  fs_shown?: { scenes: number; photos: number };
  fs_unlisted?: { note_id: string; text: string; reason: string }[];
  fs_variant?: { variant: "footprints" | "snowfall"; reason: string };
  fs_checks?: { rule: string; ok: boolean; note?: string }[];
  fs_reveals?: number;
  // No cut fit 75 s: the plan shortened or went, and photos played below
  // the coverage rule ("Coverage below rule: 26/30, film too long"); null otherwise.
  fs_fallback?: {
    quests_removed: number;
    plan_dropped: boolean;
    photos_below_coverage: number;
  } | null;
  // The tempos tried, slowest first, and the rules each broke (#557).
  fs_tempos?: { bpm: number; ok: boolean; why: string[] }[];
  fs_runs?: {
    group: number;
    short: boolean;
    seconds: number;
    score: number;
    chosen: boolean;
  }[];
  // The played film's scene choices (#503, Plan inspector): per scene,
  // which types fitted its photos and why this one.
  scene_variety?: string[];
  // Before #433: which occasion film the plan call chose. Kept so older
  // records still read.
  special_film?: string | null;
  // The film this memory plays (#433: from its vibes; #507: routed from
  // its facts). A record whose template isn't the memory's route runs
  // again (directorIsStale).
  template?: FilmTemplate;
  // The route that chose it and why (#507, Plan inspector).
  route?: FilmRoute;
  // The section call's attempts, when one ran.
  section_attempts?: number;
  // Where the played section came from (#433): the director's, repaired,
  // or built by code — and every repair with its reason (Plan inspector).
  golden_vows_source?: "director" | "code";
  golden_vows_repairs?: string[];
  neon_night_source?: "director" | "code";
  neon_night_repairs?: string[];
  // id → orientation of every analysed photo: Golden Vows' chapter
  // layouts.
  orientations?: Record<string, string>;
  // id → hero_score of every analysed photo, so code-built pages can still
  // pick strong heroes.
  hero_scores?: Record<string, number>;
  // The days with photos when it ran, and how many times it has run for
  // this memory (set by the handler; run_count is for the inspector only,
  // the budget is refresh_budget.ts since #596).
  photo_days?: string[];
  run_count?: number;
  // What it could choose from when it ran (#596, set by the handler): a
  // change here makes it look again (directorIsStale).
  inputs?: DirectorInputs;
  usage: {
    calls: DirectorCall[];
    input_tokens: number;
    output_tokens: number;
    estimated_usd: number;
  };
}

export interface DirectorDeps {
  client: SupabaseClient;
  apiKey: string;
  fetchImpl?: FetchLike;
  log?: LogLike;
  now?: () => Date;
  // Overridable in tests.
  signImageUrls?: ImageUrlSigner;
  // Whether a route to First Snow plays it (#508): its flag, unless set —
  // tests and the recorder run it while the flag is off.
  firstSnow?: boolean;
  sunkissed?: boolean;
}

type Photo = TripData["photos"][number];

function summariseUsage(calls: DirectorCall[]): DirectorRecord["usage"] {
  const input = calls.reduce((s, c) => s + c.input_tokens, 0);
  const output = calls.reduce((s, c) => s + c.output_tokens, 0);
  const usd = (input * PRICE_PER_MTOK.input + output * PRICE_PER_MTOK.output) /
    1_000_000;
  return {
    calls,
    input_tokens: input,
    output_tokens: output,
    estimated_usd: Math.round(usd * 10000) / 10000,
  };
}

// A film's words (#454, #458): one call over code's cut film and its
// slots; a retry only when the call itself fails. Null = no picks (code
// picks every slot).
async function pickLines(
  deps: DirectorDeps,
  calls: DirectorCall[],
  tripId: string,
  film:
    | "neon_night"
    | "golden_vows"
    | "sky_story"
    | "field_notes"
    | "first_snow"
    | "sunkissed",
  call: { system: string; input: unknown; tool: ToolDefinition },
): Promise<{ picks: SlotPicks | null; problems: string[]; attempts: number }> {
  const log = deps.log ?? console.error;
  const problems: string[] = [];
  let attempts = 0;
  for (let attempt = 1; attempt <= PLAN_ATTEMPTS; attempt++) {
    attempts = attempt;
    try {
      const result = await callAnthropicTool({
        apiKey: deps.apiKey,
        model: DIRECTOR_MODEL,
        maxTokens: PLAN_MAX_TOKENS,
        system: call.system,
        content: `Pick the words for this film:\n${JSON.stringify(call.input)}`,
        tool: call.tool,
        label: film,
        fetchImpl: deps.fetchImpl,
        log,
      });
      calls.push({ ...result.usage, call: "section" });
      const picks = parsePicks(result.input);
      if (picks) return { picks, problems: [], attempts };
      problems.push(`${call.tool.name}: not a list of picks`);
    } catch (err) {
      problems.push(`${film} call failed: ${(err as Error).message}`);
    }
    logEvent(log, "director_section_invalid", {
      trip_id: tripId,
      film,
      attempt,
      problems: problems.slice(-1),
    });
  }
  return { picks: null, problems, attempts };
}

// What the inspector lists as put right (#454): each slot where the
// director's pick didn't hold.
function pickRepairs(
  report: readonly (
    | NnSlotReport
    | GvSlotReport
    | SkySlotReport
    | FnSlotReport
    | FsSlotReport
    | SkSlotReport
  )[],
): string[] {
  return report.filter((r) => r.pick && r.source === "code").map((r) =>
    `${r.slot}: ${r.reason}`
  );
}

// Runs the director for one memory. Never throws: anything that goes wrong
// becomes a fallback record, so the film always plays.
export async function runDirector(
  deps: DirectorDeps,
  tripId: string,
  tripData: TripData,
  language: WrapUpLanguage,
  route: FilmRoute = routeFilm(tripData),
  // A memory routed just now (#507): routed again once its photos are
  // analysed, before any words are picked, as the winter facts read what
  // the photos show. Picking for the pre-analysis route spent a second run
  // on the next open (#596).
  { reroute = false }: { reroute?: boolean } = {},
): Promise<DirectorRecord> {
  const log = deps.log ?? console.error;
  const calls: DirectorCall[] = [];
  // Routed in code (#433, #507), and again after analysis on a fresh
  // route; never changed by the director.
  let template = playedOf(route, deps.firstSnow, deps.sunkissed);
  const record: DirectorRecord = {
    director_version: DIRECTOR_VERSION,
    template,
    route,
    status: "fallback",
    problems: [],
    attempts: 0,
    model: DIRECTOR_MODEL,
    ran_at: (deps.now?.() ?? new Date()).toISOString(),
    photos: { plannable: 0, analysed_now: 0, cached: 0, failed: 0 },
    failed_ids: [],
    photo_paths: {},
    sky: null,
    sky_problems: [],
    golden_vows: null,
    golden_vows_problems: [],
    neon_night: null,
    neon_night_problems: [],
    orientations: {},
    hero_scores: {},
    photo_days: photoDaysOf(tripData),
    usage: summariseUsage(calls),
  };

  try {
    const candidates = plannablePhotos(tripData);
    const cached = await loadCachedAnalysis(deps.client, tripId);
    const toAnalyse = photosNeedingAnalysis(candidates, cached);
    const run = await analysePhotos({
      client: deps.client,
      apiKey: deps.apiKey,
      model: DIRECTOR_MODEL,
      fetchImpl: deps.fetchImpl,
      log,
      signImageUrls: deps.signImageUrls,
    }, toAnalyse);
    calls.push(...run.usage.map((u) => ({ ...u, call: "analysis" as const })));
    try {
      await saveAnalysis(
        deps.client,
        tripId,
        toAnalyse,
        run.analysed,
        DIRECTOR_MODEL,
      );
    } catch (err) {
      // The plan can still be made from this run's results.
      logEvent(log, "director_cache_save_failed", {
        trip_id: tripId,
        detail: (err as Error).message,
      });
    }

    const analyses = new Map<string, PhotoAnalysis>();
    for (const photo of candidates) {
      const row = cached.get(photo.id);
      if (row && row.storage_path === photo.storage_path) {
        analyses.set(photo.id, row);
      }
    }
    for (const a of run.analysed) analyses.set(a.photo_id, a);

    if (reroute) {
      route = routeFilm({
        ...tripData,
        photos: tripData.photos.map((p) => {
          const a = analyses.get(p.id);
          return a ? { ...p, summary: a.summary } : p;
        }),
      });
      template = playedOf(route, deps.firstSnow, deps.sunkissed);
      record.template = template;
      record.route = route;
    }

    // Every analysed photo's score: they pick the film's photos, here and
    // again when the content is built (code-built Sky pages use them too).
    record.hero_scores = Object.fromEntries(
      [...analyses].map(([id, a]) => [id, a.hero_score]),
    );
    // Only the film's photos (#433): Always picks, else the best up to 60.
    const film = withFilmPhotos(tripData, record.hero_scores);
    const inFilm = new Set(
      film.photos.filter((p) => p.use_in_wrap_up !== false).map((p) => p.id),
    );
    const usable = sortPhotosChronologically(
      candidates.filter((p) => analyses.has(p.id) && inFilm.has(p.id)),
    );
    record.failed_ids = run.failedIds;
    record.photos = {
      plannable: usable.length,
      analysed_now: run.analysed.length,
      cached: candidates.length - toAnalyse.length,
      failed: run.failedIds.length,
    };
    record.photo_paths = Object.fromEntries(
      usable.map((p) => [p.id, p.storage_path]),
    );
    record.orientations = Object.fromEntries(
      usable.map((p) => [p.id, analyses.get(p.id)!.orientation]),
    );

    // The sections may use only analysed photos, so the director never
    // picks one it hasn't seen (unanalysed Always picks aren't required).
    const seen = {
      ...film,
      photos: film.photos.filter((p) =>
        analyses.has(p.id) || p.use_in_wrap_up === false
      ).map((p) =>
        analyses.has(p.id) ? { ...p, summary: analyses.get(p.id)!.summary } : p
      ),
    };
    if (usable.length < MIN_PLANNABLE_PHOTOS) {
      record.problems = [
        `only ${usable.length} analysed photos, a plan needs at least ${MIN_PLANNABLE_PHOTOS}`,
      ];
      record.sky_problems = record.problems;
      if (template === "golden_vows") {
        record.golden_vows_source = "code";
        record.golden_vows_repairs = [
          ...record.problems,
          "the film plays code's plan",
        ];
      } else if (template === "neon_night") {
        record.neon_night_source = "code";
        record.neon_night_repairs = [
          ...record.problems,
          "the film plays code's plan",
        ];
      } else if (template === "field_notes") {
        record.field_notes_source = "code";
        record.field_notes_repairs = [
          ...record.problems,
          "the film plays code's words",
        ];
      } else if (template === "sunkissed") {
        record.sunkissed_source = "code";
        record.sunkissed_repairs = [
          ...record.problems,
          "the film plays code's words",
        ];
      } else if (template === "first_snow") {
        record.first_snow_source = "code";
        record.first_snow_repairs = [
          ...record.problems,
          "the film plays code's words",
        ];
      }
      return record;
    }

    if (template === "sunkissed") {
      // Code cuts the film; one call picks its words by id (#557).
      const options = {
        heroScores: record.hero_scores,
        summaries: new Map([...analyses].map(([id, a]) => [id, a.summary])),
        language,
      };
      const cut = sunkissedFilm(seen, options);
      const outcome = cut.cut && cut.slots.length > 0
        ? await pickLines(deps, calls, tripId, "sunkissed", {
          system: buildSkPickSystemPrompt(fsLanguage(seen, language)),
          input: buildSkPickInput(
            seen,
            cut.cut,
            cut.slots,
            analyses,
            (iso, item) => localClock(iso, seen, item),
          ),
          tool: pickSunkissedLinesTool,
        })
        : { picks: null, problems: ["no slots to pick"], attempts: 0 };
      record.section_attempts = outcome.attempts;
      const played = sunkissedFilm(seen, { ...options, picks: outcome.picks });
      record.sunkissed = outcome.picks
        ? { picks_version: 2, picks: outcome.picks }
        : null;
      record.sk_slots = played.report;
      record.sk_note_words = played.note_words;
      record.sunkissed_source = outcome.picks ? "director" : "code";
      record.sunkissed_repairs = outcome.picks
        ? pickRepairs(played.report)
        : [...outcome.problems, "code picked every slot"];
      record.sk_checks = played.checks;
      record.sk_features = played.features;
      record.sk_shown = played.shown;
      record.sk_seconds = played.seconds;
      // Sky Story's words are code's (no call): the app's safety net.
      record.sky_problems = [`${template} memory: code-picked words`];
      return record;
    }

    if (template === "first_snow") {
      // Code cuts the film; one call picks its words (#508).
      const options = {
        heroScores: record.hero_scores,
        summaries: new Map([...analyses].map(([id, a]) => [id, a.summary])),
        language,
      };
      const cut = firstSnowFilm(seen, null, options);
      const outcome = await pickLines(deps, calls, tripId, "first_snow", {
        system: buildFsPickSystemPrompt(fsLanguage(seen, language)),
        input: buildFsPickInput(
          seen,
          cut.cut!,
          cut.slots,
          analyses,
          (iso, item) => localClock(iso, seen, item),
        ),
        tool: pickFirstSnowLinesTool,
      });
      record.section_attempts = outcome.attempts;
      const played = firstSnowFilm(seen, outcome.picks, options);
      record.first_snow = outcome.picks
        ? { picks_version: 2, picks: outcome.picks }
        : null;
      record.fs_slots = played.report;
      record.fs_trims = played.trims;
      record.fs_shown = played.shown;
      record.fs_unlisted = played.unlisted;
      record.fs_variant = played.variant;
      record.fs_checks = played.checks;
      record.fs_reveals = played.reveals;
      record.fs_runs = played.runs;
      record.fs_fallback = played.fallback;
      record.fs_tempos = played.tempos;
      record.scene_variety = played.variety;
      record.first_snow_source = outcome.picks ? "director" : "code";
      record.first_snow_repairs = outcome.picks
        ? pickRepairs(played.report)
        : [...outcome.problems, "code picked every slot"];
      // Sky Story's words are code's (no call): the app's safety net.
      record.sky_problems = [`${template} memory: code-picked words`];
      return record;
    }

    if (template === "field_notes") {
      // Code cuts the film; one call picks its words (#495).
      const options = {
        heroScores: record.hero_scores,
        orientations: record.orientations,
        summaries: new Map([...analyses].map(([id, a]) => [id, a.summary])),
        language,
      };
      const cut = fieldNotesFilm(seen, null, options);
      const outcome = await pickLines(deps, calls, tripId, "field_notes", {
        system: buildFnPickSystemPrompt(fnLanguage(seen, language)),
        input: buildFnPickInput(
          seen,
          cut.skeleton,
          cut.slots,
          analyses,
          (iso, item) => localClock(iso, seen, item),
        ),
        tool: pickFieldNotesLinesTool,
      });
      record.section_attempts = outcome.attempts;
      const played = fieldNotesFilm(seen, outcome.picks, options);
      record.field_notes = outcome.picks
        ? { picks_version: 2, picks: outcome.picks }
        : null;
      record.fn_slots = played.report;
      record.fn_trims = played.trims;
      record.fn_shown = played.shown;
      record.fn_unlisted = played.unlisted;
      record.fn_variant = played.variant;
      record.fn_checks = played.checks;
      record.scene_variety = played.variety;
      record.field_notes_source = outcome.picks ? "director" : "code";
      record.field_notes_repairs = outcome.picks
        ? pickRepairs(played.report)
        : [...outcome.problems, "code picked every slot"];
      // Sky Story's words are code's (no call): the app plays them until
      // the Field Notes player ships (#494), and after as its safety net.
      record.sky_problems = [`${template} memory: code-picked words`];
      return record;
    }

    if (template === "neon_night") {
      // Code cuts the film; one call picks its words (#454).
      const cut = neonNightFilm(seen, null, record.hero_scores);
      const outcome = await pickLines(deps, calls, tripId, "neon_night", {
        system: buildNeonPickSystemPrompt(language),
        input: buildNeonPickInput(
          seen,
          cut.chapters,
          cut.slots,
          analyses,
          (iso, item) => localClock(iso, seen, item),
        ),
        tool: pickNeonLinesTool,
      });
      record.section_attempts = outcome.attempts;
      const played = neonNightFilm(seen, outcome.picks, record.hero_scores);
      record.neon_night = outcome.picks
        ? { picks_version: 2, picks: outcome.picks }
        : null;
      record.neon_slots = played.report;
      record.scene_variety = nnVariety(played.chapters);
      record.neon_night_source = outcome.picks ? "director" : "code";
      record.neon_night_repairs = outcome.picks
        ? pickRepairs(played.report)
        : [...outcome.problems, "code picked every slot"];
      record.sky_problems = [`${template} memory: code-picked words`];
      return record;
    }

    if (template === "golden_vows") {
      // Code cuts the album; one call picks its words (#458).
      const options = {
        heroScores: record.hero_scores,
        orientations: record.orientations,
        summaries: new Map([...analyses].map(([id, a]) => [id, a.summary])),
        language,
      };
      const cut = goldenVowsFilm(seen, null, options);
      const outcome = await pickLines(deps, calls, tripId, "golden_vows", {
        system: buildGvPickSystemPrompt(
          gvLanguage(seen, language),
          cut.skeleton.occasion,
        ),
        input: buildGvPickInput(
          seen,
          cut.skeleton,
          cut.slots,
          analyses,
          (iso, item) => localClock(iso, seen, item),
        ),
        tool: pickGoldenVowsLinesTool,
      });
      record.section_attempts = outcome.attempts;
      const played = goldenVowsFilm(seen, outcome.picks, options);
      record.golden_vows = outcome.picks
        ? { picks_version: 2, picks: outcome.picks }
        : null;
      record.gv_slots = played.report;
      record.scene_variety = gvVariety(played.skeleton);
      record.gv_trims = played.trims;
      record.gv_shown = played.shown;
      record.gv_unlisted = played.unlisted;
      record.gv_trigger = played.trigger;
      record.golden_vows_source = outcome.picks ? "director" : "code";
      record.golden_vows_repairs = outcome.picks
        ? pickRepairs(played.report)
        : [...outcome.problems, "code picked every slot"];
      // Sky Story's words are code's (no call): the app's safety net if
      // the chosen film fails while it plays.
      record.sky_problems = [`${template} memory: code-picked words`];
      return record;
    }

    // A Sky Story memory: code cuts the pages; one call picks their
    // words (#463).
    const options = {
      heroScores: record.hero_scores,
      summaries: new Map([...analyses].map(([id, a]) => [id, a.summary])),
      language,
    };
    const cut = skyStoryFilm(seen, null, options);
    const outcome = await pickLines(deps, calls, tripId, "sky_story", {
      system: buildSkyPickSystemPrompt(skyLanguage(seen, language)),
      input: buildSkyPickInput(
        seen,
        cut.skeleton,
        cut.slots,
        analyses,
        (iso, item) => localClock(iso, seen, item),
      ),
      tool: pickSkyLinesTool,
    });
    record.attempts = outcome.attempts;
    const played = skyStoryFilm(seen, outcome.picks, options);
    record.status = outcome.picks ? "planned" : "fallback";
    record.sky = outcome.picks
      ? { picks_version: 2, picks: outcome.picks }
      : null;
    record.sky_slots = played.report;
    record.sky_trims = played.trims;
    record.sky_shown = played.shown;
    record.sky_unlisted = played.unlisted;
    record.problems = outcome.problems;
    record.sky_problems = outcome.picks
      ? pickRepairs(played.report)
      : [...outcome.problems, "code picked every slot"];
  } catch (err) {
    record.problems = [`director failed: ${(err as Error).message}`];
    record.sky_problems = record.problems;
    record.golden_vows_problems = record.problems;
    record.neon_night_problems = record.problems;
  } finally {
    record.usage = summariseUsage(calls);
    logEvent(log, "director_usage", {
      trip_id: tripId,
      status: record.status,
      attempts: record.attempts,
      ...record.photos,
      input_tokens: record.usage.input_tokens,
      output_tokens: record.usage.output_tokens,
      estimated_usd: record.usage.estimated_usd,
    });
  }
  return record;
}

// Whether a run gave the film it plays any AI picks (#622): a run that
// didn't (every call failed or came back unusable, too few analysed
// photos, or it failed outright) gives its daily refresh back. The film
// then plays code's words, as it did.
export function directorGavePicks(record: DirectorRecord): boolean {
  switch (record.template) {
    case "golden_vows":
      return record.golden_vows_source === "director";
    case "neon_night":
      return record.neon_night_source === "director";
    case "field_notes":
      return record.field_notes_source === "director";
    case "first_snow":
      return record.first_snow_source === "director";
    case "sunkissed":
      return record.sunkissed_source === "director";
    default:
      // Sky Story (and records from before templates were stored).
      return record.sky != null;
  }
}

// Why a run gave the film no picks (#622, logged so analysis problems
// show): it failed outright, too few photos were analysed to plan, or no
// pick call came back usable. Null when it gave picks.
export type DirectorFailure = "crash" | "too_few_photos" | "no_word_picks";

export function directorFailure(
  record: DirectorRecord,
): DirectorFailure | null {
  if (directorGavePicks(record)) return null;
  if (record.problems.some((p) => p.startsWith("director failed:"))) {
    return "crash";
  }
  if (record.photos.plannable < MIN_PLANNABLE_PHOTOS) return "too_few_photos";
  return "no_word_picks";
}

export function isDirectorRecord(value: unknown): value is DirectorRecord {
  if (typeof value !== "object" || value === null) return false;
  const r = value as Record<string, unknown>;
  return (r.status === "planned" || r.status === "fallback") &&
    Array.isArray(r.problems) && Array.isArray(r.failed_ids ?? []);
}

// The days with a photo the film could show, sorted. When they change, the
// director's pages no longer tell the whole memory (#345).
export function photoDaysOf(tripData: TripData): string[] {
  return [...new Set(skyPhotos(tripData).map((p) => p.day_date!))].sort();
}

// What the director could choose from (#596): each note's Journal day and
// words, and each photo's Journal day and caption. Their times are left
// out: a time change on the same day is re-sorted by code for free.
export interface DirectorInputs {
  // note id → 'day|hash of its text'
  notes: Record<string, string>;
  // photo id → 'day|hash of its caption' ('' for no day / no caption)
  photos: Record<string, string>;
}

export function directorInputsOf(tripData: TripData): DirectorInputs {
  const notes: Record<string, string> = {};
  for (const n of tripData.notes) {
    const id = n.id ?? `${n.day_date}:${n.created_at ?? ""}`;
    notes[id] = `${n.day_date}|${hash(n.content)}`;
  }
  const photos: Record<string, string> = {};
  for (const p of tripData.photos) {
    photos[p.id] = `${p.day_date ?? ""}|${hash(p.caption?.trim() ?? "")}`;
  }
  return { notes, photos };
}

// Whether the director should look again on the next open (#596,
// docs/film-refresh-rules.md): a new, edited or deleted note, a new or
// edited photo caption, a note or photo on another day, a new photo,
// another film template, or new
// picking rules (DIRECTOR_VERSION). Not a time change on the same day, a
// deleted photo, nor "Don't show": code rebuilds those for free. How often
// it may run is the budget's (refresh_budget.ts), not this.
export function directorIsStale(
  record: unknown,
  tripData: TripData,
  template?: FilmTemplate,
): boolean {
  if (!isDirectorRecord(record)) return false;
  if ((record.director_version ?? 1) < DIRECTOR_VERSION) return true;
  // Picked for another film (#507: a draft routed again): its words are
  // that film's, so it runs for this one.
  if (template && record.template && record.template !== template) {
    return true;
  }
  if (record.inputs) return inputsChanged(record.inputs, tripData);
  return legacyStale(record, tripData);
}

function inputsChanged(before: DirectorInputs, tripData: TripData): boolean {
  const now = directorInputsOf(tripData);
  const noteIds = Object.keys(now.notes);
  // A note new, edited, moved or deleted.
  if (noteIds.length !== Object.keys(before.notes).length) return true;
  if (noteIds.some((id) => before.notes[id] !== now.notes[id])) return true;
  // A photo new, on another day or with a new caption; a deleted one
  // needs no new words.
  return Object.entries(now.photos).some(([id, value]) =>
    !(id in before.photos) || before.photos[id] !== value
  );
}

// A record from before #596 (no inputs): the rules it was made under, a
// film photo it never saw or other photo days. Its next run stores inputs.
function legacyStale(record: DirectorRecord, tripData: TripData): boolean {
  const seen = record.photo_paths;
  if (seen) {
    const failed = new Set(record.failed_ids ?? []);
    const known = Object.keys(seen).length;
    const unseen = tripData.photos.some((p) =>
      p.use_in_wrap_up !== false && !(p.id in seen) && !failed.has(p.id)
    );
    if (unseen && known > 0 && known < WRAP_UP_LIMITS.maxFilmPhotos) {
      return true;
    }
  }
  const before = record.photo_days;
  if (!before) return false;
  const now = photoDaysOf(tripData);
  return before.length !== now.length || before.some((d, i) => d !== now[i]);
}

// The Sky Story words a memory plays now (#463): the director's stored
// picks, re-applied by id to the pages code cuts from the memory as it is
// now (a gone or reworded line takes code's top candidate), else none.
// Records before #463 held whole pages: not read. A Golden Vows or Neon
// Night memory's Sky Story (the safety net) is always code's.
export function currentSkyStory(
  record: unknown,
): { picks: SlotPicks | null; source: "director" | "code" } {
  const stored = isDirectorRecord(record) ? record.sky ?? null : null;
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director" }
    : { picks: null, source: "code" };
}

// The Golden Vows words a Golden Vows memory plays now (#458): the
// director's stored picks, re-applied by id to the album code cuts from
// the memory as it is now (a gone or reworded line takes code's top
// candidate), else none. Records before #458 held a whole section: not
// read. The summaries carry the photo that made it a wedding when it ran
// (a photo's summary is only known then).
export function currentGoldenVows(
  record: unknown,
): {
  picks: SlotPicks | null;
  source: "director" | "code";
  summaries: Map<string, string>;
} {
  const stored = isDirectorRecord(record) ? record.golden_vows ?? null : null;
  const trigger = isDirectorRecord(record) ? record.gv_trigger : null;
  const summaries = new Map(
    trigger?.source === "photo" ? [[trigger.id, trigger.word]] : [],
  );
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director", summaries }
    : { picks: null, source: "code", summaries };
}

// The Field Notes words a Field Notes memory plays now (#495): the
// director's stored picks, re-applied by id to the film code cuts from the
// memory as it is now (a gone or reworded line takes code's top
// candidate), else none (code picks every slot).
export function currentFieldNotes(
  record: unknown,
): { picks: SlotPicks | null; source: "director" | "code" } {
  const stored = isDirectorRecord(record) ? record.field_notes ?? null : null;
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director" }
    : { picks: null, source: "code" };
}

// The Sunkissed words a Sunkissed memory plays now (#557): the
// director's stored picks, re-applied by id to the film code cuts from the
// memory as it is now (a gone or reworded line takes code's top
// candidate), else none (code picks every slot).
export function currentSunkissed(
  record: unknown,
): { picks: SlotPicks | null; source: "director" | "code" } {
  const stored = isDirectorRecord(record) ? record.sunkissed ?? null : null;
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director" }
    : { picks: null, source: "code" };
}

// The First Snow words a First Snow memory plays now (#508): the
// director's stored picks, re-applied by id to the film code cuts from the
// memory as it is now (a gone or reworded line takes code's top
// candidate), else none (code picks every slot).
export function currentFirstSnow(
  record: unknown,
): { picks: SlotPicks | null; source: "director" | "code" } {
  const stored = isDirectorRecord(record) ? record.first_snow ?? null : null;
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director" }
    : { picks: null, source: "code" };
}

// The Neon Night words a Neon Night memory plays now (#454): the
// director's stored picks — re-applied by id to the film code cuts from
// the memory as it is now, so a gone or reworded line takes code's top
// candidate — else none (code picks every slot). Records before #454
// held a whole plan: not read.
export function currentNeonNight(
  record: unknown,
): { picks: NnPicks | null; source: "director" | "code" } {
  const stored = isDirectorRecord(record) ? record.neon_night ?? null : null;
  return isPicksRecord(stored)
    ? { picks: stored.picks, source: "director" }
    : { picks: null, source: "code" };
}

// [iso] as 'HH:MM' on the clock of [item]'s place (#461: its resolved
// offset), else the app's (TripData.utc_offset_minutes, #363); or null.
export function localClock(
  iso: string | null,
  tripData: TripData,
  item?: { utc_offset_minutes?: number | null },
): string | null {
  if (!iso) return null;
  const ms = Date.parse(iso);
  if (Number.isNaN(ms)) return null;
  const local = new Date(localMs(tripData, item ?? {}, iso));
  const two = (v: number) => String(v).padStart(2, "0");
  return `${two(local.getUTCHours())}:${two(local.getUTCMinutes())}`;
}
