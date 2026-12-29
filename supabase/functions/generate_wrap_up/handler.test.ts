import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  type Deps,
  handleRequest,
  keptTemplateOf,
  parseUtcOffset,
} from "./handler.ts";
import { type FilmRoute, ROUTING_VERSION } from "./film_template.ts";
import { fakeAuthClient, fakeSupabaseClient } from "./test_fakes.ts";
import type { AiGeneratedFields } from "./classic_lines.ts";
import { validAiFields, validWrapUpContent } from "./test_fixtures.ts";
import {
  DIRECTOR_VERSION,
  directorFailure,
  directorGavePicks,
  directorInputsOf,
  type DirectorRecord,
} from "./director.ts";
import type { RefreshBudget, RefreshClaim } from "./refresh_budget.ts";
import {
  analysisFor,
  directorTripData,
  fnPicks,
  gvPicks,
  neonPicks,
  skyPicks,
} from "./director_fixtures.ts";
import { useFilmLengthRuleForTests } from "./film_length.ts";
import { parseDevAccounts } from "./director_flag.ts";

// These tests are about other rules: every film at its longest (#434).
useFilmLengthRuleForTests(false);

const TRIP_ID = "trip-1";
const OWNER_ID = "user-1";

function request(body: unknown, authHeader: string | null = "Bearer token") {
  const headers = new Headers();
  if (authHeader) headers.set("Authorization", authHeader);
  return new Request("https://example.com/generate_wrap_up", {
    method: "POST",
    headers,
    body: JSON.stringify(body),
  });
}

// The film-building tests use small memories; the minimum has tests of
// its own (#432).
const NO_MINIMUMS = { photos: 0, notes: 0 };

function baseDeps(overrides: Partial<Deps> = {}): Deps {
  return {
    serviceClient: fakeSupabaseClient({
      trips: [{
        id: TRIP_ID,
        user_id: OWNER_ID,
        name: "Untitled Trip",
        cover_image_path: null,
        vibes: [],
      }],
      wrap_ups: [],
      journal_notes: [],
      photos: [],
      bonus_task_assignments: [],
      points_ledger: [],
      user_achievements: [],
    }),
    authClient: fakeAuthClient({ id: OWNER_ID }),
    minimums: NO_MINIMUMS,
    // The owner may ask for dev reruns; #647's tests take it away.
    isDevAccount: (userId) => userId === OWNER_ID,
    // The Storyni Director is on (#672); its own tests turn it off.
    directorConsent: () => Promise.resolve("on"),
    ...overrides,
  };
}

Deno.test("handleRequest returns 401 without an Authorization header", async () => {
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }, null),
    baseDeps(),
  );
  assertEquals(res.status, 401);
});

Deno.test("handleRequest returns 401 when the session is invalid", async () => {
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ authClient: fakeAuthClient(null) }),
  );
  assertEquals(res.status, 401);
});

Deno.test("handleRequest returns 400 without a trip_id", async () => {
  const res = await handleRequest(request({}), baseDeps());
  assertEquals(res.status, 400);
});

Deno.test("handleRequest returns 404 when the trip doesn't exist", async () => {
  const deps = baseDeps({ serviceClient: fakeSupabaseClient({ trips: [] }) });
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  assertEquals(res.status, 404);
});

// #109: a permission-denied error on the trip lookup must surface as a
// distinct 500, never collapse into the same "not found" 404 a genuinely
// missing trip returns — this exact confusion hid the service_role grants
// bug in production/local testing.
Deno.test("handleRequest returns 500 (not 404) when the trip lookup errors", async () => {
  const deps = baseDeps({
    serviceClient: fakeSupabaseClient(
      { trips: [{ id: TRIP_ID, user_id: OWNER_ID }] },
      { trips: { message: "permission denied for table trips" } },
    ),
  });
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();
  assertEquals(res.status, 500);
  assertEquals(
    json.error,
    "trip lookup failed: permission denied for table trips",
  );
});

Deno.test("handleRequest returns 500 when the existing wrap_ups lookup errors", async () => {
  const deps = baseDeps({
    serviceClient: fakeSupabaseClient(
      { trips: [{ id: TRIP_ID, user_id: OWNER_ID }] },
      { wrap_ups: { message: "permission denied for table wrap_ups" } },
    ),
  });
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  assertEquals(res.status, 500);
});

Deno.test("handleRequest returns 500 when gathering trip data fails", async () => {
  const deps = baseDeps({
    serviceClient: fakeSupabaseClient(
      { trips: [{ id: TRIP_ID, user_id: OWNER_ID }], wrap_ups: [] },
      { photos: { message: "permission denied for table photos" } },
    ),
  });
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  assertEquals(res.status, 500);
});

Deno.test("handleRequest returns 403 when the caller doesn't own the trip", async () => {
  const deps = baseDeps({ authClient: fakeAuthClient({ id: "someone-else" }) });
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  assertEquals(res.status, 403);
});

Deno.test("a published wrap-up is frozen: returned as stored, nothing read or generated", async () => {
  const client = fakeSupabaseClient(
    {
      trips: [{ id: TRIP_ID, user_id: OWNER_ID }],
      wrap_ups: [{
        content: validWrapUpContent,
        generated_at: "2026-06-06T00:00:00Z",
        published_at: "2026-06-07T00:00:00Z",
        ai_fields: validAiFields,
      }],
    },
    // Gathering would fail loudly — proves a frozen wrap-up never reads it.
    { photos: { message: "must not be read" } },
  );
  const deps = baseDeps({ serviceClient: client, minimums: NO_MINIMUMS });

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(json.content, validWrapUpContent);
  assertEquals(client.writes, []);
});

// Named as the kept fixture's keepsake title, so a kept film plays as stored.
function keptClient(name = "Lisbon Getaway") {
  return fakeSupabaseClient({
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      name,
      start_date: "2026-06-01",
      end_date: "2026-06-03",
      cover_image_path: null,
      vibes: [],
    }],
    wrap_ups: [{
      content: validWrapUpContent,
      generated_at: "2026-06-06T00:00:00Z",
      published_at: "2026-06-07T00:00:00Z",
      ai_fields: validAiFields,
    }],
    journal_notes: [{
      day_date: "2026-06-01",
      content: "Changed after keeping.",
    }],
    photos: [
      {
        id: "kept",
        day_date: "2026-06-01",
        taken_at: null,
        created_at: "2026-06-01T10:00:00Z",
        storage_path: "u/t/kept.jpg",
        caption: null,
        use_in_wrap_up: true,
      },
      {
        id: "left-out",
        day_date: "2026-06-02",
        taken_at: null,
        created_at: "2026-06-02T10:00:00Z",
        storage_path: "u/t/left-out.jpg",
        caption: null,
        use_in_wrap_up: false,
      },
    ],
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

Deno.test("rebuild on a kept wrap-up re-assembles the film with its stored lines (#294)", async () => {
  const client = keptClient();
  const deps = baseDeps({ serviceClient: client, minimums: NO_MINIMUMS });

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  );
  const json = await res.json();

  assertEquals(res.status, 200);
  // Notes changed since keeping: the kept lines are reused.
  assertEquals(json.content.bridges, validAiFields.bridges);
  assertEquals(
    json.content.moments.map((m: { photo_id: string }) => m.photo_id),
    ["kept"],
  );
  assertEquals(client.writes.length, 1);
  const write = client.writes[0];
  assertEquals(write.op, "update");
  assertEquals(Object.keys(write.values).sort(), ["content", "generated_at"]);
  assertEquals(write.filters, [
    ["eq", "trip_id", TRIP_ID],
    ["not", "published_at", null],
    ["is", "words_deleted_at", null],
  ]);
});

// --- Deleted words leave the film (#684) ---

const DELETED_AT = "2026-12-29T10:00:00.123456+00:00";

function markedTables(overrides: Record<string, unknown> = {}) {
  const data = directorTripData();
  return {
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [{
      content: { ...validWrapUpContent, sky: { sky_version: 1, pages: [] } },
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: validAiFields,
      director: plannedRecord(),
      words_deleted_at: DELETED_AT,
      ...overrides,
    }],
    journal_notes: data.notes,
    photos: data.photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  };
}

Deno.test("a kept film that lost a note is built again without its words, no AI (#684)", async () => {
  const client = fakeSupabaseClient(markedTables());
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  // The AI's picks still hold, by id.
  assertEquals(json.content.sky.source, "director");
  // The stored lines may be the deleted note's: the notes left give new ones.
  assertEquals(
    JSON.stringify(json.content).includes(validAiFields.bridges[0]),
    false,
  );
  assertEquals(client.writes.length, 1);
  const { values, filters } = client.writes[0];
  assertEquals(values.words_deleted_at, null);
  assertEquals(values.content, json.content);
  assert(!("director" in values) && !("published_at" in values));
  assert(values.ai_fields.bridges[0] !== validAiFields.bridges[0]);
  assertEquals(filters.at(-1), ["eq", "words_deleted_at", DELETED_AT]);
});

