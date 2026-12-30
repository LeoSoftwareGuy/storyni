// Request handling for generate_wrap_up (#93), separated from index.ts's
// Deno.serve bootstrap so it can be exercised in tests without starting a
// server. Auth guard + ownership check per docs/supabase.md.
//
// Draft vs frozen (#187): a published wrap-up is returned untouched. A draft
// is rebuilt from current data on every call. The classic film's four
// lines come from the notes (code_lines.ts, #463: no AI call); a kept
// film keeps the lines it was kept with.
//
// Rebuild (#294): `rebuild: true` on a kept wrap-up re-assembles its film
// from the current photos and picks, keeping its stored lines (no AI
// call) and its published_at. It's the user's explicit "Photos changed ·
// Rebuild film".
//
// Deleted words (#684): a film whose memory lost a note or a photo is
// marked (`words_deleted_at`, set by the database). A marked kept film is
// re-assembled the same way on any call, with lines from the notes that
// are left, and the mark cleared. Nothing else ever rewrites a kept film.
//
// Director (#328): when WRAP_UP_DIRECTOR_USER_IDS enables it for the caller,
// a draft's first build also runs the director (director.ts) and stores the
// run in wrap_ups.director. `director: "rerun"` runs it again (the dev
// Plan inspector). On a kept film a rerun writes only wrap_ups.director —
// a kept film's content is never touched by it.
//
// Sky Story (#345, #463): every draft with photos gets `content.sky`, the
// film's pages cut by code, with the director's stored picks for a Sky
// Story memory's words. The director is on for everyone unless switched
// off (director_flag.ts), and looks again on its own when what it can
// choose from changed (director.ts, directorIsStale), within a daily
// budget per memory and per user, behind a lock (#596, refresh_budget.ts,
// docs/film-refresh-rules.md).
//
// Golden Vows (#346): a draft also gets `content.golden_vows` when the
// director's section (a wedding, engagement, anniversary or date night)
// still fits the memory. The app plays it before Sky Story.
//
// Neon Night (#363): likewise `content.neon_night` for a party or a night
// out, from the director's section while it still fits. The app plays it
// after Golden Vows and before Sky Story. The app sends its UTC offset
// (`utc_offset_minutes`) so the director sees local photo times.
//
// Field Notes (#495): a Field Notes memory gets `content.field_notes`, cut
// by code with the director's stored picks.
//
// Storyni Director (#672, docs/storyni-director.md): the AI runs only for
// an account that turned it on. Off with no film yet: refused with
// `storyni_director_off`. Off with a film already made: it's rebuilt by
// code, with the words the AI picked before.
//
// Which film a draft plays is routed from its facts (#507,
// film_template.ts) when it's first built, stored as `content.film_route`
// and kept after that; kept films never change.

import { filmSecondsOf } from "./film_length.ts";
import { loadCachedAnalysis } from "./photo_analysis.ts";
import { gatherTripData, type TripData } from "./gather.ts";
import { localTimesOf, withLocalTimes } from "./time_zones.ts";
import { wrapUpMissing } from "./wrap_up_limits.ts";
import {
  FILM_TEMPLATES,
  type FilmRoute,
  filmRouteFor,
  type FilmTemplate,
  keptRouteFor,
  parsePreviewVibes,
  playedOf,
  routeFilm,
  storedRoute,
} from "./film_template.ts";
import { withFilmPhotos } from "./film_photos.ts";
import {
  assembleWrapUpContent,
  type MomentSlots,
  parseMomentSlots,
} from "./assemble.ts";
import {
  validateAiGeneratedFields,
} from "./classic_lines.ts";
import { codeAiFields } from "./code_lines.ts";
import { parseWrapUpLanguage, type WrapUpLanguage } from "./language.ts";
import { logEvent, type LogLike } from "./anthropic.ts";
import {
  localDay,
  type RefreshBudget,
  type RefreshClaim,
} from "./refresh_budget.ts";
import {
  currentFieldNotes,
  currentFirstSnow,
  currentGoldenVows,
  currentNeonNight,
  currentSkyStory,
  currentSunkissed,
  type DirectorFailure,
  directorFailure,
  directorInputsOf,
  directorIsStale,
  type DirectorRecord,
  isDirectorRecord,
} from "./director.ts";
import { type SkyFilm, skyStoryFilm } from "./sky_film.ts";
import { type GoldenVowsFilm, goldenVowsFilm } from "./gv_film.ts";
import { neonNightFilm } from "./neon_film.ts";
import { type FieldNotesFilm, fieldNotesFilm } from "./fn_film.ts";
import { type FirstSnowFilm, firstSnowFilm } from "./fs_film.ts";
import { sunkissedFilm } from "./sk_film.ts";
import { withMemoryName } from "./kept_name.ts";
import { chapterDaysOf, filmPreviewOf, memoryLastDay } from "./film_preview.ts";
import { type FilmAccess, type FilmAccessCheck } from "./film_access.ts";
import type {
  DirectorConsent,
  DirectorConsentCheck,
} from "./director_consent.ts";

// deno-lint-ignore no-explicit-any
type SupabaseClient = any;

