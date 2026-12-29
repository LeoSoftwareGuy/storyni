import {
  assertEquals,
  assertRejects,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { analyticsIdsFrom, deletePostHogPersons } from "./posthog.ts";

const ID = "0190a5b2-7c1e-7d3f-8a4b-1c2d3e4f5a6b";

function answering(status: number, body: unknown) {
  const calls: { url: string; init: RequestInit }[] = [];
  const fetcher = ((url: string, init: RequestInit) => {
    calls.push({ url, init });
    return Promise.resolve(new Response(JSON.stringify(body), { status }));
  }) as unknown as typeof fetch;
  return { calls, fetcher };
}

Deno.test("only UUIDs are taken as analytics ids, each once", () => {
  assertEquals(analyticsIdsFrom([ID, ID, "u1", 4, "*", null]), [ID]);
  assertEquals(analyticsIdsFrom(undefined), []);
  assertEquals(analyticsIdsFrom(ID), []);
});

Deno.test("deletes the persons with their events, in the EU project", async () => {
  const { calls, fetcher } = answering(202, { deletion_errors: [] });
  await deletePostHogPersons([ID], "key", fetcher);
  assertEquals(
    calls[0].url,
    "https://eu.posthog.com/api/projects/423842/persons/bulk_delete/",
  );
  assertEquals(JSON.parse(calls[0].init.body as string), {
    distinct_ids: [ID],
    delete_events: true,
  });
});

Deno.test("a refusal or a person left behind is a failure", async () => {
  await assertRejects(() =>
    deletePostHogPersons([ID], "key", answering(403, {}).fetcher)
  );
  await assertRejects(() =>
    deletePostHogPersons(
      [ID],
      "key",
      answering(202, { deletion_errors: [{ id: 1 }] }).fetcher,
    )
  );
});
