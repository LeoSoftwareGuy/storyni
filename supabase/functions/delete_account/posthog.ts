// Deletes the account's analytics from PostHog (#670). The ids are PostHog's
// own random ones, which only the app knows and sends with the request.

const PROJECT = "https://eu.posthog.com/api/projects/423842";
const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const MAX_IDS = 100;

// The valid ids in the request; anything else is ignored.
export function analyticsIdsFrom(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  const ids = value.filter((v): v is string =>
    typeof v === "string" && UUID.test(v)
  );
  return [...new Set(ids)].slice(-MAX_IDS);
}

// Deletes the persons with these ids and queues their events for deletion.
// An id PostHog doesn't know counts as done.
export async function deletePostHogPersons(
  ids: string[],
  apiKey: string,
  fetcher: typeof fetch = fetch,
): Promise<void> {
  const res = await fetcher(`${PROJECT}/persons/bulk_delete/`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "content-type": "application/json",
    },
    body: JSON.stringify({ distinct_ids: ids, delete_events: true }),
  });
  const body = await res.json().catch(() => null);
  if (!res.ok) throw new Error(`posthog delete: ${res.status}`);
  const errors = body?.deletion_errors;
  if (Array.isArray(errors) && errors.length > 0) {
    throw new Error(`posthog delete: ${errors.length} not deleted`);
  }
}