Deno.test("a delete while the kept film is built builds it again (#684)", async () => {
  const tables = markedTables();
  const notes = tables.journal_notes;
  let reads = 0;
  Object.defineProperty(tables, "journal_notes", {
    get() {
      // Another note goes just after the first read.
      if (++reads === 1) {
        tables.wrap_ups[0] = {
          ...tables.wrap_ups[0],
          words_deleted_at: "2026-12-29T10:00:01+00:00",
        };
        return notes;
      }
      return notes.slice(1);
    },
  });
  const client = fakeSupabaseClient(tables);

  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(client).deps,
  );

  assertEquals(res.status, 200);
  assertEquals(reads, 2);
  assertEquals(client.writes.map((w) => w.filters.at(-1)?.[2]), [
    DELETED_AT,
    "2026-12-29T10:00:01+00:00",
  ]);
});

Deno.test("a draft's mark is cleared before its data is read (#684)", async () => {
  const client = fakeSupabaseClient(markedTables({ published_at: null }));

  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(client).deps,
  );

  assertEquals(res.status, 200);
  assertEquals(client.writes[0].values, { words_deleted_at: null });
  assertEquals(client.writes[0].filters, [
    ["eq", "trip_id", TRIP_ID],
    ["is", "published_at", null],
    ["eq", "words_deleted_at", DELETED_AT],
  ]);
  assert("content" in client.writes[1].values);
});

Deno.test("a kept wrap-up without rebuild stays frozen even when picks changed", async () => {
  const client = keptClient();
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: client }),
  );
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(json.content, validWrapUpContent);
  assertEquals(client.writes, []);
});

Deno.test("a renamed kept film plays under its new name, nothing stored (#484)", async () => {
  const client = keptClient("Lisbon in June");
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: client }),
  );
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(json.content.keepsake.title_line1, "Lisbon in");
  assertEquals(json.content.keepsake.title_line2, "June");
  // Everything else stays as kept.
  assertEquals(json.content.moments, validWrapUpContent.moments);
  assertEquals(client.writes, []);
});

Deno.test("rebuilding a kept film after a photo change makes no AI call (#484)", async () => {
  let directorRuns = 0;
  const client = keptClient();
  const res = await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    baseDeps({
      serviceClient: client,
      director: {
        isEnabledFor: () => true,
        run: () => {
          directorRuns++;
          return Promise.reject(new Error("no AI call on a rebuild"));
        },
      },
    }),
  );

  assertEquals(res.status, 200);
  assertEquals(directorRuns, 0);
});

Deno.test("handleRequest assembles, saves and returns new content", async () => {
  const res = await handleRequest(request({ trip_id: TRIP_ID }), baseDeps());
  const json = await res.json();

  assertEquals(res.status, 200);
  // No notes, no destination: the memory's name, no bridges, no quote —
  // never filler (#463).
  assertEquals(json.content.invitation.line2, "Untitled Trip");
  assertEquals(json.content.bridges, ["", "", ""]);
  assertEquals(json.content.keepsake.closing_quote, "");
  assertEquals(json.content.moments, []); // no photos in this fixture's trip
  assertEquals(json.content.footnote.photo_count, 0);
});

// ---- Drafts (#187, #463: the classic film's lines from the notes) ----------

const DRAFT_TABLES = {
  trips: [{
    id: TRIP_ID,
    user_id: OWNER_ID,
    name: "Lisbon",
    destination: "Lisbon",
    start_date: "2026-06-01",
    end_date: "2026-06-03",
    cover_image_path: null,
    vibes: ["Foodie"],
  }],
  journal_notes: [{
    day_date: "2026-06-01",
    content: "Tram 28 up to the castle, the whole city below us.",
  }],
  photos: [
    {
      id: "p-new",
      day_date: "2026-06-02",
      created_at: "2026-06-02T10:00:00Z",
      storage_path: "u/t/p-new.jpg",
      caption: null,
    },
  ],
  bonus_task_assignments: [],
  points_ledger: [],
  user_achievements: [],
};

const OLD_FIELDS: AiGeneratedFields = {
  ...validAiFields,
  invitation_line2: "The old line.",
};

function draftClient(row: Record<string, unknown>) {
  return fakeSupabaseClient({
    ...DRAFT_TABLES,
    wrap_ups: [{
      content: validWrapUpContent, // stale: references photos since deleted
      generated_at: "2026-06-06T00:00:00Z",
      published_at: null,
      ...row,
    }],
  });
}

Deno.test("a draft is rebuilt from current photos, its lines from the notes (#463)", async () => {
  const client = draftClient({ ai_fields: OLD_FIELDS });
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: client, log: () => {} }),
  );
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(
    json.content.moments.map((m: { photo_id: string }) => m.photo_id),
    ["p-new"],
  );
  // The AI-written draft lines are gone: the notes' words play.
  assertEquals(json.content.invitation.line2, "Lisbon");
  assertEquals(json.content.bridges.filter(Boolean), [
    "Tram 28 up to the castle, the whole city below us.",
  ]);
  const [write] = client.writes;
  assertEquals(write.op, "update");
  assertEquals(write.values.ai_fields, {
    invitation_line2: "Lisbon",
    bridges: json.content.bridges,
    unlock_reason: null,
    keepsake_closing_quote: json.content.keepsake.closing_quote,
  });
  // No AI hash or count any more.
  assertEquals("ai_input_hash" in write.values, false);
  assertEquals("ai_generation_count" in write.values, false);
  assertEquals(write.filters, [
    ["eq", "trip_id", TRIP_ID],
    ["is", "published_at", null],
  ]);
});

Deno.test("a first build inserts a row", async () => {
  const client = fakeSupabaseClient({ ...DRAFT_TABLES, wrap_ups: [] });
  await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: client, log: () => {} }),
  );
  const [write] = client.writes;
  assertEquals(write.op, "insert");
  assertEquals(write.values.trip_id, TRIP_ID);
});

// ---- 16 moments (#304) -------------------------------------------------

Deno.test("moment_slots: 16 builds the 16-moment film; without it the 8-moment one, unmarked", async () => {
  const photos = Array.from({ length: 20 }, (_, i) => ({
    id: `p${i}`,
    day_date: "2026-06-01",
    created_at: `2026-06-01T10:${String(i).padStart(2, "0")}:00Z`,
    storage_path: `u/t/p${i}.jpg`,
    caption: null,
  }));
  const deps = () =>
    baseDeps({
      serviceClient: fakeSupabaseClient({
        ...DRAFT_TABLES,
        photos,
        wrap_ups: [],
      }),
    });

  const sixteen = await (await handleRequest(
    request({ trip_id: TRIP_ID, moment_slots: 16 }),
    deps(),
  )).json();
  assertEquals(sixteen.content.moment_slots, 16);
  assertEquals(sixteen.content.moments.length, 16);

  const eight = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    deps(),
  )).json();
  assertEquals("moment_slots" in eight.content, false);
  assertEquals(eight.content.moments.length, 8);
});

// --- Director (#328) ---

function plannedRecord(): DirectorRecord {
  return {
    director_version: DIRECTOR_VERSION,
    status: "planned",
    sky: { picks_version: 2, picks: skyPicks(directorTripData()) },
    problems: [],
    attempts: 1,
    model: "claude-sonnet-5",
    ran_at: "2026-11-08T12:00:00Z",
    photos: { plannable: 12, analysed_now: 12, cached: 0, failed: 0 },
    failed_ids: [],
    photo_paths: {},
    usage: { calls: [], input_tokens: 10, output_tokens: 5, estimated_usd: 0 },
  };
}

// A draft memory whose photos and notes fit plannedRecord()'s picks.
function directorClient(
  wrapUps: Record<string, unknown>[] = [],
  vibes = directorTripData().trip.vibes,
) {
  const data = directorTripData();
  return fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip, vibes }],
    wrap_ups: wrapUps,
    journal_notes: data.notes,
    photos: data.photos,
    // The director's cached analyses: what the photos show (#469: a
    // headline must match it).
    photo_analysis: data.photos.map((p) => ({
      ...analysisFor(p.id),
      trip_id: TRIP_ID,
      storage_path: p.storage_path,
      model: "claude-sonnet-5",
    })),
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

function directorDeps(
  client: ReturnType<typeof fakeSupabaseClient>,
  { enabled = true, record = plannedRecord() } = {},
) {
  const runs: string[] = [];
  return {
    runs,
    deps: baseDeps({
      serviceClient: client,
      director: {
        isEnabledFor: (userId) => enabled && userId === OWNER_ID,
        run: (tripId) => {
          runs.push(tripId);
          return Promise.resolve(record);
        },
      },
    }),
  };
}

