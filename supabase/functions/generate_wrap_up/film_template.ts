// The memory's film template, decided in code before the director runs and
// never changed by it. Since #507 from facts, not loose vibes — first match
// wins:
//   1. Romantic vibe → Golden Vows;
//   2. Nightlife vibe → Neon Night (Last Round is paused, #477);
//   3. Hiking & camping vibe → Field Notes;
//   4. winter → First Snow, once it ships (until then skipped): ≥ 30 % of
//      the photos show snow or ice, or most photos fall in their
//      hemisphere's winter months at |latitude| ≥ 40° with ≥ 10 % snow
//      photos (snow is read only when half the photos are described);
//   5. warm weather → Sunkissed (#551), once it ships (until then skipped):
//      most of the memory's days in the summer months of their hemisphere
//      at |latitude| < 60°, or a tropical place (|latitude| ≤ 23.5°) in any
//      month — never a winter memory (rule 4 comes first);
//   6. everything else → Sky Story.
// The rules live in film_templates.json, shared with the app (lib/features/
// wrap_up/domain/film_template.dart mirrors the vibe rules; a Dart test
// checks they agree). The handler stores the route in
// `content.film_route` and reuses it (filmRouteFor), so a draft keeps its
// film as photos come in; kept films never change.

import config from "./film_templates.json" with { type: "json" };
import type { TripData } from "./gather.ts";

// Every template the app can play.
export const FILM_TEMPLATES = [
  "golden_vows",
  "neon_night",
  "field_notes",
  "first_snow",
  "sunkissed",
  "sky_story",
] as const;
export type FilmTemplate = typeof FILM_TEMPLATES[number];

// What the routing can name: any template (First Snow since #507, its
// content since #508).
export type RoutedTemplate = FilmTemplate;

// What a chosen template plays as.
export type PlayedTemplate = FilmTemplate;

// Whether warm weather routes to Sunkissed (#551: off until its player
// ships).
export const SUNKISSED_ENABLED: boolean = config.warm.enabled;

// Bumped when the rules change: a draft routed by an older version is
// routed again on its next open (once — the new route is stored).
export const ROUTING_VERSION: number = config.routingVersion;

// Whether winter routes to First Snow (#507: off until its template ships).
export const FIRST_SNOW_ENABLED: boolean = config.winter.enabled;

// The template [vibes] alone choose (rules 1–3, else Sky Story): the line
// theme of a film's words. The film itself comes from routeFilm.
export function chosenTemplate(vibes: readonly string[]): FilmTemplate {
  return vibeRule(vibes)?.template ?? (config.default as FilmTemplate);
}

// The vibes whose words rank as outdoors lines (#433's theme): the trail
// vibes keep it after #507 took the film away from Adventure, Road trip and
// Wildlife — their Sky Story still prefers a summit line to a generic one.
const OUTDOOR_VIBES = [
  "hiking & camping",
  "adventure",
  "road trip",
  "wildlife",
];

// The film whose line theme [vibes] read (excerpts.ts lineThemeFor):
// the vibe rules, else outdoors vibes read as Field Notes.
export function themeTemplate(vibes: readonly string[]): FilmTemplate {
  const rule = vibeRule(vibes);
  if (rule) return rule.template;
  return vibes.some((v) => OUTDOOR_VIBES.includes(v.trim().toLowerCase()))
    ? "field_notes"
    : (config.default as FilmTemplate);
}

// What the chosen template plays as in the app today.
export function playedTemplate(vibes: readonly string[]): PlayedTemplate {
  const chosen = chosenTemplate(vibes);
  return ((config.playsAs as Record<string, string>)[chosen] ??
    chosen) as PlayedTemplate;
}

// The first vibe rule the memory meets, ignoring case and spacing.
function vibeRule(
  vibes: readonly string[],
): { template: FilmTemplate; vibe: string } | null {
  const own = new Set(vibes.map((v) => v.trim().toLowerCase()));
  for (const rule of config.priority) {
    const vibe = rule.vibes.find((v) => own.has(v.toLowerCase()));
    if (vibe) return { template: rule.template as FilmTemplate, vibe };
  }
  return null;
}

// The route a memory's film took, stored in `content.film_route`.
export interface FilmRoute {
  version: number;
  // What the rules chose.
  template: RoutedTemplate;
  // Why, for the Plan inspector: "Hiking & camping vibe", "Winter: 42 %
  // snow photos", "Default: …".
  reason: string;
  // The vibes it was routed from: a vibe edit (#484) routes again.
  vibes: string[];
}

