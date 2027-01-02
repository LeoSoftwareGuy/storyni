# Film passes: Leo's setup checklist

Issue #600. These are the store and dashboard tasks the code can't do. They can be done while the PRs are built; nothing here blocks the server PR, but a sandbox purchase on a phone needs all of it.

Rules for keys and secrets:
- **Only RevenueCat's public SDK key** (`appl_…`) goes into the app's `.env`.
- **Secrets** (the webhook header, RevenueCat's secret API key) go into Supabase with the CLI, typed with `read -s` so they never appear on screen, in shell history, in chat, in an issue or in a commit.

## Exact identifiers

Use these strings exactly: the app and the server match on them.

| What | Identifier |
|---|---|
| Film pass (consumable, €4.99) | `storyni_film_pass_1` |
| 3 Film passes (consumable, €11.99) | `storyni_film_pass_3` |
| Pro (auto-renewing, 1 year, €29.99) | `storyni_pro_yearly` |
| Subscription group (App Store Connect) | `Storyni Pro` |
| RevenueCat entitlement | `pro` (already used by the app since #138; keep it) |
| RevenueCat offering | `film_passes`, set as **Current** |
| Packages in that offering | `film_pass_1` → `storyni_film_pass_1`; `film_pass_3` → `storyni_film_pass_3`; `$rc_annual` → `storyni_pro_yearly` |
| RevenueCat app user id | the Supabase user id (the app already calls `Purchases.logIn` with it) |

Only `storyni_pro_yearly` is attached to the `pro` entitlement. The two pass products are attached to **no** entitlement: their balance lives on our server.

## 1. App Store Connect

1. **Agreements, Tax and Banking:** the Paid Apps agreement is active, with bank and tax forms done (in-app purchases don't work in sandbox until it is).
2. **App Store Small Business Program:** enrol (15 % commission). Business → Small Business Program.
3. **Consumables** (Monetization → In-App Purchases → +, type *Consumable*), for each pass product:
   - Reference name: "Film pass" / "3 Film passes"; Product ID from the table.
   - Price: €4.99 / €11.99 (pick the base country, let Apple fill the rest).
   - Localizations, EN: "Film pass" · "Unlocks one film, forever." / "3 Film passes" · "Three films, whenever you like." RU: «Пропуск на фильм» · «Открывает один фильм навсегда.» / «3 пропуска» · «Три фильма, когда захотите.»
   - A review screenshot (the options sheet, once PR 3 builds it; a placeholder is fine for sandbox).
4. **Subscription** (Monetization → Subscriptions): create the group `Storyni Pro`, then the subscription `storyni_pro_yearly`, duration **1 year**, €29.99, **no free trial or introductory offer** (the first free film is the trial). Localizations: "Pro" · "Every film, unlocked." / «Pro» · «Все фильмы открыты.» Group display name: "Storyni Pro".
5. **Old products:** if `traviato_pro_monthly` / `traviato_pro_annual` (#138) exist, remove them from sale (don't delete: product ids can never be reused).
6. **In-App Purchase key** (Users and Access → Integrations → In-App Purchase → generate). Download the `.p8` once; it's for RevenueCat (step 2.2). Note the Key ID and Issuer ID.
7. **App Store Server Notifications:** set the Production and Sandbox URLs to the one RevenueCat shows under the app's settings (Apple Server-to-Server notification URL), version 2.
8. **Sandbox tester:** Users and Access → Sandbox → add a tester with a new email. On the iPhone: Settings → App Store → Sandbox Account.

## 2. RevenueCat

1. Use the existing project (from #138) or create one; app: iOS, bundle id `com.leo.storyni`.
2. Upload the In-App Purchase key (`.p8`, Key ID, Issuer ID) under the app's settings.
3. **Products:** import or add the three product ids.
4. **Entitlement** `pro`: attach `storyni_pro_yearly` only (detach any old `traviato_pro_*`).
5. **Offering** `film_passes` with the three packages from the table; make it **Current**.
6. **Webhook** (Integrations → Webhooks → Add):
   - URL: `https://<project-ref>.supabase.co/functions/v1/revenuecat_webhook`
   - Authorization header value: a new random string (for example `openssl rand -hex 32`, copied straight into the field and into step 3, never saved in a file).
   - Environment: both (sandbox and production); events: all.
7. **API keys:** copy the **public** Apple key (`appl_…`) for step 4, and a **secret** key (v1, `sk_…`) for step 3.

## 3. Supabase secrets (CLI, never pasted anywhere)

The names are the ones the functions already read. Run from the repo root, logged in with `supabase login`:

```bash
read -s RC_WEBHOOK && supabase secrets set REVENUECAT_WEBHOOK_AUTH_HEADER="$RC_WEBHOOK" --project-ref <project-ref>; unset RC_WEBHOOK
read -s RC_SECRET && supabase secrets set REVENUECAT_SECRET_API_KEY="$RC_SECRET" --project-ref <project-ref>; unset RC_SECRET
```

`read -s` waits silently: paste the value and press Enter. If both were set for #138, set them again only if the values changed (the webhook header must match RevenueCat's exactly, including any `Bearer ` prefix you typed there).

For local testing, the same two names go into `supabase/functions/.env` (gitignored), not the root `.env`.

## 4. The app's `.env`

```
REVENUECAT_IOS_API_KEY=appl_…
```

The public App Store key only. RevenueCat's Test Store key (`test_…`) works in phone test builds, but App Review rejects it, so an archive with it, or with no key, fails in the `Check Release Flags` build phase (#695). Apple's sandbox and TestFlight work with the `appl_…` key. Android stays empty for now (the app then doesn't configure RevenueCat on Android).

```
PRIVACY_URL=https://…
TERMS_URL=https://…        # optional: Apple's standard EULA when unset
```

The options sheet's footer shows Privacy only once `PRIVACY_URL` is set; Terms falls back to Apple's standard EULA.

## 5. Terms and Privacy

The options sheet's footer and the App Store listing need a Terms of Use (EULA) and a Privacy Policy URL. Put both on the website, then send me the two URLs (they go in the app config, PR 3). Apple's standard EULA is fine for Terms: link `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/` and add it to the app description. App Store Connect → App Privacy also needs the Privacy Policy URL.

## 6. Testing on a simulator without the sandbox (optional)

`ios/Runner/Storyni.storekit` holds the three products (prices in EUR, Germany storefront) and the Storyni Pro group, for StoreKit testing in Xcode with no App Store Connect setup. It is **not** switched on in the shared scheme, because it would stand in for the sandbox on every Xcode run, and a local StoreKit purchase never reaches RevenueCat's servers, the webhook or `sync_entitlement`, so a pass bought that way is never credited. To use it: Xcode → Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration → `Storyni.storekit`. It shows the options sheet's prices and the store states (cancel, Ask to Buy, failures from Editor → … StoreKit errors). Switch it back to None for a real sandbox test.

## 7. When it's all done

Tell me on #600 (no keys in the comment). Then test on a phone with **`docs/film-passes-sandbox-testing.md`**: its runs A and B are the issue's acceptance (buy a pass, unlock, keep, reinstall and Restore; subscribe to Pro, unlock without passes, let it expire and check the films stay unlocked), C and D the store states, Russian and a small phone.