Deno.test("director off: no run, code's words, no director column written", async () => {
  const client = directorClient();
  const { runs, deps } = directorDeps(client, { enabled: false });

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals("plan" in json.content, false);
  assertEquals(json.content.sky.source, "code");
  assertEquals("director" in client.writes[0].values, false);
});

Deno.test("director on: the first build runs it, stores the run and plays its picks", async () => {
  const client = directorClient();
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, [TRIP_ID]);
  // No classic plan any more (#463).
  assertEquals("plan" in json.content, false);
  assertEquals(json.content.sky.source, "director");
  assertEquals(json.content.sky.pages[0].headline, "Bikes first");
  // Everything the classic player reads is still there.
  assertEquals(json.content.bridges.length, 3);
  assertEquals(json.content.moments.length > 0, true);
  assertEquals(client.writes[0].values.director, {
    ...plannedRecord(),
    run_count: 1,
    // What it could choose from (#596).
    inputs: directorInputsOf(directorTripData()),
  });
});

Deno.test("director on, already run: no second run, the stored picks still play", async () => {
  const client = directorClient([{
    content: validWrapUpContent,
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: plannedRecord(),
  }]);
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(runs, []);
  assertEquals(json.content.sky.pages[0].headline, "Bikes first");
  assertEquals("director" in client.writes[0].values, false);
});

Deno.test("a fallback run: code picks every word", async () => {
  const client = directorClient();
  const { deps } = directorDeps(client, {
    record: { ...plannedRecord(), status: "fallback", sky: null },
  });

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(json.content.sky.source, "code");
  assertEquals(client.writes[0].values.director.status, "fallback");
});

Deno.test("rerun is refused when the director isn't enabled for the caller", async () => {
  const client = directorClient();
  const { runs, deps } = directorDeps(client, { enabled: false });

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    deps,
  );
  const json = await res.json();

  assertEquals(res.status, 403);
  assertEquals(json.code, "director_disabled");
  assertEquals(runs, []);
  assertEquals(client.writes, []);
});

Deno.test("rerun is refused for an account that isn't a dev's (#647)", async () => {
  for (const isDevAccount of [() => false, undefined]) {
    const client = directorClient();
    const { runs, deps } = directorDeps(client);

    const res = await handleRequest(
      request({ trip_id: TRIP_ID, director: "rerun" }),
      { ...deps, isDevAccount },
    );
    const json = await res.json();

    assertEquals(res.status, 403);
    assertEquals(json.code, "dev_only");
    assertEquals(runs, []);
    assertEquals(client.writes, []);
  }
});

Deno.test("dev accounts come from WRAP_UP_DEV_USER_IDS, nobody when unset (#647)", () => {
  assertEquals(parseDevAccounts(undefined)("u1"), false);
  assertEquals(parseDevAccounts("")("u1"), false);
  assertEquals(parseDevAccounts("*")("u1"), false);
  const devs = parseDevAccounts(" u1, u2 ");
  assertEquals([devs("u1"), devs("u2"), devs("u3")], [true, true, false]);
});

Deno.test("rerun on a draft runs again even with a stored run", async () => {
  const client = directorClient([{
    content: validWrapUpContent,
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: { ...plannedRecord(), status: "fallback", sky: null },
  }]);
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    deps,
  );
  const json = await res.json();

  assertEquals(runs, [TRIP_ID]);
  assertEquals(json.director.status, "planned");
  assertEquals(json.content.sky.source, "director");
});

Deno.test("rerun on a kept film writes only wrap_ups.director, content untouched", async () => {
  const client = keptClient();
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    deps,
  );
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, [TRIP_ID]);
  assertEquals(json.content, validWrapUpContent);
  const { inputs, ...rest } = json.director;
  assertEquals(rest, { ...plannedRecord(), run_count: 1 });
  assertEquals(Object.keys(inputs.photos), ["kept", "left-out"]);
  assertEquals(client.writes.length, 1);
  assertEquals(Object.keys(client.writes[0].values), ["director"]);
  assertEquals(client.writes[0].filters, [
    ["eq", "trip_id", TRIP_ID],
    ["not", "published_at", null],
  ]);
});

Deno.test("a kept film is never planned by an ordinary open", async () => {
  const client = keptClient();
  const { runs, deps } = directorDeps(client);

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(runs, []);
  assertEquals(json.content, validWrapUpContent);
  assertEquals(client.writes, []);
});

// --- Sky Story (#345) ---

Deno.test("a draft gets content.sky: code's pages, the director's words (#463)", async () => {
  const client = directorClient();
  const { deps } = directorDeps(client);

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(json.content.sky.source, "director");
  assertEquals(json.content.sky.pages.length, 3);
  assertEquals(json.content.sky.pages[0].excerpts, [
    { note_id: "n1", text: "Bikes everywhere." },
  ]);
  assertEquals(json.content.sky.moment_count, 12);
  assertEquals(client.writes[0].values.content.sky, json.content.sky);
  // The inspector's report: every slot, the photos on pages.
  const report = json.content.film_report;
  assertEquals(report.source, "director");
  assertEquals(report.shown, { pages: 12, photos: 12 });
  assert(report.slots.some((r: { slot: string }) => r.slot === "p1.headline"));
});

Deno.test("director off or without picks: code's words on content.sky", async () => {
  for (const enabled of [false, true]) {
    const client = directorClient();
    const { deps } = directorDeps(client, {
      enabled,
      record: { ...plannedRecord(), sky: null, hero_scores: { p02: 5 } },
    });
    const json = await (await handleRequest(
      request({ trip_id: TRIP_ID }),
      deps,
    )).json();
    assertEquals(json.content.sky.source, "code");
    assertEquals(json.content.sky.pages.length, 3);
    // Code names the page by its place (#463).
    assertEquals(json.content.sky.pages[0].headline, "Centraal");
    if (enabled) {
      // Code-built pages still use the director's hero scores.
      assertEquals(json.content.sky.pages[0].hero_photo_id, "p02");
    }
  }
});

Deno.test("content.sky signs with the profile's first name", async () => {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [],
    journal_notes: data.notes,
    photos: data.photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
    profiles: [{ username: "Mari Tamm" }],
  });
  const { deps } = directorDeps(client, { enabled: false });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(json.content.sky.first_name, "Mari");
});

Deno.test("a memory without photos gets no content.sky", async () => {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [],
    journal_notes: data.notes,
    photos: [],
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
  const { deps } = directorDeps(client, { enabled: false });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals("sky" in json.content, false);
});

Deno.test("kept films never gain content.sky, rebuilt or not", async () => {
  const client = keptClient();
  const { deps } = directorDeps(client);
  const opened = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    deps,
  )).json();
  assertEquals("sky" in opened.content, false);

  const rebuilt = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(keptClient()).deps,
  )).json();
  assertEquals("sky" in rebuilt.content, false);
});

Deno.test("the director runs again when photo days changed, and counts the run", async () => {
  const stale = {
    ...plannedRecord(),
    photo_days: ["2026-09-01"],
    run_count: 2,
  };
  const client = directorClient([{
    content: validWrapUpContent,
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: stale,
  }]);
  const { runs, deps } = directorDeps(client);

  await handleRequest(request({ trip_id: TRIP_ID }), deps);

  assertEquals(runs, [TRIP_ID]);
  assertEquals(client.writes[0].values.director.run_count, 3);
});

// --- Film refresh rules (#596, docs/film-refresh-rules.md) ---

function fakeBudget(answer: RefreshClaim = "ok", refundGiven = true) {
  const claims: {
    tripId: string;
    userId: string;
    day: string;
    counted: boolean;
  }[] = [];
  const released: string[] = [];
  const refunds: { tripId: string; userId: string; day: string }[] = [];
  const budget: RefreshBudget = {
    claim: (args) => {
      claims.push(args);
      return Promise.resolve(answer);
    },
    release: (tripId) => {
      released.push(tripId);
      return Promise.resolve();
    },
    refund: (args) => {
      refunds.push(args);
      return Promise.resolve(refundGiven);
    },
  };
  return { budget, claims, released, refunds };
}

// A draft whose director record is stale: a new note since it ran.
function staleDraftClient() {
  const ran = directorTripData();
  ran.notes = ran.notes.slice(1);
  return directorClient([{
    content: validWrapUpContent,
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: { ...plannedRecord(), inputs: directorInputsOf(ran) },
  }]);
}

function budgetDeps(
  client: ReturnType<typeof fakeSupabaseClient>,
  answer: RefreshClaim,
  record: DirectorRecord = plannedRecord(),
) {
  const { runs, deps } = directorDeps(client, { record });
  const fake = fakeBudget(answer);
  const logs: string[] = [];
  return {
    runs,
    logs,
    ...fake,
    deps: {
      ...deps,
      budget: fake.budget,
      log: (line: string) => logs.push(line),
      now: () => new Date("2026-12-19T23:30:00Z"),
    },
  };
}