export interface Deps {
  serviceClient: SupabaseClient;
  authClient: (authHeader: string) => SupabaseClient;
  // Defaults to `console.error` — see anthropic.ts's `[generate_wrap_up]`
  // log lines (#166).
  log?: LogLike;
  // Whether the account turned the Storyni Director on (#672). Required,
  // so no caller can forget it: without a "yes" nothing goes to Anthropic.
  directorConsent: DirectorConsentCheck;
  // The film's minimum photos and notes (#432). Defaults to the shared
  // WRAP_UP_LIMITS; tests of the film-building paths pass NO_MINIMUMS.
  minimums?: { photos: number; notes: number };
  // The accounts allowed a dev rerun (#647, WRAP_UP_DEV_USER_IDS).
  // Absent = nobody.
  isDevAccount?: (userId: string) => boolean;
  // The director (#328). Absent = off.
  director?: {
    isEnabledFor: (userId: string) => boolean;
    run: (
      tripId: string,
      tripData: TripData,
      language: WrapUpLanguage,
      // The memory's route (#507): the film the director picks words for.
      route: FilmRoute,
      // Route again after analysis (#596: a route made just now).
      options?: { reroute?: boolean },
    ) => Promise<DirectorRecord>;
  };
  // The director's daily budget and lock (#596). Absent = no limit, no
  // lock (tests of other rules).
  budget?: RefreshBudget;
  // The clock for the budget's day; defaults to now.
  now?: () => Date;
  // Film passes (#600): whether the memory's film is full or a preview.
  // A preview's film gets one director run, then code only. Absent = full
  // (tests of other rules).
  filmAccess?: FilmAccessCheck;
}

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}

