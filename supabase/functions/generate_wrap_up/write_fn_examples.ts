// Regenerates the Field Notes example films (#494): fn_examples.json for
// the edge function's test and the app's copy; see fn_examples.ts.
//   deno run --allow-write write_fn_examples.ts
import { FN_EXAMPLES_DART, fnExamples, fnExamplesDart } from "./fn_examples.ts";

await Deno.writeTextFile(
  new URL("./fn_examples.json", import.meta.url),
  JSON.stringify(fnExamples(), null, 1) + "\n",
);
await Deno.writeTextFile(
  new URL(FN_EXAMPLES_DART, import.meta.url),
  fnExamplesDart(),
);
