# Release checklist

What must be done before the App Store submission. One line per item,
with its issue; tick it in the PR that closes it. Add an item here as
soon as something is known to block release.

## Blockers

- [ ] **Music:** replace the Content ID registered tracks (Golden Vows' "Wedding - Wedding Music", Sunkissed's "Afrobeat") and confirm Sky Story's track source and licence for Instagram, TikTok and YouTube (#630). Shared videos (#617 PR 4) may otherwise be claimed or muted.
- [x] **Delete account** in Profile: deletes the auth user and everything linked, including Storage files and `client_events` (#656; Apple Guideline 5.1.1(v)).
- [ ] **Sign in with Apple revocation secrets** set on the Supabase project: `APPLE_TEAM_ID`, `APPLE_SIGN_IN_KEY_ID`, `APPLE_SIGN_IN_PRIVATE_KEY` (#656). Until then an Apple account can't be deleted (nothing is deleted, the sheet shows Try again). Then delete a test Apple account on the phone.
- [ ] **Analytics and crash reporting:** PostHog Cloud EU, opt-in (#670; replaces #650's Sentry plan).
- [ ] **Third-party AI disclosure:** the app doesn't tell users that film photos and notes go to Anthropic, nor ask permission. Check App Store Guideline 5.1.2(i) and decide (`docs/data-inventory.md` §10).
- [ ] **Privacy policy** (`PRIVACY_URL` in `.env`): film-playback error reports are linked to the account, used only to fix bugs, kept at most 90 days and deleted with the account (#632, #651); analytics and crash reporting (#670); how to delete an account (#656). Write it, and the App Store privacy label, from `docs/data-inventory.md`, after confirming its §8.
- [ ] **Russian copy:** review every string marked `x-review: pending` in `lib/l10n/app_ru.arb`.

## Build

- [ ] Archive with `flutter build ipa` (or archive in Xcode right after it): the `Check Release Flags` build phase refuses an archive built with `PLAN_INSPECTOR` or a `tool/` entry point (#647).
- [ ] The `WRAP_UP_DEV_USER_IDS` function secret lists only dev accounts (#647).
