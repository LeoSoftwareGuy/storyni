// Film passes (#600): whether a memory's film is full or a preview, read
// from the database's film_access_for (migration 20261220120000): full =
// unlocked (first free film, a pass, Pro, legacy) or Pro active now.

export type FilmAccess = "full" | "preview";

export type FilmAccessCheck = (
  userId: string,
  tripId: string,
) => Promise<FilmAccess>;

// The check over Supabase's service-role client. Throws when the call
// fails or answers something else, so the caller fails closed.
// deno-lint-ignore no-explicit-any
export function rpcFilmAccess(client: any): FilmAccessCheck {
  return async (userId, tripId) => {
    const { data, error } = await client.rpc("film_access_for", {
      p_user_id: userId,
      p_trip_id: tripId,
    });
    if (error) throw new Error(`film_access_for: ${error.message}`);
    const access = (data as { access?: unknown } | null)?.access;
    if (access !== "full" && access !== "preview") {
      throw new Error(`film_access_for answered ${JSON.stringify(data)}`);
    }
    return access;
  };
}
