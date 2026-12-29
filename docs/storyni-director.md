# Storyni Director (AI for films): rules and flow

Decided by Leo on 2026-12-29 (issue #672). Name changed from "Storyni Magic" to **Storyni Director** the same day. This replaces every earlier plan for the "AI director" permission (asking on the first Film tap, asking on every new memory, code-only films as a user choice). If code or another doc disagrees, this file and `docs/decisions.md` win.

## In one paragraph

**Storyni Director** is the name users see for the AI that makes their films ("your AI film director"): it reads their notes and captions and looks at small copies of their photos to choose the best photos, the user's own words for titles and lines, and the film style. It runs on **Claude, an AI by Anthropic**. The Director is **required for films**: there are no films without AI. The user is asked **once, right after sign-up**. If they say "Not now", the whole journal still works, but tapping **Film** opens a short sheet, *"Your film needs the Storyni Director"*, with **Turn on** / **Cancel**, until they turn it on. The Film button itself always reads **Film** (or Preview / Watch again).

## Why it's required

1. **The film is the product, and the AI makes it.** Without the AI, a film would only show photos in time order, with no hero photos, none of the user's words and no fitting style. That isn't the film we sell, and we don't want users to judge Storyni by it.
2. **Apple's App Review Guideline 5.1.2(i)** (updated November 2025): an app must **clearly disclose** when personal data goes to a **third-party AI**, **say who** receives it, and get **explicit permission before** sending anything. Apps are rejected for missing this. So we must ask; we can't send silently.
3. **EU privacy law (GDPR):** the AI processing is **necessary to provide the film the user asks for**, so films can depend on it, the same way a photo-printing service needs your photos. The free journal must not depend on it.
4. **Switching off must be as easy as switching on**, so the Profile switch exists.

## What users are told (must stay true)

- Headline: **Meet the Storyni Director** / «Знакомьтесь: режиссёр Storyni»
- *"It reads your notes and picks your best photos, so your film tells your story."*
- Subtitle wherever the name appears alone: *"Your AI film director, powered by Claude by Anthropic."*
- *"Powered by Claude, an AI by Anthropic."* **Anthropic must be named** (Apple requires saying who receives the data).
- *"Only small copies of a memory's photos and its notes are sent, and only to make your film."*
- *"Never used to train AI."* (Anthropic's Commercial Terms: Anthropic may not train models on customer content from paid API use. Re-check the wording before release and quote it in `docs/data-inventory.md`.)
- *"You can turn it off anytime in Profile."*
- **What's sent** (in a "What exactly is sent" sheet): small copies of the memory's photos, its notes and captions, its name, places, dates and times, its vibes and day titles. **Not sent:** name, email, contacts, other memories.

## The flow

### 1. After sign-up (onboarding)

1. **Storyni Director screen:** the text above, a visual that shows the Director at work on a sample memory, and two buttons: **Turn on** (solid amber, main) and **Not now** (clear, readable, never hidden).
2. Then the separate **usage & crash reports** screen (PostHog, #670). Its own question, its own answer.

Nothing goes to Anthropic before **Turn on**.

### 2. The Film button

| Situation | Film button | What happens on tap |
|---|---|---|
| Director **on**, first memory | **Film** | Full film, free (first film is on us) |
| Director **on**, later memory | **Preview** | Real AI film, preview to the end of chapter 1, then the unlock sheet (Film pass / 3 passes / Pro), then the full film |
| Director **off**, first memory | **Film** | Sheet *"Your film needs the Storyni Director"* → **Turn on** → the full free film. The free film waits for them; saying "Not now" never loses it. |
| Director **off**, later memory | **Preview** | Sheet → **Turn on** → Preview → pass → full film |
| Film already made, Director later turned **off** | **Film** / **Watch again** as before | The film keeps playing. New photos still appear by code; the AI doesn't look at them until the Director is on again. |

- **The Film button never changes its label because of the Director.** It stays short and consistent (fits iPhone SE in Russian); the sheet explains on tap.
- The **sheet** (*"Your film needs the Storyni Director"* / «Для фильма нужен режиссёр Storyni») is short: the main sentence, the Claude/Anthropic line, a "What exactly is sent" link, **Turn on** and **Cancel**. Not the full onboarding screen.
- The **unlock sheet only appears when the Director is on**, so nobody can pay for a film that can't be made. On a preview made earlier, with the Director now off, the unlock button (and "Use 1 Film pass") opens the Turn on sheet first.

### 3. Profile

- A **Storyni Director** switch with one line: *"Your AI film director: makes your films from your notes and best photos. Powered by Claude by Anthropic."*
- Turning it **off** confirms: *"New films need the Storyni Director. Films you already have keep playing."* with **Turn off** / **Keep it on**.
- Turning it **on** shows the short sheet.

### 4. Never

- No full-screen asking again after onboarding. The Film-tap sheet and Profile are the only places.
- No code-only films offered to users. The code-only path stays **only as an internal safety net** (e.g. Anthropic down or a failed run), never as a choice.
- No blocking the app or the journal until the user agrees.
- No guilt wording ("your film will be bad").

## Server rules

- The answer is stored **per account** on the server (`storyni_director` on/off, the time, and the version of the wording shown). A user who turned it on is never asked again on any device.
- `generate_wrap_up` and photo analysis **refuse to call Anthropic** for an account with the Director off, and the app shows the Turn on sheet instead of building.
- Purchases and the free first film are unaffected by the switch.

## Analytics (PostHog, #670)

`director_onboarding_shown`, `director_turned_on` (source: onboarding / film_sheet / profile), `director_not_now`, `director_turned_off`. They show how many people turn it on at sign-up and how many later from the Film button.

## App Review

- Add an **App Review note** in App Store Connect: what the Storyni Director is, that it uses Claude by Anthropic, that it's the film engine (films can't exist without it), where the permission screen is (right after sign-up, and when tapping Film while it's off), and that the free journal works without it. Attach a screenshot of the screen.
- **Known risk:** Guideline 5.1.1(ii) says paid features must not depend on granting access to data. Our answer: the AI is the film itself, not an extra data grab, and everything that isn't a film works without it. If Apple disagrees, the internal code-only path can be offered as a user option quickly.

## Open

- Wording reviewed in Russian.
- Privacy policy names Anthropic as a processor (what, why, retention per Anthropic's terms).
