import { show } from "../show.js";
import { readResetLink, STRINGS } from "./reset.js";

show(STRINGS, readResetLink(location.search, location.hash));