export async function handleRequest(
  req: Request,
  deps: Deps,
): Promise<Response> {
  if (req.method !== "POST") {
    return json({ error: "method not allowed" }, 405);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return json({ error: "missing authorization" }, 401);
  }

  const body = await req.json().catch(() => ({}));
  const tripId = (body as Record<string, unknown>).trip_id;
  if (typeof tripId !== "string" || tripId.length === 0) {
    return json({ error: "trip_id is required" }, 400);
  }
  // The app's UI language (#250); older app versions send none → English.
  const language = parseWrapUpLanguage(
    (body as Record<string, unknown>).language,
  );
  const rebuild = (body as Record<string, unknown>).rebuild === true;
  // App builds that play 16 moments say so (#304); older ones get 8.
  const slots = parseMomentSlots(
    (body as Record<string, unknown>).moment_slots,
  );
  // The app's clock (#363); older app versions send none → UTC.
  const utcOffset = parseUtcOffset(
    (body as Record<string, unknown>).utc_offset_minutes,
  );
  // The dev Plan inspector's "Re-run director" (#328).
  const directorRerun = (body as Record<string, unknown>).director === "rerun";
  // "Which film would these vibes play?" (#628): the Journal's film-style
  // line and the edit sheet's "changes from X to Y". No build, no AI, no
  // write.
  const previewRaw = (body as Record<string, unknown>).route_preview;
  const previewVibes = previewRaw === undefined
    ? undefined
    : parsePreviewVibes(previewRaw);
  if (previewVibes === null) {
    return json({ error: "route_preview must be a list of vibes" }, 400);
  }

  const { data: userData, error: userError } = await deps.authClient(authHeader)
    .auth.getUser();
  if (userError || !userData?.user) {
    return json({ error: "invalid session" }, 401);
  }

  const { data: trip, error: tripError } = await deps.serviceClient
    .from("trips")
    .select("id, user_id, name")
    .eq("id", tripId)
    .maybeSingle();
  if (tripError) {
    return json({ error: `trip lookup failed: ${tripError.message}` }, 500);
  }
  if (!trip) {
    return json({ error: "trip not found" }, 404);
  }
  if (trip.user_id !== userData.user.id) {
    return json({ error: "forbidden" }, 403);
  }
  const directorOn = deps.director?.isEnabledFor(userData.user.id) ?? false;
  const userId: string = userData.user.id;
  if (directorRerun && !directorOn) {
    return json({
      error: "the director is not enabled for this account",
      code: "director_disabled",
    }, 403);
  }
  // A rerun is a dev tool and counts toward no limit: only dev accounts
  // (#647). The app shows it only in debug and Plan inspector builds.
  if (directorRerun && !(deps.isDevAccount?.(userId) ?? false)) {
    return json({
      error: "a director rerun is for dev accounts only",
      code: "dev_only",
    }, 403);
  }

  const { data: existing, error: existingError } = await deps.serviceClient
    .from("wrap_ups")
    .select(
      KEPT_COLUMNS,
    )
    .eq("trip_id", tripId)
    .maybeSingle();
  if (existingError) {
    return json(
      { error: `wrap-up lookup failed: ${existingError.message}` },
      500,
    );
  }
  if (previewVibes !== undefined) {
    return await previewRoute(
      deps,
      tripId,
      utcOffset,
      existing,
      previewVibes,
    );
  }

  // The account's permission for the AI (#672), dev reruns included.
  const consent = await directorConsentOf(deps, userId);
  if (directorRerun && consent !== "on") return directorRefused(consent);

  // Kept forever → frozen: never regenerated (#187), only rebuilt on the
  // user's explicit request (#294).
  if (existing?.published_at && existing.content) {
    if (directorRerun) {
      return await rerunKeptDirector(
        deps,
        tripId,
        userId,
        language,
        utcOffset,
        existing,
      );
    }
    if (rebuild || existing.words_deleted_at) {
      return await rebuildKept(
        deps,
        tripId,
        slots,
        existing,
        language,
        utcOffset,
      );
    }
    // Frozen, except for the memory's name (#484): a renamed kept memory
    // plays under its new name. Swapped on the way out, never stored.
    return json({
      content: withMemoryName(existing.content, trip.name),
      generated_at: existing.generated_at,
    }, 200);
  }

  // Everything below is a draft (or a first generation): the film is always
  // rebuilt from current data, so photo edits never leave it stale. So a
  // mark (#684) is cleared before the data is read: a delete from here on
  // sets it again.
  if (existing?.words_deleted_at) {
    const { error } = await deps.serviceClient
      .from("wrap_ups")
      .update({ words_deleted_at: null })
      .eq("trip_id", tripId)
      .is("published_at", null)
      .eq("words_deleted_at", existing.words_deleted_at);
    if (error) {
      return json({ error: `failed to save wrap-up: ${error.message}` }, 500);
    }
  }
  let tripData: TripData;
  try {
    tripData = await gatherLocal(deps, tripId, utcOffset);
  } catch (err) {
    return json({
      error: `failed to gather trip data: ${(err as Error).message}`,
    }, 500);
  }

  // Below the minimum (#432) there's no film to make — the Journal shows
  // what's missing instead. Only photos in the film count: "Don't show"
  // ones don't (#596). Checked before any AI call; kept films above are
  // never affected.
  const missing = wrapUpMissing(
    filmPhotoCount(tripData),
    tripData.notes.length,
    deps.minimums,
  );
  if (missing) {
    return json({
      error: "this memory doesn't have enough for a film yet",
      code: "not_eligible",
      missing,
      hidden: tripData.photos.length - filmPhotoCount(tripData),
    }, 422);
  }

  // No film without the Storyni Director (#672): a memory's first one waits
  // for the user to turn it on. One already made keeps playing.
  if (consent !== "on" && !existing?.content) return directorRefused(consent);

  // The classic film's lines, from the notes (#463).
  const aiFields = codeAiFields(tripData);

  // The film this memory plays (#507): routed from its facts when the film
  // is first built, then kept — routed again only for an older routing
  // version or new vibes. Never changed by the director.
  const routed = filmRouteFor(existing?.content, tripData);
  let route = routed.route;

  // The director runs once per memory on its own, again when what it can
  // choose from changed (directorIsStale), and on a dev rerun. A counted
  // run needs one of today's refreshes for the memory and the user, and
  // every run the memory's lock (#596). Without either the film is built
  // by code with the stored picks, and the AI catches up on a later open.
  let director: unknown = existing?.director ?? null;
  let directorRan = false;
  // Today's refreshes for this memory are used while it has changes
  // waiting: the player says they come tomorrow (#596).
  let refreshCapped = false;
  // Film passes (#600): a locked memory's film is a preview. It gets
  // exactly one director run (the real film, so the preview is the film
  // the user unlocks), then rebuilds by code only until it's unlocked. A
  // failed check fails closed: no AI, the film plays by code (#596's
  // rule). Dev reruns are never gated.
  const access = await filmAccessOf(deps, userId, tripId);
  const aiAllowed = consent === "on" &&
    (access === "full" ||
      (access === "preview" && !isDirectorRecord(director)));
  if (
    directorOn &&
    (directorRerun ||
      (aiAllowed &&
        (!isDirectorRecord(director) ||
          directorIsStale(director, tripData, playedOf(route)))))
  ) {
    const counted = !directorRerun;
    const { claim, day } = await claimRefresh(
      deps,
      tripId,
      userId,
      utcOffset,
      { counted },
    );
    if (claim === "ok") {
      // A failed run (#622) is logged with its reason, and a counted one
      // gives its refresh back, at most 3 times a memory a day (past that
      // it counts). The lock is freed either way.
      const failed = async (reason: DirectorFailure) => {
        const refunded = counted && deps.budget
          ? await deps.budget.refund({ tripId, userId, day })
          : false;
        logEvent(deps.log ?? console.error, "director_run_failed", {
          trip_id: tripId,
          user_id: userId,
          day,
          reason,
          counted,
          refunded,
        });
      };
      try {
        director = await runCounted(
          deps,
          tripId,
          tripData,
          language,
          director,
          route,
          { reroute: routed.fresh },
        );
      } catch (err) {
        await failed("crash");
        throw err;
      } finally {
        await deps.budget?.release(tripId);
      }
      const failure = directorFailure(director as DirectorRecord);
      if (failure) await failed(failure);
      directorRan = true;
      if (routed.fresh) {
        // Its photo analysis is new: the winter facts read it (#507). The
        // director routed again after it, before picking (#596).
        await attachSummaries(deps, tripId, tripData);
        route = (director as DirectorRecord).route ?? routeFilm(tripData);
      }
    } else if (directorRerun) {
      return claim === "unavailable"
        ? json({
          error: "the director's limits check failed",
          code: "director_budget_unavailable",
        }, 503)
        : json({
          error: "the director is already running for this memory",
          code: "director_busy",
        }, 409);
    } else {
      refreshCapped = claim === "memory_cap";
    }
  }

  const template = assembleWrapUpContent(tripData, aiFields, slots);
  // The film this memory plays (#507) — and the film's photos (at most 60).
  const played = playedOf(route);
  const heroScores = isDirectorRecord(director)
    ? director.hero_scores ?? {}
    : {};
  const film = withFilmPhotos(tripData, heroScores);
  const isSkyMemory = played === "sky_story";
  // Every memory with photos gets Sky Story pages: a Sky Story memory's
  // film (with the director's picks), and the app's safety net if another
  // film fails while it plays (code's words).
  const skyPicks = directorOn && isSkyMemory
    ? currentSkyStory(director)
    : { picks: null, source: "code" as const };
  const skyFilm = skyStoryFilm(film, skyPicks.picks, { heroScores, language });
  const sky = skyFilm.content;
  // The chosen film always plays (#433): the director's section, repaired,
  // else code's plan for the same film — also with the director off.
  const section = isSkyMemory
    ? { content: {}, report: skyReport(skyFilm, skyPicks.source) }
    : sectionContentFor(played, directorOn ? director : null, film, language);
  const start = tripData.trip.start_date ?? null;
  const content = {
    ...template,
    // The preview's end card (#600): chapter 2's first day and the
    // memory's last, for "Days 2–6 · 52 more seconds".
    preview: filmPreviewOf(
      chapterDaysOf(
        { ...(sky ? { sky } : {}), ...section.content },
        played,
        start,
        "gvChapterDays" in section ? section.gvChapterDays : undefined,
      ),
      memoryLastDay(start, tripData.trip.end_date ?? null),
    ),
    film_style: played,
    // The route that chose it (#507): kept, and why (Plan inspector).
    film_route: route,
    // How long the film plays (#434): the app fits its scenes to it.
    film_seconds: filmSecondsOf(film),
    // Each photo's and note's place clock (#461).
    local_times: localTimesOf(tripData),
    ...(sky ? { sky } : {}),
    ...section.content,
    ...(section.report ? { film_report: section.report } : {}),
  };
  const generatedAt = new Date().toISOString();
  const row = {
    content,
    generated_at: generatedAt,
    // The lines a film kept from this draft keeps.
    ai_fields: aiFields,
    ...(directorRan ? { director } : {}),
  };

  // Never delete-and-recreate, and never write over a wrap-up that was kept forever while this request ran.
  const { error: saveError } = existing
    ? await deps.serviceClient
      .from("wrap_ups")
      .update(row)
      .eq("trip_id", tripId)
      .is("published_at", null)
    : await deps.serviceClient
      .from("wrap_ups")
      .insert({ trip_id: tripId, ...row });
  if (saveError) {
    return json(
      { error: `failed to save wrap-up: ${saveError.message}` },
      500,
    );
  }

  return json({
    content,
    generated_at: generatedAt,
    // Film passes (#600): what the player plays, as the server saw it
    // (the app confirms with start_film when the film starts).
    access: access === "unavailable" ? "preview" : access,
    ...(directorRan ? { director } : {}),
    ...(refreshCapped ? { refresh_capped: true } : {}),
  }, 200);
}

