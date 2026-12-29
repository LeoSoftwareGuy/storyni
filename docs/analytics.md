# Analytics (PostHog)

Issue #670. PostHog Cloud EU (`https://eu.i.posthog.com`, project 423842). Every event the app sends is listed here; the code's list is `lib/features/analytics/domain/analytics_event.dart`. Add to both in the same PR.

## Rules

- **Opt-in.** The SDK isn't started until the user taps Allow. One switch covers analytics and crash reports.
- **A random id.** PostHog's own anonymous id, never the Supabase user id or a hash of it. Each account on a phone has its own; a reinstall or a second phone gets a new one.
- **Only what's listed.** `AnalyticsFilter` drops every other event and property, including those the SDK adds (time zone, locale, device name, screen). Native crash reports never pass through Dart, so `ios/Runner/CrashReportFilter.swift` applies the same rules to them: change both together.
- **Off in the SDK:** session replay, autocapture, screen views, surveys, feature flags, push and lifecycle events, location from IP.
- **Never sent:** emails, names, note text, captions, photo data, places, memory names or ids, error messages (they can quote any of these).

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

## Crash reports

Sent as PostHog's `$exception`, on the same switch as the events.

| What | How |
|---|---|
| Uncaught Dart and Flutter errors | Sent at once |
| Native iOS crashes | Kept on the phone, sent at the next start. PostHog's iOS SDK calls this experimental |
| Android's native crashes | Not captured: the filter for them isn't written (iOS only for now) |

**Sent:** the error's type, its stack trace (functions, files, lines, addresses), whether it was fatal, the ids of the libraries in the trace, and "Sent with every event". The message always reads "message not sent".

**Not covered:** a crash before the user allows sharing or before PostHog has started, and errors the app catches. Film hand-overs keep going to `client_events` (#632).

**Switch in PostHog:** exception autocapture has to be on in the project's error tracking settings, or native crashes are thrown away on the phone.

**Symbols.** Dart traces are readable as they are. Native ones need each build's symbols: the Runner target's last build phase, `Upload Crash Symbols`, uploads them when archiving. A failed upload only warns; the symbols stay in the archive.

**Check on a phone:** build with `POSTHOG_UPLOAD_SYMBOLS=1 flutter build ios --release --dart-define=ANALYTICS_DEV=true`. Profile then shows two test buttons under the switch: a Dart error, and a native crash (open the app again to send it).

**Swift tests** (not in CI):

```bash
flutter build ios --simulator --debug --config-only
xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner -only-testing:RunnerTests -destination 'platform=iOS Simulator,name=<simulator>' -clonedSourcePackagesDirPath build/ios/SourcePackages
```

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

   Until it's set, an account that allowed analytics can't be deleted: nothing is removed and the sheet shows Try again.
3. **`.env` on every machine that builds the app:** `POSTHOG_API_KEY=<the project token>`.
4. **Exception autocapture:** turn it on in PostHog's error tracking settings.
5. **Symbols, on the Mac that archives:** `brew install posthog/tap/hog`, then `hog auth login` (project 423842, EU).

## Deletion

The phone keeps the ids each account has sent under and passes them to `delete_account`, which deletes those persons and queues their events for deletion. Ids from an earlier install or another phone aren't known, so that data can't be found; it holds nothing that names the user.
