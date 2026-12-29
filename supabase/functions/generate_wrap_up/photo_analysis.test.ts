import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  analysePhotos,
  MAX_ANALYSED_PHOTOS,
  parsePhotoAnalysis,
  type PhotoAnalysisRow,
  photosNeedingAnalysis,
  plannablePhotos,
  smallPhotoPath,
} from "./photo_analysis.ts";
import {
  analysisFor,
  directorTripData,
  toolResponse,
} from "./director_fixtures.ts";
import { parseDirectorFlag } from "./director_flag.ts";

Deno.test("parsePhotoAnalysis keeps valid entries, prefixes dup groups, reports the rest", () => {
  const { analyses, problems } = parsePhotoAnalysis(
    {
      photos: [
        { ...analysisFor("a"), dup_group: "x" },
        { ...analysisFor("b"), setting: "space" },
        { ...analysisFor("stranger") },
        {
          ...analysisFor("c"),
          summary:
            "one two three four five six seven eight nine ten eleven twelve thirteen",
          hero_score: 4.4,
        },
      ],
    },
    ["a", "b", "c", "d"],
    "b0-",
  );

  assertEquals(analyses.map((a) => a.photo_id), ["a", "c"]);
  assertEquals(analyses[0].dup_group, "b0-x");
  assertEquals(analyses[1].summary.split(" ").length, 12);
  assertEquals(analyses[1].hero_score, 4);
  assertEquals(problems, [
    "b: malformed entry",
    'unknown photo_id "stranger"',
    "c: summary cut to 12 words",
    "b: missing",
    "d: missing",
  ]);
});

Deno.test("parsePhotoAnalysis rejects input without a photos array", () => {
  assertEquals(parsePhotoAnalysis({}, ["a"], "").analyses, []);
});

Deno.test("plannablePhotos drops Leave out photos and keeps chronological order", () => {
  const data = directorTripData();
  data.photos[3].use_in_wrap_up = false;
  data.photos.reverse();
  const ids = plannablePhotos(data).map((p) => p.id);
  assertEquals(ids.length, 11);
  assertEquals(ids[0], "p00");
  assertEquals(ids.includes("p03"), false);
});

Deno.test("plannablePhotos caps a big memory, spread over it", () => {
  const base = directorTripData().photos[0];
  const photos = Array.from({ length: 300 }, (_, i) => ({
    ...base,
    id: `x${String(i).padStart(3, "0")}`,
    taken_at: new Date(Date.UTC(2026, 8, 1, 0, i)).toISOString(),
    use_in_wrap_up: true,
  }));
  const picked = plannablePhotos(directorTripData({ photos }));
  assertEquals(picked.length, MAX_ANALYSED_PHOTOS);
  assertEquals(picked[0].id < "x100", true);
  assertEquals(picked[picked.length - 1].id > "x200", true);
});

Deno.test("photosNeedingAnalysis skips photos cached from the same file", () => {
  const photos = directorTripData().photos.slice(0, 3);
  const cached = new Map<string, PhotoAnalysisRow>([
    ["p00", {
      ...analysisFor("p00"),
      trip_id: "t",
      storage_path: "u/t/p00.jpg",
      model: "m",
    }],
    ["p01", {
      ...analysisFor("p01"),
      trip_id: "t",
      storage_path: "u/t/old.jpg",
      model: "m",
    }],
  ]);
  assertEquals(
    photosNeedingAnalysis(photos, cached).map((p) => p.id),
    ["p01", "p02"],
  );
});

// A Storage bucket stub: createSignedUrl / createSignedUrls hand back
// predictable URLs; paths in [missing] come back unsigned.
function storageClient(missing: string[] = []) {
  const calls: { method: string; args: unknown[] }[] = [];
  const bucket = {
    createSignedUrls: (paths: string[], seconds: number) => {
      calls.push({ method: "createSignedUrls", args: [paths, seconds] });
      return Promise.resolve({
        data: paths.filter((p) => !missing.includes(p)).map((p) => ({
          path: p,
          signedUrl: `https://file.test/${p}`,
          error: null,
        })),
        error: null,
      });
    },
  };
  return { calls, client: { storage: { from: () => bucket } } };
}

Deno.test("analysePhotos sends photos as URL image blocks, never base64", async () => {
  const photos = directorTripData().photos.slice(0, 3);
  const { client } = storageClient();
  const bodies: Record<string, unknown>[] = [];
  const fetchImpl = ((_url: string | URL | Request, init?: RequestInit) => {
    const body = JSON.parse(init!.body as string);
    bodies.push(body);
    return Promise.resolve(
      toolResponse("emit_photo_analysis", {
        photos: photos.map((p) => analysisFor(p.id)),
      }),
    );
  }) as typeof fetch;

  const run = await analysePhotos({
    client,
    apiKey: "key",
    model: "m",
    fetchImpl,
    log: () => {},
  }, photos);

  assertEquals(run.failedIds, []);
  assertEquals(run.analysed.length, 3);
  const content = (bodies[0].messages as { content: unknown[] }[])[0]
    .content as { type: string; source?: Record<string, unknown> }[];
  const images = content.filter((b) => b.type === "image");
  assertEquals(
    images.map((b) => b.source),
    photos.map((p) => ({
      type: "url",
      url: `https://file.test/${smallPhotoPath(p.storage_path)}`,
    })),
  );
  assertEquals(JSON.stringify(bodies[0]).includes("base64"), false);
});

Deno.test("a photo without a small copy is never sent, not even as the original", async () => {
  const photos = directorTripData().photos.slice(0, 3);
  const { client, calls } = storageClient([
    smallPhotoPath(photos[1].storage_path),
  ]);
  const bodies: string[] = [];
  const fetchImpl = ((_url: string | URL | Request, init?: RequestInit) => {
    bodies.push(init!.body as string);
    return Promise.resolve(
      toolResponse("emit_photo_analysis", {
        photos: [analysisFor(photos[0].id), analysisFor(photos[2].id)],
      }),
    );
  }) as typeof fetch;

  const run = await analysePhotos(
    { client, apiKey: "k", model: "m", fetchImpl, log: () => {} },
    photos,
  );

  assertEquals(run.failedIds, [photos[1].id]);
  assertEquals(run.analysed.length, 2);
  for (const photo of photos) {
    assertEquals(bodies[0].includes(photo.storage_path), false);
  }
  // Only small copies were ever signed.
  assertEquals(
    calls.flatMap((c) => c.args[0] as string[]),
    photos.map((p) => smallPhotoPath(p.storage_path)),
  );
});

Deno.test("smallPhotoPath sits next to the photo, always a .small.jpg", () => {
  assertEquals(smallPhotoPath("u/t/a.jpg"), "u/t/a.small.jpg");
  assertEquals(smallPhotoPath("u/t/a.heic"), "u/t/a.small.jpg");
  assertEquals(smallPhotoPath("u/t.x/a"), "u/t.x/a.small.jpg");
});

Deno.test("parseDirectorFlag: on by default, off switch, listed ids", () => {
  const some = parseDirectorFlag(" leo , other ");
  assertEquals(some("leo"), true);
  assertEquals(some("other"), true);
  assertEquals(some("stranger"), false);
  assertEquals(parseDirectorFlag("*")("anyone"), true);
  assertEquals(parseDirectorFlag(undefined)("leo"), true);
  assertEquals(parseDirectorFlag("")("leo"), true);
  assertEquals(parseDirectorFlag(" off ")("leo"), false);
});
