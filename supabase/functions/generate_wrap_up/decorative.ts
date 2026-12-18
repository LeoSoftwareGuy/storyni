// Photos for a film's decorative ending — Sky Story's balloon mosaic, the
// Golden Vows and Neon Night hearts (#378).
//
// Every photo shown in the film (#294, #577) may be in the ending, spread
// evenly and in order; "Don't show" photos never appear. (Before #577 an
// Always pick got a proper moment elsewhere and stayed out of the ending
// unless the ending needed topping up; the choice is now one boolean.)

import type { TripData } from "./gather.ts";
import { sortPhotosChronologically, spreadEvenly } from "./assemble.ts";

type Photo = TripData["photos"][number];

// Up to [max] photos for the ending, chronological.
export function decorativePhotos(
  photos: readonly Photo[],
  max: number,
): Photo[] {
  const usable = sortPhotosChronologically(
    photos.filter((p) => p.use_in_wrap_up !== false),
  );
  return spreadEvenly(usable, max);
}