// What [route] plays: First Snow plays Sky Story while its flag is off
// (#508: the content is built, the player ships with the flag); [firstSnow]
// overrides the flag (tests, the recorder).
export function playedOf(
  route: FilmRoute,
  firstSnow: boolean = FIRST_SNOW_ENABLED,
  sunkissed: boolean = SUNKISSED_ENABLED,
): FilmTemplate {
  return route.template === "first_snow"
    ? (firstSnow ? "first_snow" : "sky_story")
    : route.template === "sunkissed"
    ? (sunkissed ? "sunkissed" : "sky_story")
    : (FILM_TEMPLATES as readonly string[]).includes(route.template)
    ? route.template
    : "sky_story";
}

// Words in a photo summary that mean snow or ice. "Ice cream" and iced
// drinks aren't winter.
const SNOW =
  /\b(snow\w*|ski|skis|skiing|skier|skiers|ski-\w+|sledg\w*|sled|sleds|sledding|glacier\w*|icy|ice|frozen|frost\w*|icicles?|blizzard|igloo|snowboard\w*|wintry|snowy)\b/gi;
const NOT_SNOW =
  /\b(ice[- ]cream|iced (coffee|tea|latte|drink)s?|ice cubes?)\b/gi;

// The snow or ice words in a photo summary (lowercased), none when it
// shows neither. Summaries are written by the director's photo analysis
// (photo_analysis.ts) in English, whatever the app's language.
export function snowWords(summary: string | null | undefined): string[] {
  if (!summary) return [];
  return [...summary.replace(NOT_SNOW, "").matchAll(SNOW)].map((m) =>
    m[0].toLowerCase()
  );
}

// Whether a photo summary shows snow or ice.
export function showsSnow(summary: string | null | undefined): boolean {
  return snowWords(summary).length > 0;
}

// Words in a photo summary that mean water: sea, beach, pool, lake, coast
// (#551: the water scene needs at least two such photos). Written by the
// photo analysis in English, like the snow words.
const WATER =
  /\b(sea|seas|seaside|beach|beaches|pool|pools|lake|lakes|lakeside|coast|coastal|coastline|ocean|oceans|shore|shores|shoreline|swimming|swimmer|swimmers|swim|swam|lagoon)\b/gi;
// A pool table or a car pool isn't water.
const NOT_WATER = /\b(pool tables?|car ?pool\w*)\b/gi;

// The water words in a photo summary (lowercased), none when it shows no
// water.
export function waterWords(summary: string | null | undefined): string[] {
  if (!summary) return [];
  return [...summary.replace(NOT_WATER, "").matchAll(WATER)].map((m) =>
    m[0].toLowerCase()
  );
}

// Whether a photo summary shows water.
export function showsWater(summary: string | null | undefined): boolean {
  return waterWords(summary).length > 0;
}

// The ids of the film photos that show water: Sunkissed's water scene is a
// candidate only with at least `minWaterPhotos` of them.
export function waterPhotoIds(tripData: TripData): string[] {
  return tripData.photos
    .filter((p) => p.use_in_wrap_up !== false && showsWater(p.summary))
    .map((p) => p.id);
}

const NORTH_WINTER = new Set([12, 1, 2]);
const SOUTH_WINTER = new Set([6, 7, 8]);
const NORTH_SUMMER = SOUTH_WINTER;
const SOUTH_SUMMER = NORTH_WINTER;

// The winter facts of a memory's film photos (#507).
export interface WinterFacts {
  // The film's photos; those with an analysis summary, and those showing
  // snow or ice.
  photos: number;
  described: number;
  snowy: number;
  // The snow words seen, most frequent first (the inspector's Route line).
  words: string[];
  // Photos with a position (their GPS, else the picked place) and a date;
  // those at |lat| ≥ the cold line; those in their hemisphere's winter.
  located: number;
  cold: number;
  inWinter: number;
  // The median |latitude| of the located photos, for the reason.
  latitude: number | null;
}

export function winterFacts(tripData: TripData): WinterFacts {
  const photos = tripData.photos.filter((p) => p.use_in_wrap_up !== false);
  const described = photos.filter((p) => (p.summary ?? "").trim());
  const placeLat = tripData.trip.place_lat ?? null;
  const lats: number[] = [];
  let cold = 0;
  let inWinter = 0;
  for (const p of photos) {
    const lat = typeof p.lat === "number" ? p.lat : placeLat;
    const month = monthOf(p.day_date ?? p.taken_at ?? null);
    if (lat === null || month === null) continue;
    lats.push(Math.abs(lat));
    if (Math.abs(lat) >= config.winter.minLatitude) cold++;
    if ((lat >= 0 ? NORTH_WINTER : SOUTH_WINTER).has(month)) inWinter++;
  }
  lats.sort((a, b) => a - b);
  const counts = new Map<string, number>();
  let snowy = 0;
  for (const p of described) {
    const words = snowWords(p.summary);
    if (words.length) snowy++;
    for (const w of new Set(words)) counts.set(w, (counts.get(w) ?? 0) + 1);
  }
  return {
    photos: photos.length,
    described: described.length,
    snowy,
    words: [...counts].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
      .map(([w]) => w),
    located: lats.length,
    cold,
    inWinter,
    latitude: lats.length ? lats[Math.floor(lats.length / 2)] : null,
  };
}

