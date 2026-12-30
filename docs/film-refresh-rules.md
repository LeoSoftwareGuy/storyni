# Film refresh rules (AI budget)

Decided by Leo on 2026-12-19, from issue #596. If code or another doc disagrees, this file and `docs/decisions.md` win.

## In one paragraph

A **draft** film is rebuilt **by code on every open**. That's free, and new photos, deletions, time changes and "Don't show" appear straight away. The **AI (the director)** looks again only when the words it can choose from, or the days, have changed, and at most **3 times per memory** and **12 times per person** per day. Past that, the film still updates by code, and the AI catches up the next day. **Kept films are frozen** and never use the AI; deleting a note or photo rebuilds one by code (#684).

## Daily limits

| Limit | Value | Same for free and paid? |
|---|---|---|
| AI refreshes per memory per day | **3** | Yes |
| AI refreshes per person per day (all memories together) | **12** | Yes |
| Photo analysis | Once per photo, ever (max 120 per memory) | Yes |

- An AI refresh happens **only when the film is opened**, never on each edit. Ten edits followed by one open use **one** refresh.
- The values live in one shared config file (like `wrap_up_limits.json`), so they can change without a code change.
- Developer Plan inspector re-runs **don't** count against the limits.
- A **lock** stops two opens at the same moment from both calling the AI.
- The first AI run of a film counts as one of the day's 3 (Leo, #597).
- A **failed** AI run doesn't count (Leo, #622, #623): its refresh is given back when the run crashes, when no AI call gives the film any word picks, or when too few photos were analysed to plan (the film plays code's words). **At most 3 failed runs a memory a day** are given back (`failedRunRefundsPerMemoryPerDay` in `film_refresh_limits.json`); after that a failed run counts like any other, so a memory stuck failing can't spend AI on every edit.
- Every failed run is logged as `director_run_failed` with its reason (`crash`, `no_word_picks` or `too_few_photos`), whether it was counted, and whether its refresh was given back, so analysis problems show in the logs. The lock and fail-closed behaviour are unchanged; if the refund itself fails it's logged (`director_refund_failed`) and the run stays counted. A failed run still stores what it looked at, so it isn't retried on every open, only on the next change.
- If the limits check itself fails, the AI **doesn't** run (fail closed): the film plays by code, and the failure is logged (Leo, #597).

## What makes the AI look again (on the next open)

| Change | AI again? | Why |
|---|---|---|
| New note, or note text edited | Yes | New words to pick from |
| New or edited photo caption | Yes | New words to pick from (Leo, #597) |
| Note deleted | Yes | If its line was in the film, a new one is needed |
| Note or photo time changed, same day | **No** | Code re-sorts it for free |
| Note or photo time changed so it moves to another day | Yes | The chapters can change |
| New photo | Yes | The AI analyses it once |
| "Don't show" toggled | **No** | Code rebuilds the film for free |
| Film template changed (re-routing after a vibe change) | Yes | Different film, different slots |
| `DIRECTOR_VERSION` bump | Yes | New picking rules |

## After today's limit is used

| Change after the cap | Shows in the film today? | What waits until tomorrow |
|---|---|---|
| New photo | **Yes.** Plain code places it in the film. | The AI's look at it (what's in it, how good it is), which helps choose main photos and match lines |
| New or edited note or photo caption | **Mostly not.** Code only uses it where a picked line disappeared. | The AI choosing it as a title or line |
| Photo or note moved to another day | **Yes.** Code rebuilds the chapters. | The AI re-picking the best words for the new chapters |
| Deleted photo or note | **Yes.** It disappears from the film. | — |
| "Don't show", time changes on the same day | **Yes.** These never needed the AI anyway. | — |

## Storyni Director off (#672)

The AI runs only for an account that turned the Storyni Director on (`docs/storyni-director.md`). While it's off, a film already made is rebuilt by code with the stored picks, as below the limits, and nothing is counted. A memory's first film isn't made at all. The changes wait: the next open after turning it on looks again as usual.

## Previews (Film passes, #600)

A locked memory's film is a preview (`docs/pricing-model.md`). It gets **one** AI run, the first, so the preview is the real film the user unlocks; after that it rebuilds by code on every open with the stored picks, and the AI waits until the film is unlocked (then these rules apply as usual). The access check runs before any claim; if it fails, the open is code only (logged `film_access_unavailable`). Dev reruns are never gated.

## What the user sees

The rules are designed to be **unnecessary to know**: there are no counters and no warnings beforehand. Only two messages:

1. **Below the film minimum** (shown on the dimmed Film button and its ask line). The minimum is **15 photos in the film**: photos set to "Don't show" don't count. Example: *"Add 3 more photos for the film (5 are set to Don't show)."* Plus one note, as before.
2. **Only when a memory has used today's 3 refreshes and changes are waiting** (Leo, #597), in the draft player's hint area:
   - EN: *"Your newest photos and notes will be fully worked into your film tomorrow."*
   - RU: *"Новые фото и заметки полностью появятся в фильме завтра."*

Neither needs a design pass: both are text in existing components.

## Why these numbers

- A normal session (add things, open the film, adjust once or twice) fits in 3.
- They cap abuse: worst case about 12 AI pick calls per person per day, a few cents each.
- Safety net outside the app: a **monthly spending limit** on the Anthropic API account, plus a log entry when someone hits a daily cap, so abuse can be spotted.

## Decided against

- **The old lifetime cap of 4 AI runs per memory** (`MAX_DIRECTOR_RUNS = 4`). After it ran out, the film silently stopped picking up new photos and notes.
- **Shuffle.** It promises a new film but only swaps lines and main photos. Revisit aimed fixes ("Use another line", "Not in the film" from the player) after TestFlight feedback.
- **Warning users to "finish everything before opening the film".** The cap doesn't stop changes; only the AI's word-picking waits until tomorrow.
