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
| `$geoip_disable` | A switch for PostHog, not data about the user |
| `$sent_at` | When the SDK sent the batch (added after the filter) |

There is no `$process_person_profile`: the app makes a person for every id (`PostHogPersonProfiles.always`, so Delete account can find its events), and the SDK sends that switch only when profiles are off. The filters still let it through in case an SDK update starts sending it.

Person properties: `app_language`, `app_version`, `device_model`, and `plan` (`free`, `pass` with passes left, `pro`) once the app has read it. They travel as `$set`. PostHog also adds `$set_once.$initial_app_version` on its own.

## Events

| Event | When |
|---|---|
| `app_opened` | Once per app start, when analytics is allowed (also right after Allow) |
| `signup_finished` | On Allow, for an account less than a day old. `method`: `email`, `apple`, `google` |
| `director_onboarding_shown` | "Meet the Storyni Director" comes up |
| `director_turned_on` | `source`: `onboarding`, `film_sheet`, `profile` |
| `director_not_now` | Not now on the onboarding screen (not on the Turn on sheet) |
| `director_turned_off` | Confirmed in Profile |
| `memory_created` | `memory_index`: how many memories the user has with this one (left out if Home hasn't loaded; deleted ones don't count) |
| `photo_added`, `note_added`, `plan_item_added`, `checklist_item_added`, `expense_added` | Once per item, after the server has it. Edits don't count |
| `film_button_tapped` | The Journal's Film button. `is_ready`: false when it's dimmed; `is_first_film` |
| `film_watched_to_end` | The full film reached its end, once per opening. `film_template`, `is_first_film` |
| `preview_seen` | A preview reached its stop, once per opening. `film_template` |
| `refresh_cap_hit` | A film opened with changes waiting and the day's refreshes used |
| `unlock_sheet_shown` | `source`: `preview`, `profile` |
| `unlock_sheet_closed_without_purchase` | `source`, `product` (the option selected when it closed) |
| `purchase_completed` | The App Store charged. `source`, `product`. Not counted: an Ask to Buy approved after the sheet has closed |
| `video_saved` | The video reached Photos. `film_template` |
| `video_shared` | Sent from the share sheet, not just opened. `film_template` |

`product` is `film_pass_1`, `film_pass_3` or `pro_yearly`. `film_template` is `sky_story`, `golden_vows`, `neon_night`, `field_notes`, `first_snow`, `sunkissed` or `classic`. `is_first_film` is the account's first free film, or the one that would be; it's left out when it can't be read (offline).

The filter lets through only an event's own properties, and only numbers, yes / no and names from the code, so text a user wrote can't pass.

**Before the user is asked.** The Director's screen comes before the consent screen, so events from then wait in memory (20 at most). Allow sends them; Not now, signing out or closing the app forgets them.

**No `signup_started`.** Consent comes after signing up, so it could only ever be sent by people who finished, and would always equal `signup_finished`. The funnel covers people who allowed analytics only.

## Crash reports

Sent as PostHog's `$exception`, on the same switch as the events.

| What | How |
|---|---|
| Uncaught Dart and Flutter errors | Sent at once |
| Native iOS crashes | Kept on the phone, sent at the next start. PostHog's iOS SDK calls this experimental |
| Android's native crashes | Not captured: the filter for them isn't written (iOS only for now) |

**Sent:** the error's type, its stack trace (functions, files, lines, addresses), whether it was fatal, the ids of the libraries in the trace, and "Sent with every event". The message always reads "message not sent". A native crash in PostHog also shows the app's build number, its bundle id (`$app_build`, `$app_namespace`) and the release its symbols were uploaded for.

**Not covered:** a crash before the user allows sharing or before PostHog has started, and errors the app catches. Film hand-overs keep going to `client_events` (#632).

**Switch in PostHog:** exception autocapture has to be on in the project's error tracking settings, or native crashes are thrown away on the phone. On since 2027-01-02 (#699). The phone reads the setting when the app starts, so after changing it open the app once before testing.

**Symbols.** Dart traces are readable as they are. Native ones need each build's symbols: the Runner target's last build phase, `Upload Crash Symbols`, uploads them when archiving. A failed upload should only warn, but without `hog` it makes `flutter build ipa` fail after the archive (#706); the symbols stay in the archive. With the symbols `hog` also sends PostHog the version and the git branch, commit and repo address.

**Check on a phone** (done on an iPhone 17 Pro Max, 2027-01-02, #699):

1. `hog auth status` shows project 423842 on `https://eu.posthog.com`.
2. Build, which also uploads the symbols ("Uploaded 4 symbol sets" with `-v`), and install:

   ```bash
   POSTHOG_UPLOAD_SYMBOLS=1 flutter build ios --release --dart-define=ANALYTICS_DEV=true
   xcrun devicectl device install app --device <UDID> build/ios/iphoneos/Runner.app
   ```

3. In Profile, with "Help improve Storyni" on, two test buttons show under the switch. Tap "Test: Dart error", wait a few seconds, then tap "Test: native crash": the app closes.
4. Open the app again for at least 30 seconds: a native crash is sent at the next start. Events go in batches and can take a few minutes to show.
5. In PostHog's error tracking there's a `StateError` and a `SIGABRT`, with `environment=dev`. The frames in `Runner`, `App` (Dart) and `Flutter` have function names and files. Apple's own (`UIKitCore`, `CoreFoundation`) stay as addresses: their symbols aren't ours to upload.

The buttons are never in a TestFlight build, as an archive with `ANALYTICS_DEV` is refused. There, check that the archive's symbols were uploaded.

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
2. **Deletion key:** a PostHog service account's key with only the `person:write` scope, for this project (not a person's own key). The secret keeps its first name, `POSTHOG_PERSONAL_API_KEY`. Store it (typed, never pasted into chat, an issue or a commit):

   ```bash
   read -s PH_KEY && supabase secrets set POSTHOG_PERSONAL_API_KEY="$PH_KEY" --project-ref <project-ref>; unset PH_KEY
   ```

   Until it's set, an account that allowed analytics can't be deleted: nothing is removed and the sheet shows Try again.
3. **`.env` on every machine that builds the app:** `POSTHOG_API_KEY=<the project token>`.
4. **Exception autocapture:** turn it on in PostHog's error tracking settings.
5. **Symbols, on the Mac that archives** (before TestFlight, `docs/release-checklist.md`): `brew install posthog/tap/hog`, then `hog auth login` (project 423842, EU).

## Deletion

The phone keeps the ids each account has sent under and passes them to `delete_account`, which deletes those persons and queues their events for deletion. Ids from an earlier install or another phone aren't known, so that data can't be found; it holds nothing that names the user.