Deno.test("refresh: a stale draft claims a counted refresh on the user's day, runs, frees the lock", async () => {
  const client = staleDraftClient();
  const { runs, claims, released, refunds, deps } = budgetDeps(client, "ok");

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, utc_offset_minutes: 120 }),
    deps,
  );
  const json = await res.json();

  assertEquals(runs, [TRIP_ID]);
  // 23:30 UTC at +02:00 is already the 20th there.
  assertEquals(claims, [{
    tripId: TRIP_ID,
    userId: OWNER_ID,
    day: "2026-12-20",
    counted: true,
  }]);
  assertEquals(released, [TRIP_ID]);
  // It gave the film picks: the refresh stays counted (#622).
  assertEquals(refunds, []);
  assertEquals("refresh_capped" in json, false);
  // What it could choose from is stored, so the next open doesn't run.
  assertEquals(
    client.writes[0].values.director.inputs,
    directorInputsOf(directorTripData()),
  );
});

Deno.test("refresh: nothing changed, no claim and no run", async () => {
  const client = directorClient([{
    content: validWrapUpContent,
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: {
      ...plannedRecord(),
      inputs: directorInputsOf(directorTripData()),
    },
  }]);
  const { runs, claims, deps } = budgetDeps(client, "ok");

  await handleRequest(request({ trip_id: TRIP_ID }), deps);

  assertEquals(runs, []);
  assertEquals(claims, []);
});

Deno.test("refresh: today's 3 for the memory are used: code with the stored picks, the hint, a log line", async () => {
  const client = staleDraftClient();
  const { runs, released, logs, deps } = budgetDeps(client, "memory_cap");

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals(released, []);
  assertEquals(json.refresh_capped, true);
  // The film still updates by code, with the stored picks.
  assertEquals(json.content.sky.source, "director");
  assertEquals("director" in client.writes[0].values, false);
  assert(logs.some((l) =>
    l.includes('"event":"director_cap_reached"') &&
    l.includes('"cap":"memory_cap"') && l.includes(`"user_id":"${OWNER_ID}"`)
  ));
});

Deno.test("refresh: the user's 12 are used: code, logged, no hint (the memory's 3 aren't)", async () => {
  const client = staleDraftClient();
  const { runs, logs, deps } = budgetDeps(client, "user_cap");

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(runs, []);
  assertEquals("refresh_capped" in json, false);
  assert(logs.some((l) => l.includes('"cap":"user_cap"')));
});

Deno.test("refresh: another open holds the lock: no second AI call, the film still plays", async () => {
  const client = staleDraftClient();
  const { runs, logs, deps } = budgetDeps(client, "locked");

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals("refresh_capped" in json, false);
  assertEquals(logs.filter((l) => l.includes("director_cap_reached")), []);
});

Deno.test("refresh: a failed limits check fails closed: code only, no hint (#597)", async () => {
  const client = staleDraftClient();
  const { runs, released, deps } = budgetDeps(client, "unavailable");

  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals(released, []);
  assertEquals("refresh_capped" in json, false);
  assertEquals(json.content.sky.source, "director");

  const rerun = await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    budgetDeps(staleDraftClient(), "unavailable").deps,
  );
  assertEquals(rerun.status, 503);
});

Deno.test("film passes: a locked memory's stale draft never asks the director again (#600)", async () => {
  const { runs, claims, deps } = budgetDeps(staleDraftClient(), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    filmAccess: () => Promise.resolve("preview"),
  });
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals(claims, []);
  assertEquals(json.access, "preview");
  // The stored picks still play: the preview is the film it unlocks.
  assertEquals(json.content.sky.source, "director");
});

Deno.test("film passes: a locked memory with no director record gets its one run (#600)", async () => {
  const { runs, deps } = budgetDeps(directorClient([]), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    filmAccess: () => Promise.resolve("preview"),
  });

  assertEquals(res.status, 200);
  assertEquals(runs, [TRIP_ID]);
});

Deno.test("film passes: an unlocked memory's stale draft refreshes as usual (#600)", async () => {
  const { runs, deps } = budgetDeps(staleDraftClient(), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    filmAccess: () => Promise.resolve("full"),
  });
  const json = await res.json();

  assertEquals(runs, [TRIP_ID]);
  assertEquals(json.access, "full");
});

Deno.test("film passes: a failed access check fails closed: no AI, logged (#600)", async () => {
  const { runs, logs, deps } = budgetDeps(directorClient([]), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    filmAccess: () => Promise.reject(new Error("db down")),
  });
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals(json.access, "preview");
  assert(logs.some((l) => l.includes("film_access_unavailable")));
});

Deno.test("film passes: a dev rerun is never gated (#600)", async () => {
  const { runs, deps } = budgetDeps(staleDraftClient(), "ok");
  await handleRequest(request({ trip_id: TRIP_ID, director: "rerun" }), {
    ...deps,
    filmAccess: () => Promise.resolve("preview"),
  });
  assertEquals(runs, [TRIP_ID]);
});

Deno.test("Storyni Director off: a memory's first film is refused, nothing runs or is saved (#672)", async () => {
  for (const access of ["full", "preview"] as const) {
    const client = directorClient([]);
    const { runs, claims, deps } = budgetDeps(client, "ok");
    const res = await handleRequest(request({ trip_id: TRIP_ID }), {
      ...deps,
      filmAccess: () => Promise.resolve(access),
      directorConsent: () => Promise.resolve("off"),
    });

    assertEquals(res.status, 403);
    assertEquals((await res.json()).code, "storyni_director_off");
    assertEquals(runs, []);
    assertEquals(claims, []);
    assertEquals(client.writes, []);
  }
});

Deno.test("Storyni Director off: a film already made is rebuilt by code and keeps its picked words (#672)", async () => {
  const { runs, claims, deps } = budgetDeps(staleDraftClient(), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    directorConsent: () => Promise.resolve("off"),
  });
  const json = await res.json();

  assertEquals(res.status, 200);
  assertEquals(runs, []);
  assertEquals(claims, []);
  assertEquals(json.content.sky.source, "director");
  assertEquals("refresh_capped" in json, false);
});

Deno.test("Storyni Director off: a kept film plays, and a dev rerun is refused (#672)", async () => {
  const client = keptClient();
  const off = {
    ...directorDeps(client).deps,
    directorConsent: () => Promise.resolve("off" as const),
  };
  const played = await handleRequest(request({ trip_id: TRIP_ID }), off);
  assertEquals(played.status, 200);

  for (const c of [client, directorClient([])]) {
    const { runs, deps } = directorDeps(c);
    const res = await handleRequest(
      request({ trip_id: TRIP_ID, director: "rerun" }),
      { ...deps, directorConsent: () => Promise.resolve("off") },
    );
    assertEquals(res.status, 403);
    assertEquals((await res.json()).code, "storyni_director_off");
    assertEquals(runs, []);
    assertEquals(c.writes, []);
  }
});

Deno.test("Storyni Director: a failed check sends nothing: a made film plays, a first one says try again (#672)", async () => {
  const down = () => Promise.reject(new Error("db down"));
  const made = budgetDeps(staleDraftClient(), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...made.deps,
    directorConsent: down,
  });
  assertEquals(res.status, 200);
  assertEquals(made.runs, []);
  assert(made.logs.some((l) => l.includes("director_consent_unavailable")));

  const first = budgetDeps(directorClient([]), "ok");
  const refused = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...first.deps,
    directorConsent: down,
  });
  assertEquals(refused.status, 503);
  assertEquals((await refused.json()).code, "director_consent_unavailable");
  assertEquals(first.runs, []);
});

Deno.test("film passes: the content says where chapter 2 starts (#600)", async () => {
  const { deps } = budgetDeps(staleDraftClient(), "ok");
  const res = await handleRequest(request({ trip_id: TRIP_ID }), deps);
  const json = await res.json();
  const preview = json.content.preview;
  const pages = json.content.sky.pages as { first_day: number }[];

  assertEquals(preview.chapters, pages.length);
  assertEquals(
    preview.from_day,
    pages.length > 1 ? pages[1].first_day : null,
  );
  assert(preview.last_day >= 1);
});

Deno.test("refresh: the lock is freed when the run fails", async () => {
  const client = staleDraftClient();
  const fake = fakeBudget("ok");
  const logs: string[] = [];
  const deps: Deps = {
    ...baseDeps({ serviceClient: client }),
    budget: fake.budget,
    log: (line: string) => logs.push(line),
    director: {
      isEnabledFor: () => true,
      run: () => Promise.reject(new Error("boom")),
    },
  };

  let failed = false;
  try {
    await handleRequest(request({ trip_id: TRIP_ID }), deps);
  } catch {
    failed = true;
  }
  assert(failed);
  assertEquals(fake.released, [TRIP_ID]);
  // A run that threw gives its refresh back (#622).
  assertEquals(fake.refunds.length, 1);
  assertEquals(fake.refunds[0].tripId, TRIP_ID);
  assertEquals(fake.refunds[0].userId, OWNER_ID);
  const line = logs.find((l) => l.includes("director_run_failed"));
  assert(line?.includes('"reason":"crash"'), line);
  assert(line?.includes('"refunded":true'), line);
});

