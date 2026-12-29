// Entry point deployed by Supabase (`supabase functions deploy
// generate_wrap_up`). Wires real dependencies and starts the server — kept
// separate from handler.ts so tests can exercise the request logic without
// this Deno.serve ever running.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import { handleRequest } from "./handler.ts";
import { runDirector } from "./director.ts";
import {
  DEV_ACCOUNTS_ENV,
  DIRECTOR_FLAG_ENV,
  parseDevAccounts,
  parseDirectorFlag,
} from "./director_flag.ts";
import { rpcRefreshBudget } from "./refresh_budget.ts";
import { rpcFilmAccess } from "./film_access.ts";
import { dbDirectorConsent } from "./director_consent.ts";

Deno.serve((req) => {
  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const anthropicApiKey = Deno.env.get("ANTHROPIC_API_KEY")!;

  const serviceClient = createClient(supabaseUrl, serviceRoleKey);
  const authClient = (authHeader: string) =>
    createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });

  return handleRequest(req, {
    serviceClient,
    authClient,
    isDevAccount: parseDevAccounts(Deno.env.get(DEV_ACCOUNTS_ENV)),
    director: {
      isEnabledFor: parseDirectorFlag(Deno.env.get(DIRECTOR_FLAG_ENV)),
      run: (tripId, tripData, language, route, options) =>
        runDirector(
          { client: serviceClient, apiKey: anthropicApiKey },
          tripId,
          tripData,
          language,
          route,
          options,
        ),
    },
    budget: rpcRefreshBudget(serviceClient),
    filmAccess: rpcFilmAccess(serviceClient),
    directorConsent: dbDirectorConsent(serviceClient),
  });
});
