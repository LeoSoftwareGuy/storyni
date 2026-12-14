// Writes sk_examples.json: the server's own Sunkissed cut of the design's
// reference films (5, 12, 18 and 30 photos), for the app's tests (#551).
//   deno run --allow-write --allow-read write_sk_examples.ts
import { sunkissedFilm } from "./sk_film.ts";
import { memory } from "./sk_fixtures.ts";

export const SK_EXAMPLE_SIZES = [5, 12, 18, 30];

export function skExamples() {
  return SK_EXAMPLE_SIZES.map((n) => {
    const m = memory(n, {
      note: "We swam all afternoon and it was perfect.",
      quests: 3,
      places: n >= 25 ? 3 : 0,
    });
    const film = sunkissedFilm(m, {});
    return {
      name: `n${n}`,
      content: film.content,
      photos: m.photos.map((p) => ({ id: p.id })),
    };
  });
}

if (import.meta.main) {
  Deno.writeTextFileSync(
    new URL("./sk_examples.json", import.meta.url),
    JSON.stringify(skExamples(), null, 1) + "\n",
  );
}
