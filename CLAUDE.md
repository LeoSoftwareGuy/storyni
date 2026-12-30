# CLAUDE.md
 
## Project
 
Storyni — a mobile app built with Flutter (Dart) and Supabase.
Product name: **Storyni** (one word, capital S only). `traviato` is the codename — it stays in the repo, Dart package, DB and code identifiers. The iOS bundle id and Android application id are `com.leo.storyni` (#200, #210).
One-line description: the place where your travel life lives — plan your trip, log it as you go, and it becomes a beautiful journal you keep forever.
 
## Golden rules (non-negotiable)
 
1. **Never commit or push to `main`.** All work happens on feature branches.
2. **Every task starts from a GitHub Issue.** Branch name: `feat/<issue-number>-<short-slug>` (e.g. `feat/12-authentication`). Fixes: `fix/<issue-number>-<slug>`.
3. **Every change ends in a Pull Request** targeting `main`, linked to its issue (`Closes #12` in the description). Fill in the PR template completely. Do not merge PRs — the human reviews and merges.
4. **Commits are small and descriptive.** Conventional Commits format: `feat(auth): add login screen`, `fix(profile): handle null avatar`.
5. **Database changes only via migration files** in `supabase/migrations/`. Never mutate the remote database schema directly through the Supabase MCP. MCP is for inspecting schema, reading logs, and querying the dev branch only.
6. **Ask before destructive actions** (deleting files, dropping tables, force-pushing, changing CI config).
7. **If a design (in `docs/design/` or Figma) conflicts with this doc or `docs/decisions.md`, ask** rather than guessing.

## Shared context (the repo is the single source of truth)

Leo works with three Claude tools: **Claude (chat)** for product decisions, issues and reviews; **Claude Design** for designs; and **Claude Code** (you) for the code. None of them shares memory with the others. **This repo is the only place they share**, so keep it current.

### Where things live
| What | Where |
|---|---|
| What the app does | the code, plus `docs/functionality.md` |
| Database shape | `supabase/migrations/` (truth), plus `docs/data-model.md` |
| **Every product decision** | `docs/decisions.md`: one dated line per decision, newest first, with the issue/PR number |
| Designs | `docs/design/<feature>/`: the Claude Design export (spec, prototype, artwork, issue text) |
| Plans, questions, progress | GitHub issues and PRs (comments) |

### Rules
1. **Read `docs/decisions.md` before planning.** If an issue, spec or design conflicts with it, the decision wins. Say so in the plan; don't guess.
2. **Data model wins over designs.** Claude Design guesses table names, categories and columns. Always check `supabase/migrations/` before following a spec's data assumptions.
3. **Every PR that changes behaviour updates the docs in the same PR:** `functionality.md` / `data-model.md`, and a new line in `decisions.md` for any decision made during the work (including answers Leo gave in chat).
4. **Superseded designs:** when a design is replaced (v1 → v2), keep the old folder but add `SUPERSEDED.md` pointing to the new one.
5. **Post on GitHub yourself.** With `gh` available, post the plan as an issue comment, open the PR, and reply to review comments there. Don't hand text back to Leo to paste.
6. **End every task with a short report on the PR:**
   - what changed;
   - deviations from the spec, and why;
   - what wasn't tested;
   - decisions you need from Leo, as numbered questions;
   - the phone test steps.
7. **Line endings:** this repo is edited on both Windows and macOS. Commit LF (see `.gitattributes`); never commit CRLF-only changes.

## Before opening a PR, run locally:

```bash
dart format --set-exit-if-changed .
flutter analyze
```

**Never run the full test suite locally, and never golden tests.** While iterating you may run the specific test file(s) for the code you changed. CI (`ci.yml`) runs the full `flutter test` and the Deno tests on every PR: after pushing, check the PR's CI and fix anything red before reporting done.

## Detailed guides
Auto-loaded (always in context):
- Product decisions (read before planning; wins over issues, specs and designs): @docs/decisions.md
- Dart/Flutter coding standards: @docs/coding-standards.md
- Supabase rules (migrations, RLS, edge functions): @docs/supabase.md
- Task workflow, branches and PRs: @docs/workflow.md

Read on demand (not auto-loaded, to keep startup context small; each has a table of contents at the top):
- `docs/functionality.md`: what the app does, screen by screen (§15 is the films). Read the section for the feature you're changing before you start.
- `docs/data-model.md`: tables, RPCs and `wrap_ups.content`. Read the section for the table you're changing before you start.
- `docs/issue-backlog.md`: the old v6 backlog, history only (`decisions.md` and GitHub win). Read only for background on a milestone.
- `docs/release-checklist.md`: what must be done before the App Store submission (#630, #656, #670, the privacy policy). Add a blocker there as soon as one is known.
- `docs/data-inventory.md`: every piece of personal data, where it goes, how long it's kept and how it's deleted (#670). Read and update for any new table with user data, SDK or outside service.
- `docs/pricing-model.md`: the pricing model (Film passes, the chapter-1 preview, Pro; Leo, 2026-12-19). Read for any paywall, limits or pricing work.
- `docs/film-passes-setup.md` and `docs/film-passes-sandbox-testing.md`: the store setup (App Store Connect, RevenueCat, the webhook secret) and how to test Film passes on a phone (#600).
- `docs/monetization-plan.md`: the old subscription plan, superseded by `docs/pricing-model.md`. History only.
- `docs/film-refresh-rules.md`: when the AI (director) refreshes a draft film, its daily limits and lock, and the film minimum (#596). Read before touching `generate_wrap_up`'s director runs.
- `docs/storyni-director.md`: the Storyni Director (the AI that makes films) and the user's permission for it (#672). Read before touching anything that calls Anthropic, or the screens that ask.
- `docs/analytics.md`: PostHog (#670): the privacy rules, every event and property, which builds send, the setup. Read before adding an event or touching consent.
- `docs/auth-emails.md`: the sign-in emails, their language, and the storyni.app website (#612). Read before touching `supabase/templates/`, `supabase/hosted/` or `website/`.
- `docs/guidelines.md`: architecture and folder structure; its table links `docs/00-…` to `docs/10-…` (Riverpod, errors, data layer, routing, naming). Read the relevant one before adding a layer, provider or route.

## Designs (and the legacy Figma file)
 
Current designs live in `docs/design/<feature>/` (Claude Design exports — see Shared context above). The older Figma file is legacy reference only, for screens that have no `docs/design/` folder:
https://www.figma.com/design/5Z1A1H6eNNsaJN3sbEsNIh/Leo-s-team-library?node-id=449-2&t=QPDHq0Yeo6yxU08J-0
open journey page for the design.

When implementing UI, take the exact values (spacing, colors, typography) from the feature's `docs/design/` spec, or from the Figma MCP for the frame named in the issue when there is no spec. Map design tokens to the theme in `lib/core/theme/` — never hardcode colors or text styles in widgets.