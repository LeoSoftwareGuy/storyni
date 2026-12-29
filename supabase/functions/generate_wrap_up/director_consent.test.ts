import {
  assertEquals,
  assertRejects,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  dbDirectorConsent,
  DIRECTOR_WORDING_VERSION,
} from "./director_consent.ts";
import { fakeSupabaseClient } from "./test_fakes.ts";

const answer = (enabled: boolean, wording_version: number) =>
  dbDirectorConsent(fakeSupabaseClient({
    storyni_director: [{ user_id: "u1", enabled, wording_version }],
  }))("u1");

Deno.test("consent: on only for a yes to the current wording (#672)", async () => {
  assertEquals(await answer(true, DIRECTOR_WORDING_VERSION), "on");
  assertEquals(await answer(false, DIRECTOR_WORDING_VERSION), "off");
  assertEquals(await answer(true, DIRECTOR_WORDING_VERSION - 1), "off");
});

Deno.test("consent: an account that was never asked is off (#672)", async () => {
  assertEquals(await dbDirectorConsent(fakeSupabaseClient({}))("u1"), "off");
});

Deno.test("consent: a failed read throws, so the caller fails closed (#672)", async () => {
  await assertRejects(
    () =>
      dbDirectorConsent(
        fakeSupabaseClient({}, { storyni_director: { message: "down" } }),
      )("u1"),
    Error,
    "down",
  );
});
