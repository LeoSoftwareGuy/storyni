# Sign-in emails and the confirmation page (#612)

The emails Supabase sends for accounts, and the page their links open.

## How it works

- **Sending:** Supabase Auth → custom SMTP → Resend, as **Storyni <hello@storyni.app>**. Limits: 30 emails an hour (Supabase), 100 a day and 3,000 a month (Resend's free plan). The SMTP settings are in the Supabase dashboard and nowhere in this repo.
- **Emails:** `supabase/templates/*.html`. Confirm sign-up and reset password are the two the app sends today; change email, magic link and reauthentication are ready for when it does.
- **Language:** Russian when the auth user's metadata says `language: ru`, else English. Sign-up sets it to the app's language. Picking a language in Profile updates it (a trigger on `profiles.language`); "System default" keeps the last one. An account made before this, or with Google or Apple, that never picked a language gets English.
- **Page:** `https://storyni.app/confirmed` (`website/public/confirmed/`), English or Russian by the browser, with a switch.

| The link | On a phone | On a computer |
|---|---|---|
| Worked | Opens the app, which signs in | "Your email is confirmed. Open Storyni on your phone and sign in." |
| Expired, used or failed | Opens the app, which explains; the page does too | Says so, and what to do |
| First of an email change's two | "One more to go" | The same |

**Another device than the one that signed up:** the email is confirmed, but only the phone that signed up holds the key (PKCE) that turns the link into a session. On any other phone the app says the link didn't work and to log in; logging in works.

**Reset password doesn't use the page:** its link opens the app directly (`com.leo.storyni://reset-callback`), and the email says to open it on the phone. On a computer it still shows a blank page.

## Changing an email

1. Edit the file in `supabase/templates/`. For a subject, edit both `supabase/config.toml` and `supabase/hosted/config.toml` (a test compares them).
2. See and send the change (it shows exactly what changes, and asks):

   ```bash
   tool/push_auth_emails.sh <project-ref>
   ```

It writes only what `supabase/hosted/config.toml` declares: the emails, the Site URL and the redirect URLs. **Never push `supabase/config.toml`**: it would set local values on the live project.

## The website

`website/public/` is storyni.app, plain files with no build step. Test the page's logic with `deno test website/`; look at it with `cd website/public && python3 -m http.server`, then `/confirmed/?code=x`.

**One-time setup on Cloudflare (Leo):**

1. **Workers & Pages → Create → Pages → Connect to Git:** the `storyni` repo, for that repo only.
2. Production branch `main`, no framework, no build command, root directory `website`, output directory `public`.
3. After the first deploy: the project → **Custom domains** → add `storyni.app`. The email records (MX, SPF, DKIM) stay as they are.
4. Open `https://storyni.app/confirmed`: "Nothing to confirm here".
5. Run `tool/push_auth_emails.sh <project-ref>`: the Site URL is the one change left.

From then on every merge to `main` updates the site. The share pages (#310, PR #326) must go into this folder too: one domain, one Pages project.
