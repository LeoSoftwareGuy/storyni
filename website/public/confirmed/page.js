import { isPhone, pickLanguage, readLink, STRINGS } from "./confirmed.js";

const { state, link } = readLink(location.search, location.hash);
const phone = isPhone(navigator.userAgent, navigator.maxTouchPoints);
let language = pickLanguage(navigator.languages);

const byId = (id) => document.getElementById(id);

function show() {
  const strings = STRINGS[language];
  const handsOff = phone && link !== null;
  const [title, text] =
    strings[state === "confirmed" && handsOff ? "confirmedPhone" : state];
  document.documentElement.lang = language;
  document.title = `${title} · Storyni`;
  byId("title").textContent = title;
  byId("text").textContent = text;
  byId("open").textContent = strings.open;
  byId("open").hidden = !handsOff;
  byId("language").textContent = strings.other;
  byId("language").lang = language === "ru" ? "en" : "ru";
  byId("language").hidden = false;
}

byId("language").addEventListener("click", () => {
  language = language === "ru" ? "en" : "ru";
  show();
});

if (link !== null) byId("open").href = link;
show();
// The app gets the same answer it got before this page existed: a code to
// sign in with, or an error to explain.
if (phone && link !== null) location.href = link;