function monthOf(date: string | null): number | null {
  const m = date?.match(/^\d{4}-(\d{2})-\d{2}/);
  return m ? Number(m[1]) : null;
}

const pct = (n: number, of: number) => Math.round((n / of) * 100);

// Whether [facts] make a winter memory, and why (or why not). Snow is
// read only when at least half the photos have a description: past that,
// ≥ 30 % snow photos is winter; winter months at a cold place are winter
// only with some snow (≥ 10 %), so a mild Rome Christmas isn't.
export function winterOf(
  facts: WinterFacts,
): { winter: boolean; why: string } {
  const w = config.winter;
  const readable = facts.photos > 0 &&
    facts.described / facts.photos >= w.describedShare;
  const share = readable ? facts.snowy / facts.described : 0;
  const words = facts.words.length
    ? ` (${facts.words.slice(0, 4).join(", ")})`
    : "";
  const snow = readable
    ? `${pct(facts.snowy, facts.described)} % snow photos${words}`
    : `snow not read: descriptions on ${facts.described} of ${facts.photos} photos`;
  if (readable && share >= w.snowShare) {
    return { winter: true, why: snow };
  }
  if (facts.located === 0) {
    return { winter: false, why: `${snow}, no photo positions` };
  }
  const months = pct(facts.inWinter, facts.located);
  const lat = `lat ${Math.round(facts.latitude ?? 0)}`;
  const season = `${months} % of photos in winter months, ${lat}`;
  const coldSeason = facts.inWinter / facts.located > w.winterMonthsShare &&
    facts.cold / facts.located > 0.5;
  if (coldSeason && readable && share >= w.seasonSnowShare) {
    return { winter: true, why: `${season}, ${snow}` };
  }
  return {
    winter: false,
    why: coldSeason
      ? `${season}, but ${snow}: no snow evidence`
      : `${snow}, ${season}`,
  };
}

// The warm-weather facts of a memory (#551): its days (by the photos'
// Journal day) with a position — the day's photos' GPS, else the picked
// place — and which of them fall in their hemisphere's summer.
export interface WarmFacts {
  days: number;
  // Days with a position, and those in summer.
  located: number;
  summer: number;
  // The median |latitude| of the located days, for the reason.
  latitude: number | null;
  // Film photos that show water (the water scene's words).
  waterPhotos: number;
}

export function warmFacts(tripData: TripData): WarmFacts {
  const placeLat = tripData.trip.place_lat ?? null;
  const byDay = new Map<string, { lats: number[]; any: boolean }>();
  for (const p of tripData.photos) {
    if (p.use_in_wrap_up === false) continue;
    const day = (p.day_date ?? p.taken_at ?? "").slice(0, 10);
    if (!day) continue;
    const d = byDay.get(day) ?? { lats: [], any: false };
    d.any = true;
    if (typeof p.lat === "number") d.lats.push(p.lat);
    byDay.set(day, d);
  }
  const lats: number[] = [];
  let summer = 0;
  for (const [day, d] of byDay) {
    d.lats.sort((a, b) => a - b);
    const lat = d.lats.length
      ? d.lats[Math.floor(d.lats.length / 2)]
      : placeLat;
    const month = monthOf(day);
    if (lat === null || month === null) continue;
    lats.push(Math.abs(lat));
    if ((lat >= 0 ? NORTH_SUMMER : SOUTH_SUMMER).has(month)) summer++;
  }
  lats.sort((a, b) => a - b);
  return {
    days: byDay.size,
    located: lats.length,
    summer,
    latitude: lats.length ? lats[Math.floor(lats.length / 2)] : null,
    waterPhotos: waterPhotoIds(tripData).length,
  };
}