// The account's Storyni Director answer (#672), or 'unavailable' when it
// couldn't be read (logged; treated as off, so nothing is sent).
async function directorConsentOf(
  deps: Deps,
  userId: string,
): Promise<DirectorConsent | "unavailable"> {
  try {
    return await deps.directorConsent(userId);
  } catch (e) {
    logEvent(deps.log ?? console.error, "director_consent_unavailable", {
      user_id: userId,
      error: String(e),
    });
    return "unavailable";
  }
}

// The app shows the Turn on sheet for `storyni_director_off`, and its
// usual Try again when the answer couldn't be read.
function directorRefused(consent: "off" | "unavailable"): Response {
  return consent === "off"
    ? json({
      error: "the Storyni Director is off for this account",
      code: "storyni_director_off",
    }, 403)
    : json({
      error: "the Storyni Director check failed",
      code: "director_consent_unavailable",
    }, 503);
}

// The memory's film access (#600): 'full' (unlocked or Pro), 'preview',
// or 'unavailable' when the check failed (logged; treated as locked, with
// no AI at all). No check wired = full.
async function filmAccessOf(
  deps: Deps,
  userId: string,
  tripId: string,
): Promise<FilmAccess | "unavailable"> {
  if (!deps.filmAccess) return "full";
  try {
    return await deps.filmAccess(userId, tripId);
  } catch (e) {
    logEvent(deps.log ?? console.error, "film_access_unavailable", {
      trip_id: tripId,
      error: String(e),
    });
    return "unavailable";
  }
}

// Claims a director run for [tripId] (#596): the lock, and for a counted
// run one of today's refreshes (the user's local day). A used cap is
// logged, so abuse can be spotted. No budget = always 'ok'.
async function claimRefresh(
  deps: Deps,
  tripId: string,
  userId: string,
  utcOffset: number | undefined,
  { counted }: { counted: boolean },
): Promise<{ claim: RefreshClaim; day: string }> {
  const day = localDay(deps.now?.() ?? new Date(), utcOffset);
  if (!deps.budget) return { claim: "ok", day };
  const claim = await deps.budget.claim({ tripId, userId, day, counted });
  if (claim === "memory_cap" || claim === "user_cap") {
    logEvent(deps.log ?? console.error, "director_cap_reached", {
      trip_id: tripId,
      user_id: userId,
      day,
      cap: claim,
    });
  }
  return { claim, day };
}