Deno.test("refresh: a run that gave no AI picks gives its refresh back, the film plays code's words (#622)", async () => {
  const client = staleDraftClient();
  const failedRun: DirectorRecord = {
    ...plannedRecord(),
    status: "fallback",
    sky: null,
    problems: ["sky_story call failed: overloaded"],
  };
  const { runs, released, refunds, logs, deps } = budgetDeps(
    client,
    "ok",
    failedRun,
  );

  const res = await handleRequest(
    request({ trip_id: TRIP_ID, utc_offset_minutes: 120 }),
    deps,
  );

  assertEquals(res.status, 200);
  assertEquals(runs, [TRIP_ID]);
  assertEquals(refunds, [{
    tripId: TRIP_ID,
    userId: OWNER_ID,
    day: "2026-12-20",
  }]);
  assertEquals(released, [TRIP_ID]);
  const line = logs.find((l) => l.includes("director_run_failed"));
  assert(line?.includes('"reason":"no_word_picks"'), line);
  assert(line?.includes('"refunded":true'), line);
  // Its inputs are still stored: the next open doesn't run it again
  // until something changes.
  assertEquals(
    client.writes[0].values.director.inputs,
    directorInputsOf(directorTripData()),
  );
});

Deno.test("refresh: too few analysed photos to plan is a failed run, refunded (#622)", async () => {
  const client = staleDraftClient();
  const tooFew: DirectorRecord = {
    ...plannedRecord(),
    status: "fallback",
    sky: null,
    problems: ["only 3 analysed photos, a plan needs at least 6"],
    photos: { plannable: 3, analysed_now: 3, cached: 0, failed: 9 },
  };
  const { refunds, logs, deps } = budgetDeps(client, "ok", tooFew);

  await handleRequest(request({ trip_id: TRIP_ID }), deps);

  assertEquals(refunds.length, 1);
  const line = logs.find((l) => l.includes("director_run_failed"));
  assert(line?.includes('"reason":"too_few_photos"'), line);
});

Deno.test("refresh: past the day's 3 refunds a failed run counts, and says so (#622)", async () => {
  const client = staleDraftClient();
  const { runs, deps } = directorDeps(client, {
    record: { ...plannedRecord(), sky: null },
  });
  const fake = fakeBudget("ok", false);
  const logs: string[] = [];

  const res = await handleRequest(request({ trip_id: TRIP_ID }), {
    ...deps,
    budget: fake.budget,
    log: (line: string) => logs.push(line),
  });

  assertEquals(res.status, 200);
  assertEquals(runs, [TRIP_ID]);
  // It asked; the database said no (the day's refunds are used).
  assertEquals(fake.refunds.length, 1);
  assertEquals(fake.released, [TRIP_ID]);
  const line = logs.find((l) => l.includes("director_run_failed"));
  assert(line?.includes('"refunded":false'), line);
});

Deno.test("directorFailure names why a run gave no picks (#622)", () => {
  assertEquals(directorFailure(plannedRecord()), null);
  assertEquals(
    directorFailure({ ...plannedRecord(), sky: null }),
    "no_word_picks",
  );
  assertEquals(
    directorFailure({
      ...plannedRecord(),
      sky: null,
      photos: { plannable: 2, analysed_now: 2, cached: 0, failed: 8 },
    }),
    "too_few_photos",
  );
  assertEquals(
    directorFailure({
      ...plannedRecord(),
      sky: null,
      problems: ["director failed: boom"],
    }),
    "crash",
  );
});

Deno.test("directorGavePicks reads the played film's own source (#622)", () => {
  for (
    const [template, field] of [
      ["golden_vows", "golden_vows_source"],
      ["neon_night", "neon_night_source"],
      ["field_notes", "field_notes_source"],
      ["first_snow", "first_snow_source"],
      ["sunkissed", "sunkissed_source"],
    ] as const
  ) {
    const picked = {
      ...plannedRecord(),
      template,
      sky: null,
      [field]: "director",
    };
    assertEquals(directorGavePicks(picked as DirectorRecord), true, template);
    const code = { ...plannedRecord(), template, sky: null, [field]: "code" };
    assertEquals(directorGavePicks(code as DirectorRecord), false, template);
  }
  assertEquals(directorGavePicks(plannedRecord()), true);
  assertEquals(directorGavePicks({ ...plannedRecord(), sky: null }), false);
});

Deno.test("refresh: a dev rerun is never counted, and is refused while locked", async () => {
  const draft = () =>
    directorClient([{
      content: validWrapUpContent,
      generated_at: "2026-11-01T00:00:00Z",
      published_at: null,
      ai_fields: validAiFields,
      director: plannedRecord(),
    }]);
  const ok = budgetDeps(draft(), "ok");
  await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    ok.deps,
  );
  assertEquals(ok.runs, [TRIP_ID]);
  assertEquals(ok.claims.map((c) => c.counted), [false]);
  assertEquals(ok.released, [TRIP_ID]);

  // Never counted, so a rerun with no picks has nothing to give back
  // (#622).
  const noPicks = budgetDeps(draft(), "ok", { ...plannedRecord(), sky: null });
  await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    noPicks.deps,
  );
  assertEquals(noPicks.runs, [TRIP_ID]);
  assertEquals(noPicks.refunds, []);

  const busy = budgetDeps(draft(), "locked");
  const res = await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    busy.deps,
  );
  assertEquals(res.status, 409);
  assertEquals((await res.json()).code, "director_busy");
  assertEquals(busy.runs, []);

  // A kept film's rerun: uncounted too.
  const kept = budgetDeps(keptClient(), "ok");
  await handleRequest(
    request({ trip_id: TRIP_ID, director: "rerun" }),
    kept.deps,
  );
  assertEquals(kept.claims.map((c) => c.counted), [false]);
  assertEquals(kept.released, [TRIP_ID]);
});

Deno.test("refresh: a kept film never claims a refresh", async () => {
  const { runs, claims, deps } = budgetDeps(keptClient(), "ok");
  await handleRequest(request({ trip_id: TRIP_ID }), deps);
  assertEquals(runs, []);
  assertEquals(claims, []);
});

Deno.test("refresh: a route made just now is routed again inside the run, which the film then plays", async () => {
  const client = directorClient();
  const seen: unknown[] = [];
  const route: FilmRoute = {
    version: ROUTING_VERSION,
    template: "sky_story",
    reason: "routed after analysis",
    vibes: [...directorTripData().trip.vibes],
  };
  const deps = baseDeps({
    serviceClient: client,
    director: {
      isEnabledFor: () => true,
      run: (_tripId, _data, _language, _route, options) => {
        seen.push(options);
        return Promise.resolve({ ...plannedRecord(), route });
      },
    },
  });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(seen, [{ reroute: true }]);
  assertEquals(json.content.film_route, route);
});

Deno.test("rebuilding a film kept as a Sky Story rebuilds its pages (#345, #463)", async () => {
  const data = directorTripData();
  const keptRow = (photos: typeof data.photos) =>
    fakeSupabaseClient({
      trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
      wrap_ups: [{
        content: { ...validWrapUpContent, sky: { sky_version: 1, pages: [] } },
        generated_at: "2026-09-05T00:00:00Z",
        published_at: "2026-09-06T00:00:00Z",
        ai_fields: validAiFields,
        director: plannedRecord(),
      }],
      journal_notes: data.notes,
      photos,
      bonus_task_assignments: [],
      points_ledger: [],
      user_achievements: [],
    });
  // A photo was deleted since: the pages are cut again, the stored picks
  // re-applied by id.
  const client = keptRow(data.photos.filter((p) => p.id !== "p05"));
  const { runs, deps } = directorDeps(client);

  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();

  assertEquals(runs, []);
  assertEquals(json.content.sky.source, "director");
  assertEquals(json.content.sky.pages.length, 3);
  assertEquals(
    json.content.sky.pages.flatMap((p: { extra_photo_ids: string[] }) =>
      p.extra_photo_ids
    ).includes("p05"),
    false,
  );
  // Its kept lines stay.
  assertEquals(json.content.bridges, validAiFields.bridges);
  assertEquals(client.writes[0].values.content.sky, json.content.sky);
});

Deno.test("a kept film without stored lines rebuilds with the notes' lines (#463)", async () => {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [{
      content: validWrapUpContent,
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: null,
    }],
    journal_notes: data.notes,
    photos: data.photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    baseDeps({ serviceClient: client }),
  )).json();
  assertEquals(json.content.invitation.line2, "Netherlands");
});

// --- Golden Vows (#346; #458: code cuts it, the director picks) ---

