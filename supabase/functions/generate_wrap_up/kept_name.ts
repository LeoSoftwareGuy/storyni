// A kept film shows the memory's current name (#484).
//
// A kept film is frozen (#187): its content is returned as stored and never
// rebuilt on open. Its name is the one exception: renaming a kept memory is
// allowed, and the film's title follows on its next play. This swaps the
// name into every place a film shows it, on the way out — nothing is
// written, no AI call is made, and the director's words stay as they were.
import { splitKeepsakeTitle } from "./assemble.ts";

type Json = Record<string, unknown>;

function isObject(value: unknown): value is Json {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/// [content] with the memory's [name] in the classic film's keepsake title,
/// Sky Story's title, Neon Night's title and Golden Vows' names. A film
/// without one of those keeps its shape; a blank name changes nothing.
export function withMemoryName(content: unknown, name: unknown): unknown {
  if (!isObject(content) || typeof name !== "string") return content;
  const trimmed = name.trim();
  if (trimmed.length === 0) return content;

  const out: Json = { ...content };
  if (isObject(content.keepsake)) {
    out.keepsake = { ...content.keepsake, ...splitKeepsakeTitle(trimmed) };
  }
  if (isObject(content.sky) && "title" in content.sky) {
    out.sky = { ...content.sky, title: trimmed };
  }
  if (isObject(content.neon_night) && "title" in content.neon_night) {
    out.neon_night = { ...content.neon_night, title: trimmed };
  }
  if (isObject(content.golden_vows) && "names" in content.golden_vows) {
    out.golden_vows = { ...content.golden_vows, names: trimmed };
  }
  return out;
}
