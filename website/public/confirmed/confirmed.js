// What the page says and where it sends a phone (#612). No DOM in here, so
// `deno test website/` can check it.

// Keep in sync with AppConstants.authCallbackUrl in the app.
const APP_LINK = "com.leo.storyni://login-callback";

// All the app needs from a link. Anything else, session tokens above all,
// is never passed on.
const PASSED_ON = ["code", "error", "error_code", "error_description"];

export const STRINGS = {
  en: {
    confirmed: [
      "Your email is confirmed",
      "Open Storyni on your phone and sign in.",
    ],
    confirmedPhone: [
      "Your email is confirmed",
      "Opening Storyni… If nothing happens, tap the button.",
    ],
    halfway: [
      "One more to go",
      "Now open the link we sent to your other email address. Your email changes once both are confirmed.",
    ],
    expired: [
      "This link has expired",
      "Or it was already used. If you've confirmed your email before, just sign in to Storyni on your phone. If not, ask for a new link there.",
    ],
    failed: [
      "That didn't work",
      "We couldn't confirm your email with this link. Ask for a new one in Storyni on your phone.",
    ],
    empty: [
      "Nothing to confirm here",
      "Open the link from our email, or open Storyni on your phone and sign in.",
    ],
    open: "Open Storyni",
    other: "По-русски",
  },
  ru: {
    confirmed: [
      "Почта подтверждена",
      "Откройте Storyni на телефоне и войдите.",
    ],
    confirmedPhone: [
      "Почта подтверждена",
      "Открываем Storyni… Если ничего не происходит, нажмите кнопку.",
    ],
    halfway: [
      "Остался ещё один шаг",
      "Теперь откройте ссылку, которую мы отправили на другой ваш адрес. Почта сменится, когда вы подтвердите оба.",
    ],
    expired: [
      "Ссылка больше не действует",
      "Она устарела или уже была использована. Если вы уже подтвердили почту, просто войдите в Storyni на телефоне. Если нет, запросите там новую ссылку.",
    ],
    failed: [
      "Не получилось",
      "Не удалось подтвердить почту по этой ссылке. Запросите новую в Storyni на телефоне.",
    ],
    empty: [
      "Здесь нечего подтверждать",
      "Откройте ссылку из нашего письма или откройте Storyni на телефоне и войдите.",
    ],
    open: "Открыть Storyni",
    other: "In English",
  },
};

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

/**
 * Reads what Supabase added to the address (`?query` and `#fragment`).
 * `link` opens the app with it, or null when the app has nothing to do.
 */
export function readLink(search, hash) {
  const params = new URLSearchParams(search);
  for (const [key, value] of new URLSearchParams(hash.replace(/^#/, ""))) {
    if (!params.has(key)) params.set(key, value);
  }

  let state = "empty";
  if (params.get("error_code") === "otp_expired") state = "expired";
  else if (params.has("error") || params.has("error_code")) state = "failed";
  else if (params.has("code") || params.has("access_token")) {
    state = "confirmed";
  } // The first of the two links of an email change comes with a message only.
  else if (params.has("message")) state = "halfway";

  const passed = new URLSearchParams();
  for (const key of PASSED_ON) {
    if (params.has(key)) passed.set(key, params.get(key));
  }
  const query = passed.toString();
  return { state, link: query ? `${APP_LINK}?${query}` : null };
}