function goldenVowsRecord(): DirectorRecord {
  const romantic = directorTripData();
  romantic.trip = { ...romantic.trip, vibes: ["Romantic"] };
  return {
    ...plannedRecord(),
    golden_vows: {
      picks_version: 2,
      picks: gvPicks(romantic, new Map([["p03", "bride"]])),
    },
    // A photo's summary showed a wedding when the director ran.
    gv_trigger: { word: "bride", source: "photo", id: "p03" },
    orientations: {},
  };
}

function keptGoldenVowsClient(photos = directorTripData().photos) {
  const data = directorTripData();
  return fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [{
      content: {
        ...validWrapUpContent,
        sky: { sky_version: 1, pages: [] },
        golden_vows: { gv_version: 1 },
      },
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: validAiFields,
      director: goldenVowsRecord(),
    }],
    journal_notes: data.notes,
    photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

const chapterTitles = (gv: { chapters: { title: string }[] }) =>
  gv.chapters.map((c) => c.title);

Deno.test("a draft gets content.golden_vows: code's album, the director's picks", async () => {
  const client = directorClient([], ["Romantic"]);
  const { deps } = directorDeps(client, { record: goldenVowsRecord() });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  const gv = json.content.golden_vows;
  assertEquals(gv.gv_version, 1);
  // The occasion the director's photo summary showed, known again.
  assertEquals(gv.occasion, "wedding");
  assertEquals(gv.names, "Amsterdam");
  assertEquals(chapterTitles(gv)[0], "Slow morning");
  assertEquals(gv.chapters.length, 3);
  assertEquals(gv.heart_photo_ids.length, 12);
  assertEquals(json.content.film_style, "golden_vows");
  const report = json.content.film_report;
  assertEquals(report.source, "director");
  assertEquals(report.repairs, []);
  assert(report.slots.some((s: { slot: string }) => s.slot === "finale"));
  assertEquals(report.shown.photos, 12);
  assertEquals(report.trigger, { word: "bride", source: "photo", id: "p03" });
  // Code-built Sky pages are there too: the app's safety net.
  assertEquals(json.content.sky.source, "code");
  assertEquals(client.writes[0].values.content.golden_vows, gv);
});

Deno.test("a Romantic memory always plays Golden Vows: no picks, director off (#433)", async () => {
  const romantic = () => directorClient([], ["Romantic"]);
  const none = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(romantic()).deps,
  )).json();
  assertEquals(none.content.golden_vows.occasion, "romance");
  assertEquals(none.content.film_report.source, "code");

  const off = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(romantic(), {
      enabled: false,
      record: goldenVowsRecord(),
    }).deps,
  )).json();
  assertEquals(off.content.film_style, "golden_vows");
  assertEquals(off.content.golden_vows.heroes.length >= 2, true);
});

Deno.test("a Sky Story memory never gets Golden Vows or Neon Night (#433)", async () => {
  for (const record of [goldenVowsRecord(), neonNightRecord()]) {
    const json = await (await handleRequest(
      request({ trip_id: TRIP_ID }),
      directorDeps(directorClient(), { record }).deps,
    )).json();
    assertEquals(json.content.film_style, "sky_story");
    assertEquals("golden_vows" in json.content, false);
    assertEquals("neon_night" in json.content, false);
    assertEquals(json.content.sky.source, "director");
  }
});

Deno.test("deleted photos: the album is cut again, no chapter lost (#458)", async () => {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      ...data.trip,
      vibes: ["Romantic"],
    }],
    wrap_ups: [],
    journal_notes: data.notes,
    photos: data.photos.filter((p) => p.id !== "p05" && p.id !== "p01"),
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(client, { record: goldenVowsRecord() }).deps,
  )).json();
  assertEquals(json.content.golden_vows.chapters.length, 3);
  assertEquals(JSON.stringify(json.content).includes('"p05"'), false);
  assertEquals(
    JSON.stringify(json.content.golden_vows).includes('"p01"'),
    false,
  );
  // The picks that still hold play.
  assertEquals(chapterTitles(json.content.golden_vows)[0], "Slow morning");
});

Deno.test("rebuilding a film kept as Golden Vows keeps Golden Vows (#433)", async () => {
  const client = keptGoldenVowsClient();
  const { runs, deps } = directorDeps(client);
  const kept = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals(runs, []);
  assertEquals(kept.content.golden_vows.occasion, "wedding");
  assertEquals(kept.content.golden_vows.chapters.length, 3);
  assertEquals(client.writes[0].values.content.golden_vows.gv_version, 1);

  const changed = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(
      keptGoldenVowsClient(
        directorTripData().photos.filter((p) => p.id !== "p05"),
      ),
    ).deps,
  )).json();
  assertEquals(changed.content.golden_vows.chapters.length, 3);
  assertEquals(JSON.stringify(changed.content).includes('"p05"'), false);
});

Deno.test("a film kept as a Sky Story never gains Golden Vows", async () => {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [{
      content: { ...validWrapUpContent, sky: { sky_version: 1, pages: [] } },
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: validAiFields,
      director: goldenVowsRecord(),
    }],
    journal_notes: data.notes,
    photos: data.photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(client).deps,
  )).json();
  assertEquals(json.content.sky.source, "director");
  assertEquals("golden_vows" in json.content, false);
});

// --- Neon Night (#363) ---

function neonNightRecord(): DirectorRecord {
  return {
    ...plannedRecord(),
    neon_night: { picks_version: 2, picks: neonPicks(directorTripData()) },
  };
}

function keptNeonClient(
  content: Record<string, unknown>,
  photos = directorTripData().photos,
) {
  const data = directorTripData();
  return fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, ...data.trip }],
    wrap_ups: [{
      content: { ...validWrapUpContent, ...content },
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: validAiFields,
      director: neonNightRecord(),
    }],
    journal_notes: data.notes,
    photos,
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

Deno.test("a draft gets content.neon_night from the director's picks (#454)", async () => {
  const client = directorClient([], ["Nightlife"]);
  const { deps } = directorDeps(client, { record: neonNightRecord() });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  const nn = json.content.neon_night;
  assertEquals(nn.nn_version, 1);
  // The fixture's 3 days keep a chapter each (#398 R1): no merging across
  // days.
  assertEquals(nn.chapters.length, 3);
  // The director's own title holds; every slot is in the report.
  assertEquals(nn.chapters[0].title, "Doors open");
  assertEquals(json.content.film_style, "neon_night");
  assertEquals(json.content.film_report.source, "director");
  assertEquals(json.content.film_report.repairs, []);
  assert(
    json.content.film_report.slots.some((r: { slot: string }) =>
      r.slot === "ch1.title"
    ),
  );
  // Code-built Sky pages are there too: the app's safety net.
  assertEquals(json.content.sky.source, "code");
  assertEquals(client.writes[0].values.content.neon_night, nn);
});

Deno.test("a Nightlife memory always plays Neon Night: no section, director off, healed (#433)", async () => {
  const none = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(directorClient([], ["Nightlife"])).deps,
  )).json();
  assertEquals(none.content.film_style, "neon_night");
  assertEquals(none.content.neon_night.chapters.length, 3);
  assertEquals(none.content.film_report.source, "code");

  const off = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(directorClient([], ["Nightlife"]), {
      enabled: false,
      record: neonNightRecord(),
    }).deps,
  )).json();
  assertEquals(off.content.neon_night.chapters.length > 0, true);

  const data = directorTripData();
  const deleted = fakeSupabaseClient({
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      ...data.trip,
      vibes: ["Nightlife"],
    }],
    wrap_ups: [],
    journal_notes: data.notes,
    photos: data.photos.filter((p) => p.id !== "p09"),
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
  const healed = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    directorDeps(deleted, { record: neonNightRecord() }).deps,
  )).json();
  // A deleted photo: the film is cut again, the picks re-applied by id.
  assertEquals(healed.content.neon_night.chapters.length > 0, true);
  assertEquals(JSON.stringify(healed.content).includes('"p09"'), false);
});

Deno.test("the app's UTC offset reaches the director", async () => {
  const seen: (number | undefined)[] = [];
  const deps = baseDeps({
    serviceClient: directorClient(),
    director: {
      isEnabledFor: () => true,
      run: (_tripId, tripData) => {
        seen.push(tripData.utc_offset_minutes);
        return Promise.resolve(neonNightRecord());
      },
    },
  });
  await handleRequest(
    request({ trip_id: TRIP_ID, utc_offset_minutes: 120 }),
    deps,
  );
  assertEquals(seen, [120]);
});

Deno.test("parseUtcOffset: whole minutes within ±14 h, else none", () => {
  assertEquals(parseUtcOffset(120), 120);
  assertEquals(parseUtcOffset(-300), -300);
  assertEquals(parseUtcOffset(0), 0);
  assertEquals(parseUtcOffset(14 * 60 + 1), undefined);
  assertEquals(parseUtcOffset(90.5), undefined);
  assertEquals(parseUtcOffset("120"), undefined);
  assertEquals(parseUtcOffset(undefined), undefined);
});