// The photos the film may show (#596): every photo but "Don't show" ones.
export function filmPhotoCount(tripData: TripData): number {
  return tripData.photos.filter((p) => p.use_in_wrap_up !== false).length;
}

// The film a kept wrap-up was kept as (#507: never routed again): its
// `film_style`, else the section it holds, else Sky Story.
export function keptTemplateOf(content: unknown): FilmTemplate {
  const kept = typeof content === "object" && content !== null
    ? content as Record<string, unknown>
    : {};
  const style = kept.film_style;
  if (
    typeof style === "string" &&
    (FILM_TEMPLATES as readonly string[]).includes(style)
  ) {
    return style as FilmTemplate;
  }
  for (
    const t of [
      "golden_vows",
      "neon_night",
      "field_notes",
      "first_snow",
      "sunkissed",
    ] as const
  ) {
    if (t in kept) return t;
  }
  return "sky_story";
}

// A kept film's route: as stored, else its film (kept before #507).
function keptRoute(content: unknown, tripData: TripData): FilmRoute {
  const template = keptTemplateOf(content);
  const stored = storedRoute(content);
  return stored && playedOf(stored) === template ? stored : {
    version: 0,
    template,
    reason: "Kept film: plays the film it was kept as",
    vibes: [...tripData.trip.vibes],
  };
}

// Runs the director again for a kept film (#328): only wrap_ups.director is
// written, the kept content stays exactly as it was.
async function rerunKeptDirector(
  deps: Deps,
  tripId: string,
  userId: string,
  language: WrapUpLanguage,
  utcOffset: number | undefined,
  existing: {
    content: unknown;
    generated_at: string | null;
    director?: unknown;
  },
): Promise<Response> {
  let tripData: TripData;
  try {
    tripData = await gatherLocal(deps, tripId, utcOffset);
  } catch (err) {
    return json({
      error: `failed to gather trip data: ${(err as Error).message}`,
    }, 500);
  }
  // A dev rerun is never counted, but waits for the lock (#596).
  const { claim } = await claimRefresh(deps, tripId, userId, utcOffset, {
    counted: false,
  });
  if (claim === "unavailable") {
    return json({
      error: "the director's limits check failed",
      code: "director_budget_unavailable",
    }, 503);
  }
  if (claim !== "ok") {
    return json({
      error: "the director is already running for this memory",
      code: "director_busy",
    }, 409);
  }
  // Its words are picked for the film it was kept as (#507).
  let director: DirectorRecord;
  try {
    director = await runCounted(
      deps,
      tripId,
      tripData,
      language,
      existing.director,
      keptRoute(existing.content, tripData),
    );
  } finally {
    await deps.budget?.release(tripId);
  }
  const { error } = await deps.serviceClient
    .from("wrap_ups")
    .update({ director })
    .eq("trip_id", tripId)
    .not("published_at", "is", null);
  if (error) {
    return json({ error: `failed to save wrap-up: ${error.message}` }, 500);
  }
  return json({
    content: existing.content,
    generated_at: existing.generated_at,
    director,
  }, 200);
}

// Re-assembles a kept film with its stored lines (#294; none stored: the
// notes' lines, #463). Only ever
// writes over a row that is still kept. A film kept as a Sky Story (#345)
// rebuilds its pages too — the director's stored pages while they still
// fit, else code-built; no AI call — so it stays a Sky Story. A film kept
// before Sky Story never gains one. A film kept as Golden Vows (#346)
// rebuilds from the director's stored section while it still fits; once
// it doesn't, the film plays its Sky Story. No kept film gains Golden Vows.
// Neon Night (#363) follows the same rules.
async function rebuildKept(
  deps: Deps,
  tripId: string,
  slots: MomentSlots,
  existing: KeptRow,
  language: WrapUpLanguage,
  utcOffset: number | undefined,
): Promise<Response> {
  let row = existing;
  for (let attempt = 0; attempt < 3; attempt++) {
    const built = await rebuildKeptOnce(
      deps,
      tripId,
      slots,
      row,
      language,
      utcOffset,
    );
    if (built) return built;
    // A note or photo was deleted while it was built (#684), so it wasn't
    // saved: build it again, unless another request already has.
    const { data, error } = await deps.serviceClient
      .from("wrap_ups")
      .select(KEPT_COLUMNS)
      .eq("trip_id", tripId)
      .maybeSingle();
    if (error || !data?.content) {
      return json({
        error: `wrap-up lookup failed: ${error?.message ?? "not found"}`,
      }, 500);
    }
    row = data;
    if (!row.words_deleted_at) {
      return json(
        { content: row.content, generated_at: row.generated_at },
        200,
      );
    }
  }
  return json({
    error: "the memory kept changing while its film was rebuilt",
    code: "memory_changed",
  }, 409);
}

