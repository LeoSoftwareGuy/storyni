// What /confirmed says and where it sends a phone (#612).
import { appLink, errorState, readParams } from "../links.js";

// Keep in sync with AppConstants.authCallbackUrl in the app.
const CALLBACK = "com.leo.storyni://login-callback";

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

/** `link` opens the app, or is null when the app has nothing to do. */
export function readLink(search, hash) {
  const params = readParams(search, hash);
  let state = errorState(params);
  if (state === null) {
    if (params.has("code") || params.has("access_token")) state = "confirmed";
    // The first of the two links of an email change comes with a message only.
    else state = params.has("message") ? "halfway" : "empty";
  }
  return { state, link: appLink(CALLBACK, params) };
}
