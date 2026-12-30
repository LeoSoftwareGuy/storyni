// What /confirmed and /reset share (#612). No DOM in here, so
// `deno test website/` can check it.

/** Russian when it comes before English in the browser's languages. */
export function pickLanguage(languages) {
  for (const tag of languages ?? []) {
    const code = tag.toLowerCase().split("-")[0];
    if (code === "ru" || code === "en") return code;
  }
  return "en";
}

/** iPads say they're Macs, but no Mac has a touch screen. */
export function isPhone(userAgent, touchPoints) {
  return /iPhone|iPad|iPod|Android/i.test(userAgent) ||
    (/Macintosh/i.test(userAgent) && touchPoints > 1);
}

/** What Supabase added to the address, in the `?query` or the `#fragment`. */
export function readParams(search, hash) {
  const params = new URLSearchParams(search);
  for (const [key, value] of new URLSearchParams(hash.replace(/^#/, ""))) {
    if (!params.has(key)) params.set(key, value);
  }
  return params;
}

/** `expired`, `failed`, or null when the link brought no error. */
export function errorState(params) {
  if (params.get("error_code") === "otp_expired") return "expired";
  return params.has("error") || params.has("error_code") ? "failed" : null;
}

// All the app needs from a link. Anything else, session tokens above all,
// is never passed on.
const PASSED_ON = ["code", "error", "error_code", "error_description"];

/** Opens the app at `callback` with the link's answer; null without one. */
export function appLink(callback, params) {
  const passed = new URLSearchParams();
  for (const key of PASSED_ON) {
    if (params.has(key)) passed.set(key, params.get(key));
  }
  const query = passed.toString();
  return query ? `${callback}?${query}` : null;
}