const KEPT_COLUMNS =
  "content, generated_at, published_at, ai_fields, director, words_deleted_at";

interface KeptRow {
  content: unknown;
  generated_at?: string | null;
  ai_fields?: unknown;
  director?: unknown;
  words_deleted_at?: string | null;
}

// One rebuild, saved only if nothing was deleted since [existing] was read;
// null when something was.
async function rebuildKeptOnce(
  deps: Deps,
  tripId: string,
  slots: MomentSlots,
  existing: KeptRow,
  language: WrapUpLanguage,
  utcOffset: number | undefined,
): Promise<Response | null> {
  let tripData: TripData;
  try {
    tripData = await gatherLocal(deps, tripId, utcOffset);
  } catch (err) {
    return json({
      error: `failed to gather trip data: ${(err as Error).message}`,
    }, 500);
  }
  // The lines it was kept with, unless one may come from a deleted note.
  const mark = existing.words_deleted_at ?? null;
  const aiFields = !mark && validateAiGeneratedFields(existing.ai_fields)
    ? existing.ai_fields
    : codeAiFields(tripData);
  const template = assembleWrapUpContent(tripData, aiFields, slots);
  const heroScores = isDirectorRecord(existing.director)
    ? existing.director.hero_scores ?? {}
    : {};
  const film = withFilmPhotos(tripData, heroScores);
  const kept = typeof existing.content === "object" && existing.content !== null
    ? existing.content as Record<string, unknown>
    : {};
  const keptAsSky = "sky" in kept;
  const keptPicks = currentSkyStory(existing.director);
  const skyFilm = keptAsSky
    ? skyStoryFilm(film, keptPicks.picks, { heroScores, language })
    : null;
  const sky = skyFilm?.content ?? null;
  // A kept film keeps its film (#433: never another one — a section that
  // no longer fits is healed, else code builds the same film). No kept
  // film gains Golden Vows, Neon Night or Field Notes (#495).
  const keptAs: FilmTemplate | null = !keptAsSky
    ? null
    : "golden_vows" in kept
    ? "golden_vows"
    : "neon_night" in kept
    ? "neon_night"
    : "field_notes" in kept
    ? "field_notes"
    : "first_snow" in kept
    ? "first_snow"
    : "sunkissed" in kept
    ? "sunkissed"
    : null;
  const section = keptAs
    ? sectionContentFor(keptAs, existing.director, film, language)
    : skyFilm
    ? { content: {}, report: skyReport(skyFilm, keptPicks.source) }
    : { content: {}, report: null };
  const content = {
    ...template,
    ...("film_style" in kept ? { film_style: kept.film_style } : {}),
    ...("film_route" in kept ? { film_route: kept.film_route } : {}),
    // Its length follows its photos now (#434).
    film_seconds: filmSecondsOf(film),
    // And its times follow each photo's place (#461).
    local_times: localTimesOf(tripData),
    ...(sky ? { sky } : {}),
    ...section.content,
    ...(section.report ? { film_report: section.report } : {}),
  };
  const generatedAt = new Date().toISOString();
  const save = deps.serviceClient
    .from("wrap_ups")
    .update({
      content,
      generated_at: generatedAt,
      ...(mark ? { ai_fields: aiFields, words_deleted_at: null } : {}),
    })
    .eq("trip_id", tripId)
    .not("published_at", "is", null);
  const { data: saved, error } =
    await (mark
      ? save.eq("words_deleted_at", mark)
      : save.is("words_deleted_at", null)).select("trip_id");
  if (error) {
    return json({ error: `failed to save wrap-up: ${error.message}` }, 500);
  }
  if (!saved?.length) return null;
  return json({ content, generated_at: generatedAt }, 200);
}

// Sky Story's report for the inspector (#463): every slot, what the film
// gave up for its length, its photos on pages and the notes on no page.
function skyReport(sky: SkyFilm, source: "director" | "code") {
  return {
    source,
    repairs: sky.report.filter((r) => r.pick && r.source === "code")
      .map((r) => `${r.slot}: ${r.reason}`),
    slots: sky.report,
    trims: sky.trims,
    shown: sky.shown,
    unlisted: sky.unlisted,
    seconds: sky.seconds,
    limit_seconds: sky.limit_seconds,
  };
}

