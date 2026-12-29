# Analytics (PostHog)

Issue #670. PostHog Cloud EU (`https://eu.i.posthog.com`, project 423842). Every event the app sends is listed here; the code's list is `lib/features/analytics/domain/analytics_event.dart`. Add to both in the same PR.

## Rules

- **Opt-in.** The SDK isn't started until the user taps Allow. One switch covers analytics and crash reports.
- **A random id.** PostHog's own anonymous id, never the Supabase user id or a hash of it. Each account on a phone has its own; a reinstall or a second phone gets a new one.
- **Only what's listed.** `AnalyticsFilter` drops every other event and property, including those the SDK adds (time zone, locale, device name, screen).
- **Off in the SDK:** session replay, autocapture, screen views, surveys, feature flags, push and lifecycle events, location from IP.
- **Never sent:** emails, names, note text, captions, photo data, places, memory names or ids.

## Sent with every event

| Property | What |
|---|---|
| `environment` | `production` or `dev` |
| `$app_version`, `$device_model`, `$lib`, `$lib_version` | App version, phone model, SDK |
| `$session_id` | Random, for session length |
| `$process_person_profile`, `$geoip_disable` | Switches for PostHog, not data about the user |

Person properties: `app_language`, `app_version`, `device_model`. Plan type (free / pass / Pro) comes with the events PR.

## Events

| Event | When |
|---|---|
| `app_opened` | Once per app start, when analytics is allowed (also right after Allow) |

## Which builds send

| Build | Sends |
|---|---|
| Release, `POSTHOG_API_KEY` in `.env` | Yes, `environment=production` |
| Debug, profile or `PLAN_INSPECTOR` | Nothing, and it doesn't ask |
| Any of them with `--dart-define=ANALYTICS_DEV=true` | Yes, `environment=dev`; an App Store archive built with it is refused |
| No `POSTHOG_API_KEY` | Nothing, and it doesn't ask |

## Setup (Leo)

1. **PostHog → Project settings:** turn on discarding client IP data.
2. **Deletion key:** in PostHog, create a personal API key with only the `person:write` scope, for this project. Then store it (typed, never pasted into chat, an issue or a commit):

   ```bash
   read -s PH_KEY && supabase secrets set POSTHOG_PERSONAL_API_KEY="$PH_KEY" --project-ref <project-ref>; unset PH_KEY
   ```

   Until it's set, an account that allowed analytics can't be deleted: nothing in PostHog, RevenueCat or the account is removed and the sheet shows Try again.
3. **`.env` on every machine that builds the app:** `POSTHOG_API_KEY=<the project token>`.

## Deletion

The phone keeps the ids each account has sent under and passes them to `delete_account`, which deletes those persons and queues their events for deletion. Ids from an earlier install or another phone aren't known, so that data can't be found; it holds nothing that names the user.
