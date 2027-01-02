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

### Reset password: `https://storyni.app/reset`

The email links to `/reset#link=<Supabase's link>`. Opening Supabase's link uses it up, on any device, so the page doesn't open it on a computer:

| | On a phone | On a computer |
|---|---|---|
| From the email | Goes on to Supabase, back to `/reset` with a code, then the app's Set new password | "Open this link on your phone to set a new password." The link still works there |
| Expired, used or failed | Says so and opens the app, which offers a new link | Says so. An expired link from the email shows only once a phone has tried it |

There is no password form on the website. The link's secret stays in the fragment, so it's never in Cloudflare's logs, and the page goes on only to our own Supabase project (`website/public/reset/reset.js`).

## Changing an email

1. Edit the file in `supabase/templates/`. For a subject, edit both `supabase/config.toml` and `supabase/hosted/config.toml` (a test compares them).
2. See what would change on the live project. This sends nothing:

   ```bash
   tool/push_auth_emails.sh <project-ref>
   ```

   It asks for a Supabase access token without showing it (or reads `SUPABASE_ACCESS_TOKEN`). The token needs **Auth config** and **Project settings**, both Read and write, on this project.
3. Send it with `tool/push_auth_emails.sh <project-ref> --apply`, then `y`. The answer has to be typed in a terminal; piped input is refused.

It sends only what differs among the settings `supabase/hosted/config.toml` declares: the emails, the Site URL and the redirect URLs. Then it reads the settings back and names any other auth setting that changed. Redirect URLs added only in the dashboard are removed, and shown first.

**Never run `supabase config push`**, with either config file: it also writes the CLI's local default for every auth and storage setting the file leaves out (#691).

## The website

`website/public/` is storyni.app, plain files with no build step. Test the page's logic with `deno test website/`; look at it with `cd website/public && python3 -m http.server`, then `/confirmed/?code=x` or `/reset/`.

**One-time setup on Cloudflare (Leo):**

1. **Workers & Pages → Create → Pages → Connect to Git:** the `storyni` repo, for that repo only.
2. Production branch `main`, no framework, no build command, root directory `website`, output directory `public`.
3. After the first deploy: the project → **Custom domains** → add `storyni.app`. The email records (MX, SPF, DKIM) stay as they are.
4. Open `https://storyni.app/confirmed` ("Nothing to confirm here") and `https://storyni.app/reset` ("Nothing to reset here").
5. **Only then** run `tool/push_auth_emails.sh <project-ref> --apply`: it sends the Site URL, the `/reset` address and the reset email that links to it. Before the page is live, that email would lead nowhere.

From then on every merge to `main` updates the site. The share pages (#310, PR #326) must go into this folder too: one domain, one Pages project.
