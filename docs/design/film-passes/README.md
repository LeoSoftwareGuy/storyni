# Film passes: handoff

Storyni's new pricing model. The journal is free and unlimited for everyone. What users unlock is the film: the first memory's film is free, and every later film plays its first chapter, then asks to be unlocked.

## What's here

| Path | What it is |
|---|---|
| `FILM_PASSES.md` | The implementation spec. Start here. |
| `prototype/Pricing Paywall.dc.html` | The design prototype: one clickable phone, then every state as a static frame (EN, RU, iPhone SE). |
| `prototype/support.js` | Runtime the prototype needs to render. |
| `prototype/guest/`, `prototype/journal/`, `prototype/journal-photo-art/` | Sample images used by the prototype. |

## How to use it

1. Read `FILM_PASSES.md` first: products, state model, every screen, the copy in EN and RU, the components and a test matrix.
2. Use the prototype as the visual reference for layout, spacing, colours and motion. The spec says it outright: **where the spec and the prototype disagree, the prototype is correct.**
3. To view the prototype, serve the `prototype/` folder over HTTP, for example `cd prototype && python3 -m http.server 8000`, then open `http://localhost:8000/Pricing%20Paywall.dc.html`. Opening the file directly from disk may not load `support.js` or the images.

## What not to copy

The prototype is written in a design-tool format (`<x-dc>`, `<sc-if>`, `<sc-for>`, `{{ holes }}`, a `DCLogic` class). It is a reference, not app code. Build the screens with the app's own components and tokens, and wire real StoreKit products instead of the prototype's fake purchase timers. The sample images, the "Lapland Trip" memory and "Leonid" are placeholder content.

## Scope at a glance

- Preview ending in the film player: freeze, blur, music fade, end card ("Watch the whole film" · "Days 2–6 · 52 more seconds" · "Use 1 Film pass" or "Unlock your full film" · "Not now").
- Options sheet: Film pass, 3 Film passes ("Save 20%"), Pro yearly ("Best value"), with the purchase states (loading, success, cancelled, failed, pending, restore).
- Profile "Your plan" card in five states.
- Journal: the Film button reads "Preview" on a preview memory; a one-time note on the second memory; all photo limits removed.
- Removes the old Pro subscription card and the photo-limit paywall (see the spec's intro for which older specs it replaces).
