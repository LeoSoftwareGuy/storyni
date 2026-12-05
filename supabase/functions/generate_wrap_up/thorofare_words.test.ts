// Thorofare's words (#505), on a made-up memory in its shape
// (fn_fixtures.ts thorofareWords — the real export stays out of git):
// lines open a sentence, day titles are never blank, and the Sky Story
// fallback follows the same clause rules and its target.
import {
  assert,
  assertEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { fieldNotesFilm } from "./fn_film.ts";
import { skyStoryFilm } from "./sky_film.ts";
import { isCleanClause, sentencesOf } from "./excerpts.ts";
import { thorofareWords } from "./fn_fixtures.ts";
import type { TripData } from "./gather.ts";

const fn = (data: TripData) => {
  const ex = thorofareWords();
  return fieldNotesFilm(data, null, {
    heroScores: ex.heroScores,
    orientations: ex.orientations,
  });
};
const sky = (data: TripData) =>
  skyStoryFilm(data, null, { heroScores: thorofareWords().heroScores });

// [text] opens one of [notes]' sentences, with a capital or its subject.
const opensWell = (text: string, data: TripData) =>
  isCleanClause(text, false) ||
  data.notes.some((n) =>
    sentencesOf(n.content).some((s) => s.startsWith(text))
  );

Deno.test("Field Notes lines open a sentence: never 'found one of the more stunning night skies…' (#505)", () => {
  const data = thorofareWords().tripData;
  const f = fn(data);
  const lines = f.content!.scenes.flatMap((s) => s.line ? [s.line.text] : []);
  assert(lines.length > 0);
  for (const t of lines) {
    assert(opensWell(t, data), t);
    assert(!/^found one of the more stunning/u.test(t), t);
  }
  // Nor is it on any slot's list.
  for (const s of f.slots) {
    for (const c of s.candidates) {
      if (s.kind !== "title") assert(opensWell(c.text, data), c.text);
    }
  }
});

Deno.test("a Field Notes day title is never blank: the place, else the memory's name (#505)", () => {
  const data = thorofareWords().tripData;
  const titles = (d: TripData) =>
    fn(d).content!.scenes.filter((s) => s.type === "daytrans").map((s) =>
      s.title
    );
  assertEquals(titles(data), ["Thorofare", "Thorofare", "Thorofare"]);
  // No place anywhere: the memory's name.
  const bare = {
    ...data,
    trip: { ...data.trip, destination: null, name: "Into the Thorofare" },
    photos: data.photos.map((p) => ({ ...p, place_text: null })),
  };
  for (const t of titles(bare)) assertEquals(t, "Into the Thorofare");
});

Deno.test("sentences split at a full stop without a space, never inside a name (#505)", () => {
  assertEquals(sentencesOf("We hiked out.The ranger waved."), [
    "We hiked out.",
    "The ranger waved.",
  ]);
  assertEquals(sentencesOf("Lunch in St.Ives was great."), [
    "Lunch in St.Ives was great.",
  ]);
});

Deno.test("a clean clause reads as a sentence on its own (#505)", () => {
  assert(isCleanClause("Camped by the meadow", true));
  assert(isCleanClause("Elk at the edge of the trees at dawn.", false));
  assert(!isCleanClause("found one of the more stunning night skies", false));
  assert(isCleanClause("found a camp by the lake", true)); // a dictated note
  assert(isCleanClause("we laughed about it for an hour.", false));
  assert(!isCleanClause("We climbed the ridge and", true));
  assert(!isCleanClause("The ford was 4", true));
});

Deno.test("Sky Story fallback: no line opens mid-sentence, one note in its order, no sentence spliced (#505)", () => {
  const data = thorofareWords().tripData;
  // "…out.The…" as a phone types it: two sentences.
  const notes = data.notes.map((n, i) =>
    i === 0
      ? {
        ...n,
        content:
          "Left the trailhead at first light.The river crossing was colder than anyone admitted and we laughed about it.",
      }
      : n
  );
  const f = sky({ ...data, notes });
  const byId = new Map(notes.map((n) => [n.id!, n.content]));
  for (const p of f.content!.pages) {
    const ex = p.excerpts ?? [];
    for (const e of ex) {
      assert(opensWell(e.text, { ...data, notes }), e.text);
      // Within one sentence of its note.
      assert(
        sentencesOf(byId.get(e.note_id)!).some((s) => s.includes(e.text)),
        e.text,
      );
    }
    // Two lines of one note: in its order, from two sentences.
    for (let i = 1; i < ex.length; i++) {
      if (ex[i].note_id !== ex[i - 1].note_id) continue;
      const content = byId.get(ex[i].note_id)!;
      assert(content.indexOf(ex[i - 1].text) < content.indexOf(ex[i].text));
      const s = sentencesOf(content);
      assert(
        s.findIndex((x) => x.includes(ex[i].text)) !==
          s.findIndex((x) => x.includes(ex[i - 1].text)),
      );
    }
  }
});

Deno.test("Sky Story: a headline the director writes is a name, never 'found a way through' (#505)", () => {
  const data = thorofareWords().tripData;
  const f = skyStoryFilm(data, {
    "p2.headline": { ids: [], free_title: "found a way through" },
    "p3.headline": { ids: [], free_title: "Wow" },
  }, { heroScores: thorofareWords().heroScores });
  for (const p of f.content!.pages) {
    assert(p.headline !== "found a way through");
    assert(p.headline !== "Wow");
  }
  const r = f.report.find((x) => x.slot === "p2.headline")!;
  assert(r.reason.includes("not a name"), r.reason);
});

Deno.test("Sky Story toward its target: only trims that shorten the film, a line per page stays (#505)", () => {
  const data = thorofareWords().tripData;
  const f = sky(data);
  for (const p of f.content!.pages) {
    assert((p.excerpts ?? []).length >= 1, "every page keeps a line");
  }
  // The target is a goal: the film stops trimming at a line a page.
  assert(f.seconds <= f.limit_seconds + 1e-9);
  for (const t of f.trims.filter((x) => x.includes("toward the target"))) {
    assert(/a (line to a shorter clause|second line left out)/u.test(t), t);
  }
  // Every shortened line is still a clean clause.
  for (const p of f.content!.pages) {
    for (const e of p.excerpts ?? []) {
      assert(isCleanClause(e.text, opensWell(e.text, data)), e.text);
    }
  }
});
