// Regenerates the First Snow example films (#508): fs_examples.json for
// the edge function's test and the app's copy; see fs_examples.ts.
//   deno run --allow-read --allow-write write_fs_examples.ts
import { FS_EXAMPLES_DART, fsExamples, fsExamplesDart } from "./fs_examples.ts";

await Deno.writeTextFile(
  new URL("./fs_examples.json", import.meta.url),
  JSON.stringify(fsExamples(), null, 1) + "\n",
);
await Deno.writeTextFile(
  new URL(FS_EXAMPLES_DART, import.meta.url),
  fsExamplesDart(),
);