Deno.test("rebuilding a film kept as Neon Night keeps Neon Night (#433)", async () => {
  const content = {
    sky: { sky_version: 1, pages: [] },
    neon_night: { nn_version: 1 },
  };
  const client = keptNeonClient(content);
  const { runs, deps } = directorDeps(client);
  const kept = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals(runs, []);
  assertEquals(kept.content.neon_night.chapters.length, 3);
  assertEquals(client.writes[0].values.content.neon_night.nn_version, 1);

  const changed = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(
      keptNeonClient(
        content,
        directorTripData().photos.filter((p) => p.id !== "p09"),
      ),
    ).deps,
  )).json();
  assertEquals(changed.content.neon_night.nn_version, 1);

  const unhealable = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(
      keptNeonClient(content, directorTripData().photos.slice(0, 3)),
    ).deps,
  )).json();
  // Never another film for a kept one.
  assertEquals(unhealable.content.neon_night.nn_version, 1);
});

Deno.test("a film kept as a Sky Story never gains Neon Night", async () => {
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    directorDeps(keptNeonClient({ sky: { sky_version: 1, pages: [] } })).deps,
  )).json();
  assertEquals(json.content.sky.source, "director");
  assertEquals("neon_night" in json.content, false);
});

// #432: a draft needs WRAP_UP_LIMITS' photos and notes; a kept film never.
function eligibilityClient(photoCount: number, noteCount: number, hidden = 0) {
  return fakeSupabaseClient({
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      name: "Lisbon",
      start_date: "2026-06-01",
      end_date: "2026-06-03",
      cover_image_path: null,
      vibes: [],
    }],
    wrap_ups: [],
    journal_notes: Array.from({ length: noteCount }, (_, i) => ({
      id: `n${i}`,
      day_date: "2026-06-01",
      content: `Note ${i}.`,
    })),
    photos: Array.from({ length: photoCount }, (_, i) => ({
      id: `p${i}`,
      day_date: "2026-06-01",
      taken_at: null,
      created_at: `2026-06-01T10:${String(i).padStart(2, "0")}:00Z`,
      storage_path: `u/t/p${i}.jpg`,
      caption: null,
      use_in_wrap_up: i >= hidden,
    })),
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

Deno.test("a draft below the minimum gets 422 not_eligible and no AI call (#432)", async () => {
  for (
    const [photos, notes, missing] of [
      [14, 1, { photos: 1, notes: 0 }],
      [15, 0, { photos: 0, notes: 1 }],
      [3, 0, { photos: 12, notes: 1 }],
    ] as const
  ) {
    const client = eligibilityClient(photos, notes);
    const res = await handleRequest(
      request({ trip_id: TRIP_ID }),
      baseDeps({ serviceClient: client, minimums: undefined }),
    );
    const body = await res.json();
    assertEquals(res.status, 422);
    assertEquals(body.code, "not_eligible");
    assertEquals(body.missing, missing);
    assertEquals(client.writes, []);
  }
});

Deno.test("15 photos and 1 note make a draft (#432)", async () => {
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: eligibilityClient(15, 1), minimums: undefined }),
  );
  assertEquals(res.status, 200);
});

Deno.test("only photos in the film count toward the minimum (#596)", async () => {
  // 17 photos, 5 set to "Don't show": 12 in the film, 3 short.
  const client = eligibilityClient(17, 1, 5);
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: client, minimums: undefined }),
  );
  const body = await res.json();
  assertEquals(res.status, 422);
  assertEquals(body.missing, { photos: 3, notes: 0 });
  assertEquals(body.hidden, 5);

  const enough = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({
      serviceClient: eligibilityClient(20, 1, 5),
      minimums: undefined,
    }),
  );
  assertEquals(enough.status, 200);
});

Deno.test("a kept film under the minimum is still returned as stored (#432)", async () => {
  const res = await handleRequest(
    request({ trip_id: TRIP_ID }),
    baseDeps({ serviceClient: keptClient(), minimums: undefined }),
  );
  assertEquals(res.status, 200);
  assertEquals((await res.json()).content, validWrapUpContent);
});

// --- Field Notes (#495) ---

function fieldNotesRecord(): DirectorRecord {
  const data = directorTripData();
  return {
    ...plannedRecord(),
    sky: null,
    field_notes: {
      picks_version: 2,
      picks: fnPicks({
        ...data,
        trip: { ...data.trip, vibes: ["Hiking & camping"] },
      }),
    },
  };
}

function keptOutdoorClient(
  content: Record<string, unknown>,
  vibes = ["Hiking & camping"],
) {
  const data = directorTripData();
  return fakeSupabaseClient({
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      ...data.trip,
      vibes,
    }],
    wrap_ups: [{
      content: { ...validWrapUpContent, ...content },
      generated_at: "2026-09-05T00:00:00Z",
      published_at: "2026-09-06T00:00:00Z",
      ai_fields: validAiFields,
      director: fieldNotesRecord(),
    }],
    journal_notes: data.notes,
    photos: data.photos,
    photo_analysis: data.photos.map((p) => ({
      ...analysisFor(p.id),
      trip_id: TRIP_ID,
      storage_path: p.storage_path,
      model: "claude-sonnet-5",
    })),
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  });
}

Deno.test("a Hiking & camping draft gets content.field_notes from the director's picks (#495)", async () => {
  const client = directorClient([], ["Hiking & camping"]);
  const { deps } = directorDeps(client, { record: fieldNotesRecord() });

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  const fn = json.content.field_notes;
  assertEquals(fn.fn_version, 1);
  assertEquals(fn.title, "Amsterdam");
  assertEquals(fn.variant, "camp");
  // One day transition per Journal day, in order.
  const days = fn.scenes.filter((s: { type: string }) => s.type === "daytrans");
  assertEquals(days.length, 3);
  // The director's own day title holds.
  assertEquals(days[0].title, "Bikes");
  // Every film photo is in the mosaic finale.
  assertEquals(fn.finale_photo_ids.length, 12);
  assertEquals(json.content.film_style, "field_notes");
  const report = json.content.film_report;
  assertEquals(report.source, "director");
  assertEquals(report.repairs, []);
  assertEquals(report.variant.variant, "camp");
  assert(report.checks.every((c: { ok: boolean }) => c.ok));
  // Sky Story's code-picked pages: what the app plays until #494.
  assertEquals(json.content.sky.source, "code");
  assertEquals(client.writes[0].values.content.field_notes, fn);
});

Deno.test("an outdoor memory always gets Field Notes: no picks, director off (#495)", async () => {
  for (const enabled of [true, false]) {
    const json = await (await handleRequest(
      request({ trip_id: TRIP_ID }),
      directorDeps(directorClient([], ["Hiking & camping"]), {
        enabled,
        record: plannedRecord(),
      }).deps,
    )).json();
    assertEquals(json.content.film_style, "field_notes");
    assertEquals(json.content.film_report.source, "code");
    assert(json.content.field_notes.scenes.length > 0);
    assertEquals("golden_vows" in json.content, false);
  }
});

Deno.test("kept films stay as they are: a kept Sky Story never gains Field Notes (#495)", async () => {
  const client = keptOutdoorClient({ sky: { pages: [] } });
  const { runs, deps } = directorDeps(client);
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals(runs, []);
  assertEquals("field_notes" in json.content, false);
  assert(json.content.sky);
});

Deno.test("rebuilding a film kept as First Snow keeps First Snow, code's words without picks (#508)", async () => {
  const client = keptOutdoorClient({
    sky: { pages: [] },
    first_snow: { fs_version: 1 },
    film_style: "first_snow",
  }, []);
  const { runs, deps } = directorDeps(client);
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals(runs, []);
  assertEquals(json.content.film_style, "first_snow");
  const fs = json.content.first_snow;
  assertEquals(fs.fs_version, 1);
  assertEquals(fs.scenes[0].type, "opening");
  assertEquals(fs.scenes.at(-1).type, "ending");
  assertEquals(fs.finale_photo_ids.length, 12);
  // The record holds Field Notes' picks only: code picks First Snow's.
  assertEquals(json.content.film_report.source, "code");
});

Deno.test("kept films stay as they are: a kept Sky Story never gains First Snow (#508)", async () => {
  const client = keptOutdoorClient({ sky: { pages: [] } }, []);
  const { deps } = directorDeps(client);
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals("first_snow" in json.content, false);
});

Deno.test("rebuilding a film kept as Field Notes keeps Field Notes (#495)", async () => {
  const client = keptOutdoorClient({
    sky: { pages: [] },
    field_notes: { fn_version: 1 },
    film_style: "field_notes",
  });
  const { runs, deps } = directorDeps(client);
  const json = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    deps,
  )).json();
  assertEquals(runs, []);
  assertEquals(json.content.film_style, "field_notes");
  assertEquals(json.content.field_notes.fn_version, 1);
  // Its stored picks play again, no AI call.
  assertEquals(
    json.content.field_notes.scenes.find((s: { type: string }) =>
      s.type === "daytrans"
    ).title,
    "Bikes",
  );
  assertEquals(json.content.film_report.source, "director");
});

