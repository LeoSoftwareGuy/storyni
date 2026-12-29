# Data inventory

What personal data Storyni collects or creates, where it goes, how long it stays and how it is deleted. The source for the privacy policy and the App Store privacy label (#656, #670).

Facts come from the code as of 2026-12-29 (`main` at `9c2786a0`). Anything the code can't show is marked **Unsure** and listed in [§8](#8-to-confirm-before-the-policy-is-published). Not legal advice.

**Update this file in any PR that adds a table, a column with user data, an SDK or an outside service.**

## Contents

1. [Who receives data](#1-who-receives-data)
2. [What we store on the server](#2-what-we-store-on-the-server)
3. [What goes to Anthropic](#3-what-goes-to-anthropic)
4. [What stays on the phone](#4-what-stays-on-the-phone)
5. [Logs and error reports](#5-logs-and-error-reports)
6. [PostHog (not live yet, #670)](#6-posthog-not-live-yet-670)
7. [Deletion](#7-deletion)
8. [To confirm before the policy is published](#8-to-confirm-before-the-policy-is-published)
9. [App Store privacy label](#9-app-store-privacy-label)
10. [Gaps found while writing this](#10-gaps-found-while-writing-this)

## 1. Who receives data

| Who | What they get | Why | Where |
|---|---|---|---|
| **Supabase** (database, file storage, sign-in, server functions) | Everything in §2 | Runs the app | **Unsure**: the region isn't in the repo |
| **Anthropic** (Claude API) | Photos in the film, all of the memory's notes, captions, places (§3) | Describes photos and picks the film's words | **Unsure**: the code sets no region |
| **RevenueCat** | Supabase user id, purchases and subscription state; whatever its SDK sends by default | Film passes and Pro | **Unsure** |
| **Apple** | Payment (we never see card details); Sign in with Apple; possibly dictation audio (§4) | Purchases, sign-in, dictation | Apple |
| **Google** | Google sign-in, if chosen. Also the phone's IP address when the app downloads its fonts (Roboto, Fraunces) from `fonts.gstatic.com`, and when it shows a Google profile picture | Sign-in, fonts, avatar | Google |
| **PostHog** | Nothing yet (§6) | Analytics and crash reports, after #670 | EU Cloud, Frankfurt |

No ads, no ad SDKs, no data sold, no tracking across other apps. Places are looked up in a list bundled with the app, so no map or geocoding service gets a location.

## 2. What we store on the server

All in Supabase. "Account" means it's kept until the user deletes the item, its memory or the account; there is no time limit.

| Data | Where (table or bucket) | Why | Kept |
|---|---|---|---|
| **Account**: email, password (handled by Supabase Auth), sign-in provider; for Google also name and picture link | `auth.users` | Sign-in | Account |
| **Profile**: username (typed, or the Google name), bio, avatar, app and dictation language | `profiles`, bucket `avatars` | Profile; films may sign notes with the first name | Account |
| **Memories**: name, destination, dates, vibes, cover, city, country, the place's coordinates, time zone | `trips`, bucket `trip-photos` | The journal and films | Account |
| **Photos**: a resized JPEG (at most about 2048 px, embedded metadata removed) | bucket `trip-photos` | The journal and films | Account |
| **Photo details**: caption, typed place, time taken, time offset, country, in-film choice, and **exact GPS coordinates** only if the user allows location | `photos` | Timeline, country, film | Account |
| **Photo descriptions made by AI**: up to 12 words, setting, number of people, energy, quality, score. The prompt forbids names, identity, age, ethnicity and relationships | `photo_analysis` | Film planning, reused between builds | Goes with the photo |
| **Notes**: text, time, whether dictated, linked photo | `journal_notes` | The journal and films | Account |
| **Plans**: title, day, time, place, done | `quests` | Trip plan | Account |
| **Checklists**: items, checked | `checklist_items` | Packing list | Account |
| **Expenses**: name, amount, category, day | `expenses` | Trip budget (typed by the user; no bank data) | Account |
| **Stars, bonus tasks, achievements** | `points_ledger`, `bonus_task_assignments`, `user_achievements` | Rewards | Account |
| **Films**: the film's content, plus the AI run's record. Both can hold **copies of notes, captions and places** | `wrap_ups` | Playing the film | Goes with the memory |
| **AI refresh counters** | `director_refreshes`, `director_locks` | Daily limits | Goes with the memory |
| **Purchases**: product, store, transaction id, pass balance, unlocked films, Pro status and expiry | `film_pass_ledger`, `film_unlocks`, `entitlements` | Giving what was bought | Account (the ledger and first-film id outlast a deleted memory) |
| **Purchase webhook events**: event id, type, user id, time | `revenuecat_events` | Not crediting twice | No limit; the user id is removed on Delete account |
| **Film error reports** | `client_events` | Fixing bugs | 90 days at most (§5) |

`photos.people_tags` exists and the app reads it, but nothing in the app writes it.

### Who can see it

- **The user**: only their own rows and files. Row-level security is on, both buckets are private, and files open through signed links that expire.
- **Other users**: nobody. There is no sharing or public profile in `main`. A film the user exports and shares themselves is outside our control.
- **Us**: whoever holds the Supabase dashboard login or the service-role key can read everything. Data is not end-to-end encrypted. The policy should say so plainly.

## 3. What goes to Anthropic

Sent by the `generate_wrap_up` server function, never by the phone. Model `claude-sonnet-5`.

**When:** a film is built and the AI is due to look (`film-refresh-rules.md`: at most 3 counted runs a memory and 12 a person a day). A locked preview gets one run. Memories with no film built send nothing.

| Call | Sent |
|---|---|
| Photo description | The photos themselves, as signed links valid for 5 minutes that Anthropic opens. At most 120 a memory, only those set to show in the film, and only new or changed ones |
| Word picking | Memory name, destination, dates, vibes; **the full text of every note** with its time; captions, typed places, times and AI descriptions of photos in the film; and the candidate lines made from them |

Neither request includes the email, username, GPS coordinates, plans, checklists or expenses. The signed photo link does contain the user id in its path, and notes contain whatever the user wrote. Photos can show other people.

**Photo size:** about 512 px copies if the Supabase plan includes image transformations; otherwise the stored photo, up to about 2048 px. Which one applies is **Unsure**: it depends on the plan, not the code.

Anthropic's terms, read 2026-12-29 (contract terms, not code; re-check before release):

- **Training:** "Anthropic may not train models on Customer Content from Services." ([Commercial Terms](https://www.anthropic.com/legal/commercial-terms), section B, effective June 17, 2025). Feedback we choose to send Anthropic is treated separately.
- **Retention:** API inputs and outputs are deleted "within 30 days of receipt or generation" ([Privacy Center](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data)). Exceptions include the law and usage-policy enforcement: flagged content is kept up to 2 years, and its safety scores up to 7. The page also mentions separate retention for some "Covered Models"; whether ours is one is **Unsure**.

## 4. What stays on the phone

| Data | Notes | Removed by |
|---|---|---|
| Sign-in session | Kept by `supabase_flutter` | Log out, Delete account |
| Settings: language, dictation language, reduce flashing, reminders, last expense category | Phone-wide, not per account | Uninstall (kept on purpose after Delete account, #658) |
| Per-account flags (`*_<user id>`) | e.g. "second memory note seen" | Delete account, uninstall |
| Cached photos | Shared image cache | Delete account; **not** by Log out |
| Reminders | Scheduled locally; some include the memory's name. No push service | See §10 |
| Exported video | A temporary file, deleted when the save sheet closes or at next launch. The saved copy is in the user's Photos | The user |

**Permissions:** camera, photo library (add and pick), location, microphone, speech recognition, notifications.

- **Location** is asked for so we may keep the GPS already inside a photo. The app never reads the phone's live position.
- **Dictation** uses Apple's speech recogniser. The app doesn't force on-device recognition, so Apple may process the audio on its servers. We never receive or store audio, only the text.

## 5. Logs and error reports

- **`client_events`**: written when a film crashes and another takes over. Holds user id, memory id, both film names, error text (1,000 characters at most), stack trace, app version, phone model. The app can only insert. A nightly job (03:17 UTC) deletes rows older than 90 days, and rows go with the account.
- **Server function logs** (Supabase): user and memory ids, error text, AI token counts. On a failed AI call they can hold up to 4,000 characters of Anthropic's reply, which may quote the user's words. `delete_account` logs the user id after a deletion. Kept for **Unsure** (set by the Supabase plan).
- **Supabase's own request and sign-in logs** probably include IP addresses. **Unsure**: platform behaviour, not in our code.
- **Phone logs**: some errors are written to the device's own log. They aren't sent to us.

## 6. PostHog (not live yet, #670)

**Nothing is sent today: the SDK isn't in the app.** This is the plan from #670; rewrite it as fact when each PR lands.

- **What:** product events (e.g. `memory_created`, `purchase_completed`) and crash reports, with app language, app version, phone model and plan type.
- **Never:** email, name, note text, captions, photos or places. Session replay off.
- **When:** only after the user opts in; changeable in Profile.
- **Where:** PostHog Cloud EU, `https://eu.i.posthog.com`, project 423842.
- **Kept:** PostHog's pricing page says 1 year for events on the free plan (read 2026-12-29). Error-tracking retention isn't stated: **Unsure**.
- **IP address:** PostHog receives it with every request, like any server. The SDK can turn off location lookup from it; discarding it is a project setting to check.
- **Deletion:** PostHog's API deletes a person and queues deletion of their events. It isn't instant.

## 7. Deletion

| Action | What goes |
|---|---|
| Delete a note, plan, expense or checklist item | The row, at once. Its text may remain in a film built earlier (§10) |
| Delete a photo | The row and its AI description; then the file |
| Delete a memory | Everything under it, including the film; then its files. Purchase history stays, and an error report loses its memory id |
| **Delete account** (Profile, #656) | See below |
| 90-day purge | `client_events` only |

Files are removed after the row, best effort: if that step fails, the file stays, unreachable in the app, until Delete account.

**Delete account**, in this order; if a step fails, it stops and can be retried:

1. Sign in with Apple users: the Apple token is revoked. If that fails, nothing is deleted.
2. All files under the user's folder in both buckets.
3. The RevenueCat customer record.
4. The user id in `revenuecat_events` is blanked; event id, type and time stay.
5. The sign-in user. Every table above goes with it (a CI test checks this).
6. On the phone: session, per-account flags and photo cache.

**Not removed by us:** Apple's purchase records (and an active Pro subscription, which the user must cancel with Apple), videos saved to Photos, anything Anthropic still holds, server logs until they expire, and Supabase backups if the plan has them (**Unsure**). PostHog data is added in #670.

## 8. To confirm before the policy is published

1. Supabase: project region, log retention, backups and how long they're kept, and that IP addresses are logged.
2. Anthropic: processing location, the data processing terms, whether our model is a "Covered Model" (§3), and that the account has no setting that allows training.
3. RevenueCat: storage location, what the SDK sends by default, retention.
4. PostHog: error-tracking retention, and "discard client IP data" switched on.
5. Data processing agreements in place with all four, and the transfer basis for any US processing.
6. Which company or person is the data controller, and a contact email.
7. Legal basis per purpose. Likely contract for the app itself, consent for analytics, legitimate interest for `client_events`.
8. Minimum age. The app doesn't ask for age.
9. Who sends the sign-in emails (#612), as another processor.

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
| Diagnostics: Crash Data | Yes (`client_events`) | **Yes** | App Functionality |
| Usage Data: Product Interaction | Only once #670 ships | Depends on the id chosen in #670 | Analytics |
| Audio Data | Probably no: we never receive it | – | **Unsure**: check Apple's rule for its own speech service |
| Financial Info | Probably no: trip expenses fit Other User Content | – | **Unsure** |
| Identifiers: Device ID | **Unsure**: check RevenueCat's and PostHog's own label guidance | – | – |

Two points about #670's "not linked to identity":

- **Crash Data must be declared as linked anyway**, because `client_events` stores the user id. The label has one answer per type.
- A **hashed user id is still linkable**, since we can compute the hash from the account. A random id not stored with the account supports "not linked" better.

No `PrivacyInfo.xcprivacy` for the app itself was found in `ios/`. Check in Xcode whether one is needed before submission.

## 10. Gaps found while writing this

Not fixed here; each needs a decision or its own issue.

1. **The app never says photos and notes go to an AI company.** The English strings contain no user-facing mention of AI or Anthropic, and there's no permission step. App Store Guideline 5.1.2(i) asks for clear disclosure and explicit permission before sharing personal data with third-party AI (as reported by [TechCrunch](https://techcrunch.com/2025/11/13/apples-new-app-review-guidelines-clamp-down-on-apps-sharing-personal-data-with-third-party-ai); Apple's exact wording still needs a check on its page). A **release blocker**, being fixed as the Storyni Director permission (#672).
2. **A deleted account's id can come back.** If Apple renews Pro after Delete account, RevenueCat's webhook stores the user id in `revenuecat_events` again: `apply_pro_event` finds no row but doesn't fail, and the event is then recorded with the id.
3. **Deleted notes can survive in films.** `wrap_ups` keeps copies of note text. A draft is rebuilt on its next open; a kept film is frozen.
4. **Reminders may outlive the account.** No code was found that cancels scheduled reminders on Log out or Delete account, and some show the memory's name.
5. **Log out leaves cached photos on the phone.** Only Delete account clears them.
6. **Fonts come from Google at runtime**, which sends Google the user's IP address before any consent. Bundling Roboto and Fraunces, as the film fonts are, ends that.