// Whether [facts] make a warm-weather memory, and why (or why not): most
// of its days in summer at |latitude| < 60°, or a tropical place in any
// month, or — winter sun — a place up to 30° from the equator in any month
// when at least `minWaterPhotos` photos show water (Muscat, Dubai,
// Tenerife in winter). An unknown position is never warm.
export function warmOf(facts: WarmFacts): { warm: boolean; why: string } {
  const w = config.warm;
  if (facts.located === 0 || facts.latitude === null) {
    return { warm: false, why: "no photo positions or picked place" };
  }
  const lat = `lat ${Math.round(facts.latitude)}`;
  if (facts.latitude <= w.tropicalLatitude) {
    return { warm: true, why: `tropical (${lat})` };
  }
  if (
    facts.latitude <= w.winterSunLatitude &&
    facts.waterPhotos >= w.minWaterPhotos
  ) {
    return {
      warm: true,
      why: `winter sun (${lat}, ${facts.waterPhotos} water photos)`,
    };
  }
  const season = `${facts.summer} of ${facts.located} days in summer, ${lat}`;
  if (
    facts.summer / facts.located > w.summerShare &&
    facts.latitude < w.maxLatitude
  ) {
    return { warm: true, why: season };
  }
  return { warm: false, why: season };
}

// Routes a memory to its film (#507). [firstSnow] overrides whether winter
// routes to First Snow (tests; off until the template ships).
export function routeFilm(
  tripData: TripData,
  options: { firstSnow?: boolean; sunkissed?: boolean } = {},
): FilmRoute {
  const vibes = [...tripData.trip.vibes];
  const route = (template: RoutedTemplate, reason: string): FilmRoute => ({
    version: ROUTING_VERSION,
    template,
    reason,
    vibes,
  });
  const rule = vibeRule(vibes);
  if (rule) return route(rule.template, `${rule.vibe} vibe`);
  const winter = winterOf(winterFacts(tripData));
  const firstSnow = options.firstSnow ?? FIRST_SNOW_ENABLED;
  if (winter.winter && firstSnow) {
    return route(
      config.winter.template as RoutedTemplate,
      `Winter: ${winter.why}`,
    );
  }
  const fallback = config.default as FilmTemplate;
  if (winter.winter) {
    return route(
      fallback,
      `Winter (First Snow not shipped yet): ${winter.why}`,
    );
  }
  const warm = warmOf(warmFacts(tripData));
  const sunkissed = options.sunkissed ?? SUNKISSED_ENABLED;
  if (warm.warm && sunkissed) {
    return route(config.warm.template as RoutedTemplate, `Warm: ${warm.why}`);
  }
  return warm.warm
    ? route(fallback, `Warm (Sunkissed not shipped yet): ${warm.why}`)
    : route(
      fallback,
      `Default: no vibe rule, not winter (${winter.why}), not warm (${warm.why})`,
    );
}

// Same vibes, ignoring order, case and spacing.
function sameVibes(a: readonly string[], b: readonly string[]): boolean {
  const key = (v: readonly string[]) =>
    [...new Set(v.map((s) => s.trim().toLowerCase()))].sort().join("|");
  return key(a) === key(b);
}

// A stored route (`content.film_route`), when it's one.
export function storedRoute(content: unknown): FilmRoute | null {
  if (typeof content !== "object" || content === null) return null;
  const r = (content as Record<string, unknown>).film_route;
  if (typeof r !== "object" || r === null) return null;
  const route = r as Record<string, unknown>;
  return typeof route.version === "number" &&
      typeof route.template === "string" &&
      typeof route.reason === "string" && Array.isArray(route.vibes)
    ? route as unknown as FilmRoute
    : null;
}

// A draft's route (#507): routing runs when the film is first built and is
// kept after that — so a draft doesn't switch films as photos come in. It
// runs again only for a route from an older routing version (once) or
// when the vibes changed (#484's vibe edit says the film changes).
export function filmRouteFor(
  existingContent: unknown,
  tripData: TripData,
  options: { firstSnow?: boolean; sunkissed?: boolean } = {},
): { route: FilmRoute; fresh: boolean } {
  const stored = keptRouteFor(existingContent, tripData.trip.vibes);
  if (stored) return { route: stored, fresh: false };
  return { route: routeFilm(tripData, options), fresh: true };
}

// The stored route a draft with [vibes] keeps (same routing version, same
// vibes), else null: the film is routed again (#507, #628).
export function keptRouteFor(
  existingContent: unknown,
  vibes: readonly string[],
): FilmRoute | null {
  const stored = storedRoute(existingContent);
  return stored && stored.version === ROUTING_VERSION &&
      sameVibes(stored.vibes, vibes)
    ? stored
    : null;
}

// A `route_preview` request's vibes (#628): null when it isn't a list of
// at most 12 short strings.
export function parsePreviewVibes(value: unknown): string[] | null {
  if (!Array.isArray(value) || value.length > 12) return null;
  if (!value.every((v) => typeof v === "string" && v.length <= 60)) {
    return null;
  }
  return value as string[];
}