// The chosen film's section content (#433): Golden Vows or Neon Night,
// from the director's section (as stored, healed or repaired) or code's
// plan — never missing. A Sky Story memory has none (its pages are
// content.sky). The report says where it came from, for the inspector.
function sectionContentFor(
  played: FilmTemplate,
  director: unknown,
  film: TripData,
  language: WrapUpLanguage,
): {
  content: Record<string, unknown>;
  // Golden Vows' chapters' days (its skeleton's), for the preview (#600).
  gvChapterDays?: string[][];
  report: {
    source: "director" | "code";
    repairs: string[];
    // Neon Night (#454), Golden Vows (#458): every slot, its candidates
    // and what plays.
    slots?:
      | ReturnType<typeof neonNightFilm>["report"]
      | GoldenVowsFilm["report"]
      | FieldNotesFilm["report"]
      | FirstSnowFilm["report"];
    // Golden Vows (#458): what it gave up for its length, its photos on
    // pages, notes on no page, the word that made it a wedding.
    trims?: string[];
    shown?:
      | GoldenVowsFilm["shown"]
      | FieldNotesFilm["shown"]
      | FirstSnowFilm["shown"];
    unlisted?: GoldenVowsFilm["unlisted"];
    trigger?: GoldenVowsFilm["trigger"];
    // Field Notes (#495): route or camp and why, the rule checks, its
    // estimated length and ceiling.
    variant?: FieldNotesFilm["variant"] | FirstSnowFilm["variant"];
    checks?: FieldNotesFilm["checks"] | FirstSnowFilm["checks"];
    // First Snow (#508): its reveals and the cuts the planner tried.
    reveals?: number;
    runs?: FirstSnowFilm["runs"];
    fallback?: FirstSnowFilm["fallback"];
    tempos?: FirstSnowFilm["tempos"];
    seconds?: number;
    limit_seconds?: number;
  } | null;
} {
  if (played === "sunkissed") {
    // Code cuts the film; the director's stored picks choose its words
    // (#557).
    const current = currentSunkissed(director);
    const record = isDirectorRecord(director) ? director : null;
    const sk = sunkissedFilm(film, {
      picks: current.picks,
      heroScores: record?.hero_scores ?? {},
      orientations: record?.orientations ?? {},
      language,
    });
    return {
      content: sk.content ? { sunkissed: sk.content } : {},
      report: {
        source: current.source,
        repairs: sk.report.filter((r) => r.pick && r.source === "code")
          .map((r) => `${r.slot}: ${r.reason}`),
        shown: sk.shown,
        checks: sk.checks,
        seconds: sk.seconds,
        limit_seconds: sk.limit_seconds,
      },
    };
  }
  if (played === "first_snow") {
    // Code cuts the film; the director's stored picks choose its words
    // (#508).
    const current = currentFirstSnow(director);
    const record = isDirectorRecord(director) ? director : null;
    const fs = firstSnowFilm(film, current.picks, {
      heroScores: record?.hero_scores ?? {},
      language,
    });
    return {
      content: fs.content ? { first_snow: fs.content } : {},
      report: {
        source: current.source,
        repairs: fs.report.filter((r) => r.pick && r.source === "code")
          .map((r) => `${r.slot}: ${r.reason}`),
        slots: fs.report,
        trims: fs.trims,
        shown: fs.shown,
        unlisted: fs.unlisted,
        variant: fs.variant,
        checks: fs.checks,
        reveals: fs.reveals,
        runs: fs.runs,
        fallback: fs.fallback,
        seconds: fs.seconds,
        limit_seconds: fs.limit_seconds,
        tempos: fs.tempos,
      },
    };
  }
  if (played === "field_notes") {
    // Code cuts the film; the director's stored picks choose its words
    // (#495).
    const current = currentFieldNotes(director);
    const record = isDirectorRecord(director) ? director : null;
    const fn = fieldNotesFilm(film, current.picks, {
      heroScores: record?.hero_scores ?? {},
      orientations: record?.orientations ?? {},
      language,
    });
    return {
      content: fn.content ? { field_notes: fn.content } : {},
      report: {
        source: current.source,
        repairs: fn.report.filter((r) => r.pick && r.source === "code")
          .map((r) => `${r.slot}: ${r.reason}`),
        slots: fn.report,
        trims: fn.trims,
        shown: fn.shown,
        unlisted: fn.unlisted,
        variant: fn.variant,
        checks: fn.checks,
        seconds: fn.seconds,
        limit_seconds: fn.limit_seconds,
      },
    };
  }
  if (played === "golden_vows") {
    // Code cuts the album; the director's stored picks choose its words
    // (#458).
    const current = currentGoldenVows(director);
    const record = isDirectorRecord(director) ? director : null;
    const gv = goldenVowsFilm(film, current.picks, {
      heroScores: record?.hero_scores ?? {},
      orientations: record?.orientations ?? {},
      summaries: current.summaries,
      language,
    });
    return {
      content: { golden_vows: gv.content },
      gvChapterDays: gv.skeleton.chapters.map((c) => c.days),
      report: {
        source: current.source,
        repairs: gv.report.filter((r) => r.pick && r.source === "code")
          .map((r) => `${r.slot}: ${r.reason}`),
        slots: gv.report,
        trims: gv.trims,
        shown: gv.shown,
        unlisted: gv.unlisted,
        trigger: gv.trigger,
      },
    };
  }
  if (played === "neon_night") {
    const current = currentNeonNight(director);
    const neon = neonNightFilm(
      film,
      current.picks,
      isDirectorRecord(director) ? director.hero_scores ?? {} : {},
    );
    return {
      content: { neon_night: neon.content },
      report: {
        source: current.source,
        repairs: neon.report.filter((r) => r.pick && r.source === "code")
          .map((r) => `${r.slot}: ${r.reason}`),
        slots: neon.report,
      },
    };
  }
  return { content: {}, report: null };
}

// The app's offset from UTC in minutes, when it is a whole number within
// ±14 h; anything else → undefined (UTC).
export function parseUtcOffset(value: unknown): number | undefined {
  return typeof value === "number" && Number.isInteger(value) &&
      Math.abs(value) <= 14 * 60
    ? value
    : undefined;
}

