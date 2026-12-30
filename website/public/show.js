import { isPhone, pickLanguage } from "./links.js";

/**
 * Fills the page for `{ state, link }` and, on a phone, goes on to `link`.
 * `strings[language]` has a [title, text] per state; `<state>Phone`, when
 * there is one, is for a phone that goes on.
 */
export function show(strings, { state, link }) {
  const goesOn = isPhone(navigator.userAgent, navigator.maxTouchPoints) &&
    link !== null;
  let language = pickLanguage(navigator.languages);
  const byId = (id) => document.getElementById(id);

  function fill() {
    const words = strings[language];
    const [title, text] = (goesOn && words[`${state}Phone`]) || words[state];
    document.documentElement.lang = language;
    document.title = `${title} · Storyni`;
    byId("title").textContent = title;
    byId("text").textContent = text;
    byId("open").textContent = words.open;
    byId("open").hidden = !goesOn;
    byId("language").textContent = words.other;
    byId("language").lang = language === "ru" ? "en" : "ru";
    byId("language").hidden = false;
  }

  byId("language").addEventListener("click", () => {
    language = language === "ru" ? "en" : "ru";
    fill();
  });
  if (link !== null) byId("open").href = link;
  fill();
  if (goesOn) location.href = link;
}
