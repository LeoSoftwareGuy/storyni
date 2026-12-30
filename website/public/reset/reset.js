// What /reset says and where it sends a phone (#612).
//
// Opening Supabase's link uses it up, on any device. So the email links here
// with that link in the fragment, and only a phone goes on to it: opened on
// a computer first, it still works on the phone. The fragment also never
// reaches a server's logs.
import { appLink, errorState, readParams } from "../links.js";

// Keep in sync with AppConstants.passwordResetCallbackUrl in the app.
const CALLBACK = "com.leo.storyni://reset-callback";

// The hosted project, and a local one for development.
const SUPABASE = [
  "https://pvpepoqiopmezyinnrwp.supabase.co",
  "http://127.0.0.1:54321",
  "http://localhost:54321",
];
const REDIRECTS = ["https://storyni.app/reset", CALLBACK];

export const STRINGS = {
  en: {
    ready: [
      "Set a new password",
      "Open this link on your phone to set a new password.",
    ],
    readyPhone: [
      "Set a new password",
      "Opening Storyni… If nothing happens, tap the button.",
    ],
    expired: [
      "This link has expired",
      "Or it was already used. Ask for a new one in Storyni on your phone: Log in, then Forgot password?",
    ],
    failed: [
      "That didn't work",
      "We couldn't open this link. Ask for a new one in Storyni on your phone: Log in, then Forgot password?",
    ],
    empty: [
      "Nothing to reset here",
      "Open the link from our email on your phone.",
    ],
    open: "Open Storyni",
    other: "По-русски",
  },
  ru: {
    ready: [
      "Новый пароль",
      "Откройте эту ссылку на телефоне, чтобы задать новый пароль.",
    ],
    readyPhone: [
      "Новый пароль",
      "Открываем Storyni… Если ничего не происходит, нажмите кнопку.",
    ],
    expired: [
      "Ссылка больше не действует",
      "Она устарела или уже была использована. Запросите новую в Storyni на телефоне: «Войти», затем «Забыли пароль?».",
    ],
    failed: [
      "Не получилось",
      "Не удалось открыть эту ссылку. Запросите новую в Storyni на телефоне: «Войти», затем «Забыли пароль?».",
    ],
    empty: [
      "Здесь нечего сбрасывать",
      "Откройте ссылку из нашего письма на телефоне.",
    ],
    open: "Открыть Storyni",
    other: "In English",
  },
};

// Used up just now, by this device: a phone goes on to the app.
for (const words of Object.values(STRINGS)) {
  words.used = words.expired;
  words.usedPhone = words.readyPhone;
}

/** Supabase's own link, rebuilt from its parts; null when it isn't one. */
function supabaseLink(value) {
  if (!URL.canParse(value)) return null;
  const url = new URL(value);
  const token = url.searchParams.get("token");
  if (
    !SUPABASE.includes(url.origin) || url.pathname !== "/auth/v1/verify" ||
    url.searchParams.get("type") !== "recovery" || !token
  ) return null;
  const asked = url.searchParams.get("redirect_to");
  const query = new URLSearchParams({
    token,
    type: "recovery",
    redirect_to: REDIRECTS.includes(asked) ? asked : CALLBACK,
  });
  return `${url.origin}${url.pathname}?${query}`;
}

/**
 * `link` is where a phone goes next: Supabase first, which comes back here
 * with a code or an error, then the app.
 */
export function readResetLink(search, hash) {
  const params = readParams(search, hash);
  if (params.has("link")) {
    const link = supabaseLink(params.get("link"));
    return { state: link ? "ready" : "failed", link };
  }
  const link = appLink(CALLBACK, params);
  // A code means the link is used up: a phone hands it to the app, a
  // computer can only say so.
  if (params.has("code") && errorState(params) === null) {
    return { state: "used", link };
  }
  return { state: errorState(params) ?? "empty", link };
}
