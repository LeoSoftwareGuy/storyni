// Storyni Director (#672, docs/storyni-director.md): whether the account
// lets the AI make its films. Nothing goes to Anthropic without it (App
// Review Guideline 5.1.2(i)). Read from storyni_director (migration
// 20261229120000), which the app writes through set_storyni_director.

import current from "./storyni_director.json" with { type: "json" };

// The version of what users are told is sent. Raise it when that changes:
// a "yes" to an older version counts as off, so the app asks again.
export const DIRECTOR_WORDING_VERSION: number = current.wordingVersion;

export type DirectorConsent = "on" | "off";

export type DirectorConsentCheck = (userId: string) => Promise<DirectorConsent>;

// The check over Supabase's service-role client. No row (never asked) is
// off. Throws when the read fails, so the caller fails closed.
// deno-lint-ignore no-explicit-any
export function dbDirectorConsent(client: any): DirectorConsentCheck {
  return async (userId) => {
    const { data, error } = await client
      .from("storyni_director")
      .select("enabled, wording_version")
      .eq("user_id", userId)
      .maybeSingle();
    if (error) throw new Error(`storyni_director: ${error.message}`);
    return data?.enabled === true &&
        data.wording_version >= DIRECTOR_WORDING_VERSION
      ? "on"
      : "off";
  };
}
