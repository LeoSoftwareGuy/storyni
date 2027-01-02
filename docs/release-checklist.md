# Release checklist

What must be done before the App Store submission. One line per item,
with its issue; tick it in the PR that closes it. Add an item here as
soon as something is known to block release.

## Blockers

- [ ] **Music:** replace the Content ID registered tracks (Golden Vows' "Wedding - Wedding Music", Sunkissed's "Afrobeat") and confirm Sky Story's track source and licence for Instagram, TikTok and YouTube (#630). Shared videos (#617 PR 4) may otherwise be claimed or muted.
- [x] **Delete account** in Profile: deletes the auth user and everything linked, including Storage files and `client_events` (#656; Apple Guideline 5.1.1(v)).
- [ ] **Sign in with Apple revocation secrets** set on the Supabase project: `APPLE_TEAM_ID`, `APPLE_SIGN_IN_KEY_ID`, `APPLE_SIGN_IN_PRIVATE_KEY` (#656). Until then an Apple account can't be deleted (nothing is deleted, the sheet shows Try again). Then delete a test Apple account on the phone.
- [x] **Crash reporting** (PostHog, #670, `docs/analytics.md`): exception autocapture on in PostHog, a Dart error and a native crash from a phone both arrive.
- [ ] **Storyni Director** (#672, `docs/storyni-director.md`; App Review Guideline 5.1.2(i)): the permission screens are in the app; "small copies" and "What exactly is sent" match what the code sends; the Russian wording is reviewed; Anthropic's terms are re-checked for "Never used to train AI".
- [x] **Director secrets:** `WRAP_UP_DIRECTOR_USER_IDS` and `WRAP_UP_DEV_USER_IDS` must both be unset on the live Supabase project at launch (`supabase secrets list` shows neither; both unset since 2027-01-02). A list of ids in the first gives AI films to those accounts only; any id in the second allows uncounted director reruns (#694, #647). Then a brand-new account with the Director on gets an AI-made film (`wrap_ups.director` filled).
- [ ] **App Review note** in App Store Connect for the Storyni Director, with a screenshot of its screen: it uses Claude by Anthropic, it's the film engine, it asks right after sign-up and when Film is tapped while off, and the free journal works without it (#672).
- [ ] **Privacy policy** (`PRIVACY_URL` in `.env`): film-playback error reports are linked to the account, used only to fix bugs, kept at most 90 days and deleted with the account (#632, #651); analytics and crash reporting (#670); how to delete an account (#656). Write it, and the App Store privacy label, from `docs/data-inventory.md`, after confirming its §8. The controller's name and postal address go in the published policy only, not in this public repo.
- [ ] **Age:** the App Store age rating matches the policy's minimum age, 16 (#670).
- [ ] **Russian copy:** review every string marked `x-review: pending` in `lib/l10n/app_ru.arb`.
- [ ] **PostHog setup** (#670, `docs/analytics.md`): the `POSTHOG_PERSONAL_API_KEY` function secret (without it an account that allowed analytics can't be deleted), discarding client IP data switched on (Leo checked this and the service-account key in PostHog, 2026-12-30), `POSTHOG_API_KEY` in the release Mac's `.env`. Then delete a test account that allowed analytics and check its person is gone.
- [ ] PostHog dashboard Storyni · core: switch the dashboard filter from environment = dev to production at launch (#670, https://eu.posthog.com/project/423842/dashboard/1262482).

## Before TestFlight

- [x] **Native crash symbols** (#670, `docs/analytics.md`): on the Mac that archives, `brew install posthog/tap/hog` and `hog auth login` (project 423842, EU). Then build with `POSTHOG_UPLOAD_SYMBOLS=1`, crash it with the test button and check the native trace is readable in PostHog. Until then native crashes arrive, but unreadable.
- [x] **App Store signing:** on the Mac that archives, sign in to the Apple Developer account in Xcode → Settings → Accounts. Without it `flutter build ipa` archives but can't export the IPA ("No Accounts", no "iOS Distribution" certificate; found in #699).

## Build

- [ ] Archive with `flutter build ipa` (or archive in Xcode right after it): the `Check Release Flags` build phase refuses an archive built with `PLAN_INSPECTOR` or a `tool/` entry point (#647).
- [ ] **RevenueCat key:** the release Mac's `.env` has the production App Store key (`appl_…`) as `REVENUECAT_IOS_API_KEY`; an archive with the Test Store key, or none, is refused (#695). Then buy a Film pass in a TestFlight build (sandbox): the webhook puts it in `film_pass_ledger`.
