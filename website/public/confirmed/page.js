import { show } from "../show.js";
import { readLink, STRINGS } from "./confirmed.js";

show(STRINGS, readLink(location.search, location.hash));
