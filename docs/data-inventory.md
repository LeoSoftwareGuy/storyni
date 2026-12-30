# Data inventory

What personal data Storyni collects or creates, where it goes, how long it stays and how it is deleted. The source for the privacy policy and the App Store privacy label (#656, #670).

Facts come from the code as of 2026-12-30 (`main` at `c6e893bd`), plus what Leo confirmed about vendor settings and what the vendors' own pages say (read 2026-12-30 unless dated otherwise). Anything the code can't show is marked **Unsure** and listed in [§8](#8-to-confirm-before-the-policy-is-published). Not legal advice.

**Update this file in any PR that adds a table, a column with user data, an SDK or an outside service.**

## Contents

1. [Who receives data](#1-who-receives-data)
2. [What we store on the server](#2-what-we-store-on-the-server)
3. [What goes to Anthropic](#3-what-goes-to-anthropic)
4. [What stays on the phone](#4-what-stays-on-the-phone)
5. [Logs and error reports](#5-logs-and-error-reports)
6. [PostHog](#6-posthog)
7. [Deletion](#7-deletion)
8. [To confirm before the policy is published](#8-to-confirm-before-the-policy-is-published)
9. [App Store privacy label](#9-app-store-privacy-label)
10. [Gaps](#10-gaps)

## 1. Who receives data

**Data controller:** a private individual in Estonia, not a company. The name and postal address go in the published policy; they're left out here because this repo is public. **Privacy contact:** privacy@storyni.app, forwarded by Cloudflare. **Minimum age:** 16 (the app doesn't ask for age). All from Leo, 2026-12-30.

| Who | What they get | Why | Where |
|---|---|---|---|
| **Supabase** (database, file storage, sign-in, server functions) | Everything in §2 | Runs the app | North EU (Stockholm), `eu-north-1`; Pro plan since 2026-12-30 |
| **Anthropic** (Claude API) | Photos in the film, all of the memory's notes, captions, places (§3) | Describes photos and picks the film's words | Stored in the US. Processed there or in other countries in Europe, Asia and Australia: we set no region, and no EU-only option exists ([servers](https://privacy.claude.com/en/articles/7996890-where-are-your-servers-located-do-you-host-your-models-on-eu-servers), [data residency](https://platform.claude.com/docs/en/manage-claude/data-residency)) |
| **RevenueCat** | Supabase user id, purchases and subscription state; whatever its SDK sends by default | Film passes and Pro | US, on Amazon Web Services ([privacy policy](https://www.revenuecat.com/privacy)) |
| **Apple** | Payment (we never see card details); Sign in with Apple; possibly dictation audio (§4) | Purchases, sign-in, dictation | Apple |
| **Google** | Google sign-in, if chosen; the phone's IP address when the app shows a Google profile picture. Fonts are bundled, so nothing is fetched for them (#682) | Sign-in, avatar | Google |
| **PostHog** | Usage events and crash reports under a random id, only after the user allows it (§6) | Improving the app, fixing crashes | EU Cloud, Frankfurt |

| **Resend** | The email address, and the full text of each sign-in email, its link included (confirm sign-up, reset password and so on); delivery logs. Open and click tracking are off (Leo checked, 2026-12-30) | Sending those emails, through Supabase, from hello@storyni.app | **Sent** from the EU (Ireland), but **stored in the US**: content, logs and account data, whatever the sending region ([regions](https://resend.com/docs/dashboard/domains/regions), [GDPR page](https://resend.com/security/gdpr)). Kept 30 days |
| **Cloudflare** | Emails people send to privacy@storyni.app, which it forwards to our mailbox. It also serves the storyni.app website (#612), so it gets a visitor's IP address, browser and the address opened. The site has no cookies or analytics, and a password reset link's secret never reaches it | Answering privacy requests; the website | **Unsure** |

### Data processing agreements and transfers outside the EU

"SCCs" are the EU's standard contractual clauses. "DPF" is the EU-US Data Privacy Framework; the status is what the [official list](https://www.dataprivacyframework.gov/list) showed on 2026-12-30.

| Vendor | How the agreement applies | Contracting company | On the DPF list | Basis for transfers |
|---|---|---|---|---|
| **Supabase** | Part of its [Terms](https://supabase.com/terms) (§7(b)), no separate signature; accepting them counts as signing the SCCs ([DPA](https://supabase.com/legal/dpa) §12.2) | Supabase Pte. Ltd., Singapore | No | SCCs. The project's data is stored in Sweden |
| **Anthropic** | Part of its [Commercial Terms](https://www.anthropic.com/legal/commercial-terms) (section C) | Anthropic Ireland, Limited, for customers in the EEA | No | SCCs (modules 2 and 3, [DPA](https://www.anthropic.com/legal/data-processing-addendum)). The DPA doesn't name the Irish company or say how it passes data on to the US: **for the lawyer** |
| **RevenueCat** | Part of its [Terms](https://www.revenuecat.com/terms) (§4.2), no separate signature | RevenueCat, Inc., US (Delaware) | No | SCCs (modules 2 and 3, [DPA](https://www.revenuecat.com/dpa) §11) |
| **PostHog** | Generated in its dashboard, signed by PostHog, in force once we sign it ([DPA](https://posthog.com/dpa)). Signed (Leo, 2026-12-30): keep the copy | PostHog, Inc., US | **Yes**, active | DPF (§10.3 of the DPA), and SCCs. Data is stored in Germany; Cloudflare may carry it anywhere on its way ([subprocessors](https://posthog.com/subprocessors)) |
| **Resend** | Pre-signed, in force on sign-up ([GDPR page](https://resend.com/security/gdpr)) | Plus Five Five, Inc., US | **Yes**, "Active - Re-certification under Review" | DPF, and SCCs that hold without it ([DPA](https://resend.com/legal/dpa)) |

### Legal basis

From Leo, 2026-12-30; a lawyer reviews the final policy.

| Use | Basis |
|---|---|
| The app itself, sign-in emails, purchases, and films including the Storyni Director | Contract. The app also asks before anything goes to Anthropic (§3); Apple requires that |
| Analytics and crash reports (PostHog) | Consent |
| Film error reports (`client_events`) | Legitimate interest: fixing bugs |

No ads, no ad SDKs, no data sold, no tracking across other apps. Places are looked up in a list bundled with the app, so no map or geocoding service gets a location.

## 2. What we store on the server

All in Supabase. "Account" means it's kept until the user deletes the item, its memory or the account; there is no time limit.

| Data | Where (table or bucket) | Why | Kept |
|---|---|---|---|
| **Account**: email, password (handled by Supabase Auth), sign-in provider, language of its emails (#612); for Google also name and picture link | `auth.users` | Sign-in | Account |
| **Profile**: username (typed, or the Google name), bio, avatar, app and dictation language | `profiles`, bucket `avatars` | Profile; films may sign notes with the first name | Account |
| **Memories**: name, destination, dates, vibes, cover, city, country, the place's coordinates, time zone | `trips`, bucket `trip-photos` | The journal and films | Account |
| **Photos**: a resized JPEG (shorter side at most about 2048 px, embedded metadata removed), and a 512 px copy of it for the Storyni Director (#672) | bucket `trip-photos` | The journal and films | Account |
| **Photo details**: caption, typed place, time taken, time offset, country, in-film choice, and **exact GPS coordinates** only if the user allows location | `photos` | Timeline, country, film | Account |
| **Photo descriptions made by AI**: up to 12 words, setting, number of people, energy, quality, score. The prompt forbids names, identity, age, ethnicity and relationships | `photo_analysis` | Film planning, reused between builds | Goes with the photo |
| **Notes**: text, time, whether dictated, linked photo | `journal_notes` | The journal and films | Account |
| **Plans**: title, day, time, place, done | `quests` | Trip plan | Account |
| **Checklists**: items, checked | `checklist_items` | Packing list | Account |
| **Expenses**: name, amount, category, day | `expenses` | Trip budget (typed by the user; no bank data) | Account |
| **Stars, bonus tasks, achievements** | `points_ledger`, `bonus_task_assignments`, `user_achievements` | Rewards | Account |
| **Films**: the film's content, plus the AI run's record. Both can hold **copies of notes, captions and places** | `wrap_ups` | Playing the film | Goes with the memory |
| **Storyni Director answer**: on or off, which wording was shown, when | `storyni_director` | Proof of permission for the AI (#672) | Account |
| **AI refresh counters** | `director_refreshes`, `director_locks` | Daily limits | Goes with the memory |
| **Purchases**: product, store, transaction id, pass balance, unlocked films, Pro status and expiry | `film_pass_ledger`, `film_unlocks`, `entitlements` | Giving what was bought | Account (the ledger and first-film id outlast a deleted memory) |
| **Purchase webhook events**: event id, type, user id, time | `revenuecat_events` | Not crediting twice | No limit; the user id is removed on Delete account, and never stored for an account that's gone (#683) |
| **Film error reports** | `client_events` | Fixing bugs | 90 days at most (§5) |

`photos.people_tags` exists and the app reads it, but nothing in the app writes it.

### Who can see it

- **The user**: only their own rows and files. Row-level security is on, both buckets are private, and files open through signed links that expire.
- **Other users**: nobody. There is no sharing or public profile in `main`. A film the user exports and shares themselves is outside our control.
- **Us**: whoever holds the Supabase dashboard login or the service-role key can read everything. Data is not end-to-end encrypted. The policy should say so plainly.

## 3. What goes to Anthropic

Sent by the `generate_wrap_up` server function, never by the phone. Model `claude-sonnet-5`.

**Permission (#672):** only for an account that turned the Storyni Director on. The app asks right after sign-up, naming Anthropic, and again when Film is tapped while it's off; a Profile switch turns it off. The server checks before every call, and sends nothing if the check fails.

**When:** a film is built and the AI is due to look (`film-refresh-rules.md`: at most 3 counted runs a memory and 12 a person a day). A locked preview gets one run. Memories with no film built send nothing.

| Call | Sent |
|---|---|
| Photo description | The 512 px copies of the photos, as signed links valid for 5 minutes that Anthropic opens. At most 120 a memory, only those set to show in the film, and only new or changed ones |
| Word picking | Memory name, destination, dates, vibes; **the full text of every note** with its time; captions, typed places, times and AI descriptions of photos in the film; and the candidate lines made from them |

Neither request includes the email, username, GPS coordinates, plans, checklists or expenses. The signed photo link does contain the user id in its path, and notes contain whatever the user wrote. Photos can show other people.

**Photo size:** only the 512 px JPEG copies the app stores next to each photo (#672). A photo without a copy isn't sent; the photo itself never is.

Anthropic's terms, read 2026-12-29 (contract terms, not code; re-check before release):

- **Training:** "Anthropic may not train models on Customer Content from Services." ([Commercial Terms](https://www.anthropic.com/legal/commercial-terms), section B, effective June 17, 2025). Feedback we choose to send Anthropic is treated separately.
- **Retention:** API inputs and outputs are deleted "within 30 days of receipt or generation" ([Privacy Center](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data)). Exceptions include the law and usage-policy enforcement: flagged content is kept up to 2 years, and its safety scores up to 7. The page also mentions separate retention for some "Covered Models"; whether ours is one is **Unsure**.

## 4. What stays on the phone

| Data | Notes | Removed by |
|---|---|---|
| Sign-in session | Kept by `supabase_flutter` | Log out, Delete account |
| Settings: language, dictation language, reduce flashing, reminders, last expense category | Phone-wide, not per account | Uninstall (kept on purpose after Delete account, #658) |
| Per-account flags (`*_<user id>`) | e.g. "second memory note seen"; the analytics answer and the account's random PostHog ids | Delete account, uninstall |
| Analytics waiting to be sent | Events from before the user is asked: in memory only. After Allow, PostHog's SDK may keep unsent events and crash reports on disk | Not now, signing out or closing the app, for the first kind. **Unsure** for the SDK's own queue |
| Cached photos | Shared image cache | Log out (#681), Delete account. Kept if a session ends by itself |
| Reminders | Scheduled locally; some include the memory's name. No push service | Signing out, however it happens (#681) |
| Exported video | A temporary file, deleted when the save sheet closes or at next launch. The saved copy is in the user's Photos | The user |

**Permissions:** camera, photo library (add and pick), location, microphone, speech recognition, notifications.

- **Location** is asked for so we may keep the GPS already inside a photo. The app never reads the phone's live position.
- **Dictation** uses Apple's speech recogniser. The app doesn't force on-device recognition, so Apple may process the audio on its servers. We never receive or store audio, only the text.

## 5. Logs and error reports

- **`client_events`**: written when a film crashes and another takes over. Holds user id, memory id, both film names, error text (1,000 characters at most), stack trace, app version, phone model. The app can only insert. A nightly job (03:17 UTC) deletes rows older than 90 days, and rows go with the account.
- **Server function logs** (Supabase): user and memory ids, error text, AI token counts. On a failed AI call they can hold up to 4,000 characters of Anthropic's reply, which may quote the user's words. `delete_account` logs the user id after a deletion. Kept about 7 days on the Pro plan. Supabase's [logs page](https://supabase.com/docs/guides/telemetry/logs) states 7 days for API and database logs and doesn't name function logs.
- **Supabase's own request and sign-in logs** are kept 7 days for the API and database (Pro). They probably include IP addresses. **Unsure**: platform behaviour, not in our code; how long sign-in logs are kept isn't stated.
- **Database backups** (Supabase): daily, the last 7 days on the Pro plan ([backups page](https://supabase.com/docs/guides/platform/backups)). So deleted rows stay in a backup for up to about 7 days. Photos and avatars aren't in them, only the files' names and details.
- **Phone logs**: some errors are written to the device's own log. They aren't sent to us.

## 6. PostHog

Details, with every event: `docs/analytics.md`.

- **When:** only after the user taps **Allow** on "Help improve Storyni", once per account on each phone. The SDK isn't started before that. One switch covers events and crash reports, and Profile turns it off. The few events from before the question wait in memory: Allow sends them, Not now forgets them.
- **Who it says you are:** a random id made by PostHog, never the user id, a hash of it or the email. We don't store it on our server; only the phone knows which account it belongs to. A reinstall or a second phone gets a new one.
- **Where:** PostHog Cloud EU (Frankfurt), project 423842.

| Sent | What |
|---|---|
| Events | What was done, not what was written: e.g. app opened, memory created, note added, film watched, video saved, purchase completed |
| Details of an event | Only numbers, yes / no and names from the code: which film style, how many memories, sign-up method (email, Apple, Google), which product was bought, where a sheet was opened from |
| With each event | App version, phone model, a session id, SDK version, whether it's a test build |
| About the person | App language, app version, phone model, plan (free / pass / Pro) |
| Crash reports | The error's type and stack trace. The message is always replaced, since it could quote a note |

- **Never sent:** email, name, note text, captions, photos, places, memory names, our user or memory ids. A filter on the phone drops anything not on the list.
- **Off:** session replay, screen recording, automatic capture of taps and screens, location from the IP address, surveys, ads.
- **IP address:** PostHog receives it with each request, as any server does, and the project is set to **discard it** (Leo checked it in PostHog, 2026-12-30).
- **Kept:** PostHog's pricing page says 1 year for events on the free plan (read 2026-12-29). Crash reports follow the same limit, expired events go in monthly batches ([retention](https://posthog.com/docs/data/events-retention)), and backups hold events for about two weeks more.
- **Deleted:** with Delete account (§7). Turning the switch off stops sending; what was sent stays until Delete account or PostHog's own limit.

## 7. Deletion

| Action | What goes |
|---|---|
| Delete a note, plan, expense or checklist item | The row, at once. A deleted note also leaves the memory's film (below) |
| Delete a photo | The row, its AI description and the notes written on it; then the file. It also leaves the memory's film (below) |
| Delete a memory | Everything under it, including the film; then its files. Purchase history stays, and an error report loses its memory id |
| **Delete account** (Profile, #656) | See below |
| 90-day purge | `client_events` only |

**Films after a delete (#684):** the AI's record loses every copied text in the same step as the delete. The film itself is built again without the deleted note or photo: a kept film right after the delete, or on its next open if that fails; a draft on its next open. Until then the stored film still holds the old copy, but it never plays. Films from before #684 that held deleted words are cleaned the same way, on their next open. Videos already saved or shared can't be changed.

Files are removed after the row, best effort: if that step fails, the file stays, unreachable in the app, until Delete account.

**Delete account**, in this order; if a step fails, it stops and can be retried:

1. Sign in with Apple users: the Apple token is revoked. If that fails, nothing is deleted.
2. PostHog: the phone sends the account's random ids, and the server deletes those persons and queues their events for deletion, with a service-account key that can only write persons (Leo checked it in PostHog, 2026-12-30). If that fails, nothing of ours is deleted.
3. All files under the user's folder in both buckets.
4. The RevenueCat customer record.
5. The user id in `revenuecat_events` is blanked; event id, type and time stay.
6. The sign-in user. Every table above goes with it (a CI test checks this).
7. On the phone: session, per-account flags, photo cache and reminders.

**Not removed by us:** Apple's purchase records (and an active Pro subscription, which the user must cancel with Apple), videos saved to Photos, anything Anthropic still holds, sign-in emails and their logs at Resend until they expire (30 days), server logs until they expire (about 7 days, §5), and Supabase's database backups (7 days, §5). **PostHog data from an earlier install or another phone** isn't deleted either: its random id isn't known to us, and it holds nothing that names the user. PostHog deletes events some time after the request, not at once.

## 8. To confirm before the policy is published

1. Supabase: that IP addresses are logged, and how long function and sign-in logs are kept.
2. Anthropic: whether our model is a "Covered Model" (§3), and that the account has no setting that allows training.
3. RevenueCat: what the SDK sends by default, and retention while the account is open.
4. PostHog: what its SDK keeps on the phone after the switch is turned off.
5. For the lawyer: how Anthropic Ireland passes data on to the US (§1), and the legal bases (§1).

Answered by Leo on 2026-12-30: Supabase's region and plan, the controller, the contact, the minimum age, the agreements, the legal bases, and who sends the sign-in emails.

## 9. App Store privacy label

Apple counts data as collected when it leaves the phone and is kept longer than needed to answer the request. Third-party SDKs count too.

**Used for tracking: No**, for everything. No App Tracking Transparency prompt.

| Apple's type | Declare | Linked to the user | Purpose |
|---|---|---|---|
| Contact Info: Email Address | Yes | Yes | App Functionality |
| Contact Info: Name | Yes (username, or Google name) | Yes | App Functionality |
| User Content: Photos or Videos | Yes | Yes | App Functionality |
| User Content: Other User Content (notes, captions, plans, checklists, expenses) | Yes | Yes | App Functionality |
| Location: Precise Location | Yes (GPS from photos, unrounded) | Yes | App Functionality |
| Purchases: Purchase History | Yes | Yes | App Functionality |
| Identifiers: User ID | Yes | Yes | App Functionality |
| Diagnostics: Crash Data | Yes (`client_events`; PostHog) | **Yes** | App Functionality |
| Usage Data: Product Interaction | Yes (PostHog, opt-in) | No: a random id we don't store with the account | Analytics |
| Audio Data | Probably no: we never receive it | – | **Unsure**: check Apple's rule for its own speech service |
| Financial Info | Probably no: trip expenses fit Other User Content | – | **Unsure** |
| Identifiers: Device ID | **Unsure**: check RevenueCat's and PostHog's own label guidance | – | – |

**Crash Data must be declared as linked**, although PostHog's crash reports aren't: `client_events` stores the user id, and the label has one answer per type.

No `PrivacyInfo.xcprivacy` for the app itself was found in `ios/`. Check in Xcode whether one is needed before submission.

## 10. Gaps

**Open**

1. **Webhook rows from before #683** may still hold the id of an account deleted earlier.
2. App Store Guideline 5.1.2(i)'s exact wording still needs a check on Apple's page before release.

**Closed**

- The app asks before anything goes to Anthropic, and names it (#672).
- A deleted account's id no longer comes back through RevenueCat (#683).
- Signing out cancels reminders, and Log out clears cached photos (#681).
- Fonts are bundled, not fetched from Google (#682).
- Deleted notes and photos leave the films, kept ones too (#684; §7 says when).