// Runs the director, numbers the run after [previous]'s (the inspector's
// count; the budget is refresh_budget.ts, #596) and stores what it could
// choose from, so the next open knows whether to look again.
async function runCounted(
  deps: Deps,
  tripId: string,
  tripData: TripData,
  language: WrapUpLanguage,
  previous: unknown,
  route: FilmRoute,
  options: { reroute?: boolean } = {},
): Promise<DirectorRecord> {
  const runs = isDirectorRecord(previous) ? previous.run_count ?? 1 : 0;
  const record = await deps.director!.run(
    tripId,
    tripData,
    language,
    route,
    options,
  );
  return {
    ...record,
    run_count: runs + 1,
    inputs: directorInputsOf(tripData),
  };
}

// The memory's data as a build sees it, writing nothing: gatherLocal then
// keeps what was resolved (wall-clock times, the zone), which changes no
// value in [tripData] (#628's preview routes on exactly this).
async function gatherResolved(
  deps: Deps,
  tripId: string,
  utcOffset: number | undefined,
): Promise<{ gathered: TripData; tripData: TripData }> {
  const gathered = await gatherTripData(deps.serviceClient, tripId);
  if (utcOffset !== undefined) gathered.utc_offset_minutes = utcOffset;
  await attachSummaries(deps, tripId, gathered);
  return { gathered, tripData: withLocalTimes(gathered) };
}

// The film the memory would play with [vibes] (#628), by the same rules
// as its next build: a kept film is what it was kept as; a draft keeps its
// stored route while the vibes match (read without loading anything
// else), else it's routed again from its photos and those vibes. Writes
// nothing and runs no AI; works under the film minimum too (the Journal
// names the film before it can be made).
async function previewRoute(
  deps: Deps,
  tripId: string,
  utcOffset: number | undefined,
  existing: { content?: unknown; published_at?: string | null } | null,
  vibes: string[],
): Promise<Response> {
  if (existing?.published_at && existing.content) {
    return json({
      route_preview: { template: keptTemplateOf(existing.content), kept: true },
    }, 200);
  }
  const stored = keptRouteFor(existing?.content, vibes);
  if (stored) {
    return json({
      route_preview: { template: playedOf(stored), reason: stored.reason },
    }, 200);
  }
  let tripData: TripData;
  try {
    ({ tripData } = await gatherResolved(deps, tripId, utcOffset));
  } catch (err) {
    return json({
      error: `failed to gather trip data: ${(err as Error).message}`,
    }, 500);
  }
  const route = routeFilm({
    ...tripData,
    trip: { ...tripData.trip, vibes },
  });
  return json({
    route_preview: { template: playedOf(route), reason: route.reason },
  }, 200);
}

// A wall-clock photo (#468: an EXIF time without an offset) resolved by
// withLocalTimes is written back once — its real instant, offset and where
// that came from — so the app and every later open read the same time. A
// failed write only means it's resolved again next time.
async function keepWallClockTimes(
  deps: Deps,
  gathered: TripData,
  resolved: TripData,
): Promise<void> {
  const byId = new Map(resolved.photos.map((p) => [p.id, p]));
  for (const raw of gathered.photos) {
    if (raw.utc_offset_source !== "wall") continue;
    const p = byId.get(raw.id);
    if (!p || p.utc_offset_source === "wall") continue;
    try {
      const { error } = await deps.serviceClient.from("photos").update({
        taken_at: p.taken_at,
        utc_offset_minutes: p.utc_offset_minutes,
        utc_offset_source: p.utc_offset_source,
      }).eq("id", p.id).eq("utc_offset_source", "wall");
      if (error) console.warn(`photo time not saved: ${error.message}`);
    } catch (err) {
      console.warn(`photo time not saved: ${(err as Error).message}`);
    }
  }
}

// Each photo's cached analysis summary (#468: a backfilled note goes to
// the photos that show what it says), for the file it was made from. A
// failed read only costs that matching.
async function attachSummaries(
  deps: Deps,
  tripId: string,
  tripData: TripData,
): Promise<void> {
  try {
    const cached = await loadCachedAnalysis(deps.serviceClient, tripId);
    for (const p of tripData.photos) {
      const a = cached.get(p.id);
      if (a && a.storage_path === p.storage_path) p.summary = a.summary;
    }
  } catch (err) {
    console.warn(`photo summaries not read: ${(err as Error).message}`);
  }
}

// The memory's data with every photo and note on its own place's clock
// (#461). A zone found for the first time is kept on the trip, so later
// opens don't depend on what the lookup finds then; a failed write only
// costs that.
async function gatherLocal(
  deps: Deps,
  tripId: string,
  utcOffset: number | undefined,
): Promise<TripData> {
  const { gathered, tripData } = await gatherResolved(deps, tripId, utcOffset);
  await keepWallClockTimes(deps, gathered, tripData);
  const zone = tripData.zone;
  if (zone?.zone && zone.source !== "stored") {
    try {
      const { error } = await deps.serviceClient.from("trips")
        .update({ time_zone: zone.zone }).eq("id", tripId);
      if (error) console.warn(`trip zone not saved: ${error.message}`);
    } catch (err) {
      console.warn(`trip zone not saved: ${(err as Error).message}`);
    }
  }
  return tripData;
}