// --- Routing: facts over vibes (#507) ---

// Director deps that note the route each run is given.
function routedDeps(
  client: ReturnType<typeof fakeSupabaseClient>,
  record: DirectorRecord = plannedRecord(),
) {
  const routes: FilmRoute[] = [];
  return {
    routes,
    deps: baseDeps({
      serviceClient: client,
      director: {
        isEnabledFor: () => true,
        run: (_tripId, _data, _language, route) => {
          routes.push(route);
          return Promise.resolve({ ...record, template: "sky_story", route });
        },
      },
    }),
  };
}

Deno.test("a draft routed by vibes before #507 is routed again once: an Adventure Field Notes draft plays Sky Story", async () => {
  const client = directorClient([{
    content: { ...validWrapUpContent, film_style: "field_notes" },
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: { ...fieldNotesRecord(), template: "field_notes" },
  }], ["Adventure"]);
  const { routes, deps } = routedDeps(client);

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(json.content.film_style, "sky_story");
  assertEquals("field_notes" in json.content, false);
  assertEquals(json.content.film_route.version, ROUTING_VERSION);
  assertEquals(json.content.film_route.template, "sky_story");
  assert(json.content.film_route.reason.startsWith("Default"));
  // Its words were picked for Field Notes: the director runs for Sky Story.
  assertEquals(routes.map((r) => r.template), ["sky_story"]);
  assertEquals(client.writes[0].values.director.template, "sky_story");
  assertEquals(
    client.writes[0].values.content.film_route,
    json.content.film_route,
  );
});

Deno.test("a stored route is kept: the draft plays the film it was first built as", async () => {
  const route: FilmRoute = {
    version: ROUTING_VERSION,
    template: "golden_vows",
    reason: "Romantic vibe",
    vibes: ["Chill"],
  };
  const client = directorClient([{
    content: { ...validWrapUpContent, film_route: route },
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: { ...plannedRecord(), template: "golden_vows" },
  }], ["Chill"]);
  const { routes, deps } = routedDeps(client);

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(routes, []);
  assertEquals(json.content.film_style, "golden_vows");
  assertEquals(json.content.film_route, route);
});

Deno.test("a vibe edit routes again (#484): Chill → Hiking & camping plays Field Notes", async () => {
  const client = directorClient([{
    content: {
      ...validWrapUpContent,
      film_route: {
        version: ROUTING_VERSION,
        template: "sky_story",
        reason: "Default",
        vibes: ["Chill"],
      },
    },
    generated_at: "2026-11-01T00:00:00Z",
    published_at: null,
    ai_fields: validAiFields,
    director: { ...plannedRecord(), template: "sky_story" },
  }], ["Hiking & camping"]);
  const { routes, deps } = routedDeps(client);

  const json = await (await handleRequest(request({ trip_id: TRIP_ID }), deps))
    .json();

  assertEquals(json.content.film_style, "field_notes");
  assertEquals(json.content.film_route.reason, "Hiking & camping vibe");
  assertEquals(routes.map((r) => r.template), ["field_notes"]);
});

Deno.test("kept films never change: an Adventure film kept as Field Notes stays one", async () => {
  const kept = {
    sky: { pages: [] },
    field_notes: { fn_version: 1 },
    film_style: "field_notes",
  };
  // Opened: returned as stored.
  const opened = await (await handleRequest(
    request({ trip_id: TRIP_ID }),
    routedDeps(keptOutdoorClient(kept)).deps,
  )).json();
  assertEquals(opened.content.film_style, "field_notes");
  assertEquals("film_route" in opened.content, false);
  // Rebuilt: still Field Notes, though its vibes now route elsewhere.
  const adventure = keptOutdoorClient(kept, ["Adventure"]);
  const rebuilt = await (await handleRequest(
    request({ trip_id: TRIP_ID, rebuild: true }),
    routedDeps(adventure).deps,
  )).json();
  assertEquals(rebuilt.content.film_style, "field_notes");
  // The dev re-run picks words for the film it was kept as.
  const { routes, deps } = routedDeps(keptOutdoorClient(kept, ["Adventure"]));
  await handleRequest(request({ trip_id: TRIP_ID, director: "rerun" }), deps);
  assertEquals(routes.map((r) => r.template), ["field_notes"]);
});

Deno.test("keptTemplateOf: film_style, else its section, else Sky Story", () => {
  assertEquals(keptTemplateOf({ film_style: "neon_night" }), "neon_night");
  assertEquals(keptTemplateOf({ golden_vows: {} }), "golden_vows");
  assertEquals(keptTemplateOf({ film_style: "last_round" }), "sky_story");
  assertEquals(keptTemplateOf(null), "sky_story");
});

// --- Route preview: the film-style lines ask the server (#628) ---

function warmDraftClient(
  errors: Record<string, { message: string }> = {},
) {
  const data = directorTripData();
  const client = fakeSupabaseClient({
    // A tropical place: warm in any month (#551).
    trips: [{
      id: TRIP_ID,
      user_id: OWNER_ID,
      ...data.trip,
      vibes: ["Chill"],
      place_lat: 17.0,
      place_lng: 54.1,
    }],
    wrap_ups: [{
      content: {
        ...validWrapUpContent,
        film_route: {
          version: ROUTING_VERSION,
          template: "sunkissed",
          reason: "Warm: tropical",
          vibes: ["Foodie"],
        },
      },
      generated_at: "2026-11-01T00:00:00Z",
      published_at: null,
    }],
    journal_notes: data.notes,
    photos: data.photos.map((p) => ({ ...p, lat: null, lng: null })),
    photo_analysis: [],
    bonus_task_assignments: [],
    points_ledger: [],
    user_achievements: [],
  }, errors);
  return client;
}

async function preview(
  client: ReturnType<typeof fakeSupabaseClient>,
  vibes: unknown,
) {
  const response = await handleRequest(
    request({ trip_id: TRIP_ID, route_preview: vibes }),
    baseDeps({ serviceClient: client }),
  );
  return { status: response.status, json: await response.json() };
}

Deno.test("route preview: a vibe edit on a warm trip still plays Sunkissed, not Sky Story (#628)", async () => {
  const client = warmDraftClient();
  const { status, json } = await preview(client, ["Chill"]);
  assertEquals(status, 200);
  assertEquals(json.route_preview.template, "sunkissed");
  assert(json.route_preview.reason.startsWith("Warm"));
  // Nothing is built or stored.
  assertEquals(client.writes, []);
  assertEquals(client.tripWrites, []);
  assertEquals("content" in json, false);
});

Deno.test("route preview: a rule vibe wins over the facts, as a build would (#628)", async () => {
  const { json } = await preview(warmDraftClient(), ["Romantic", "Chill"]);
  assertEquals(json.route_preview.template, "golden_vows");
});

Deno.test("route preview: the stored route's vibes answer from the route alone (#628)", async () => {
  // Photos can't be read: the stored route is enough.
  const client = warmDraftClient({ photos: { message: "unreachable" } });
  const { status, json } = await preview(client, [" foodie "]);
  assertEquals(status, 200);
  assertEquals(json.route_preview.template, "sunkissed");
});

Deno.test("route preview: under the film minimum it still names the film (#628)", async () => {
  const response = await handleRequest(
    request({ trip_id: TRIP_ID, route_preview: ["Nightlife"] }),
    baseDeps({
      serviceClient: warmDraftClient(),
      minimums: { photos: 999, notes: 999 },
    }),
  );
  assertEquals(response.status, 200);
  assertEquals((await response.json()).route_preview.template, "neon_night");
});

Deno.test("route preview: a kept film is what it was kept as (#628)", async () => {
  const client = fakeSupabaseClient({
    trips: [{ id: TRIP_ID, user_id: OWNER_ID, name: "Lisbon", vibes: [] }],
    wrap_ups: [{
      content: { ...validWrapUpContent, film_style: "first_snow" },
      generated_at: "2026-11-01T00:00:00Z",
      published_at: "2026-11-02T00:00:00Z",
    }],
  });
  const { json } = await preview(client, ["Romantic"]);
  assertEquals(json.route_preview, { template: "first_snow", kept: true });
});

Deno.test("route preview: bad vibes are a 400; someone else's memory a 403 (#628)", async () => {
  assertEquals((await preview(warmDraftClient(), "Chill")).status, 400);
  assertEquals((await preview(warmDraftClient(), [1, 2])).status, 400);
  const response = await handleRequest(
    request({ trip_id: TRIP_ID, route_preview: [] }),
    baseDeps({
      serviceClient: warmDraftClient(),
      authClient: fakeAuthClient({ id: "someone-else" }),
    }),
  );
  assertEquals(response.status, 403);
});
