// Picking the user's own words for the films (#398 R3, R6): candidates cut
// only at sentence or clause boundaries, scored for detail over summary,
// and kept away from drug references or profanity where the film puts
// words big (headlines, the note scene, the finale). Exact words only —
// nothing here rewords or corrects.

// A candidate is at most this long; a longer sentence is cut at its
// clauses.
export const MAX_EXCERPT_CHARS = 140;
const MIN_CLAUSE_CHARS = 20;

function collapse(text: string): string {
  return text.replace(/\s+/g, " ").trim();
}

// [text]'s sentences, exactly as written: each ends at . ! ? … followed by
// a space, or at a line break.
export function sentencesOf(text: string): string[] {
  // A bullet starts one too (#469: "Carpet of wonder.• Size: …"), and so
  // does a capitalised word right after a word's full stop (#505: "We
  // hiked out.The ranger…" is two sentences — never "U.S.", "St.Ives").
  return text.split(
    /(?<=[.!?…])\s+|\n+|\s*(?=•)|(?<=\p{Ll}{3}[.!?…])(?=\p{Lu}\p{Ll})/u,
  ).map(collapse).filter((s) => s.length > 0);
}

// A number as its own word ("4", "1/2", "4,343", "60.90") — a unit or a
// sign attached ("€5", "60.90m", "3h") makes it a quantity, not bare
// (#469).
export function isBareNumber(word: string): boolean {
  const w = word.replace(/^[(«"']+|[)»"'.,;:!?…]+$/gu, "");
  return /^\d+(?:[.,/]\d+)*$/u.test(w);
}

// [text] stops on a bare number ("…to Oman 4 1"): never a line (#469). A
// sentence the user ended on one ("…since 2019!") is whole.
export function endsOnNumber(text: string): boolean {
  if (/[.!?…]["»)]?$/u.test(text.trim())) return false;
  const words = text.trim().split(/\s+/u);
  return words.length > 0 && isBareNumber(words[words.length - 1]);
}

// A long sentence's clauses: cut after , ; : or before a dash, merged back
// until each is long enough to stand on its own — and never right after a
// number (#469: "60.90m × 70.50m, covering…" cuts, "в 8, потом" doesn't).
export function clausesOf(sentence: string): string[] {
  // A comma before a letter cuts too (#454: "утра,сначало"); never a
  // number's ("4,5 кг").
  const pieces = sentence.split(/(?<=[,;:])(?:\s+|(?=\p{L}))|\s+(?=[—–-]\s)/u)
    .map(collapse)
    .filter((p) => p.length > 0);
  // Merged clauses keep the user's punctuation between them ("Weight:
  // Weighs…", #469); a clause never ends on its comma (#450).
  const strip = (t: string) => t.replace(/\s*[,;:]$/u, "");
  const clauses: string[] = [];
  for (const raw of pieces) {
    const last = clauses[clauses.length - 1];
    if (
      last !== undefined &&
      ([...strip(last)].length < MIN_CLAUSE_CHARS || endsOnNumber(strip(last)))
    ) {
      clauses[clauses.length - 1] = `${last} ${raw}`;
    } else {
      clauses.push(raw);
    }
  }
  return clauses.map(strip);
}

// A dictated run-on (#469: no punctuation for 300 characters) breaks
// before a word that opens a clause of its own when spoken.
const RUN_ON_STRONG = new Set([
  "and",
  "then",
  "but",
  "because",
  "which",
  "where",
  "when",
  "after",
  "like",
  "и",
  "а",
  "но",
  "потом",
  "что",
  "где",
  "когда",
  "который",
  "которая",
  "которое",
  "поэтому",
]);
// …and, less readably, before a subject that starts one.
const RUN_ON_WEAK = new Set([
  "i",
  "we",
  "it's",
  "its",
  "they",
  "he",
  "she",
  "our",
  "my",
  "мы",
  "я",
  "он",
  "она",
  "они",
]);
// A piece never ends on a word that needs the next one.
const DANGLING = new Set([
  "a",
  "an",
  "the",
  "to",
  "of",
  "in",
  "on",
  "at",
  "by",
  "for",
  "from",
  "with",
  "and",
  "or",
  "my",
  "our",
  "is",
  "was",
  "that",
  "so",
  "who",
  "в",
  "на",
  "с",
  "к",
  "по",
  "из",
  "у",
  "о",
  "и",
  "а",
  "не",
]);
// The words a run-on piece may open with but needn't show ("and then …").
const LEADING_FILLER =
  /^(?:(?:and|so|then|but|like|basically|и|а|потом|ну)\s+)+/iu;
// The shortest run-on piece, in words.
const MIN_RUN_ON_WORDS = 3;

function bare(word: string): string {
  return word.replace(/^[^\p{L}\p{N}']+|[^\p{L}\p{N}']+$/gu, "")
    .toLowerCase();
}

// [text] (one clause, no punctuation to cut at) as readable pieces of at
// most [max] characters (#469): cut at word boundaries, before a word that
// opens a clause (a conjunction first, else a subject), never inside or
// right after a number, never leaving a piece that ends on a bare number
// or a word that needs the next. A run with no such place stays whole.
// Each piece is the user's exact words, a leading "and/then/so" left off.
export function runOnPieces(text: string, max: number): string[] {
  const words = collapse(text).split(" ");
  if ([...words.join(" ")].length <= max) return [];
  const canCut = (i: number) =>
    i >= MIN_RUN_ON_WORDS &&
    words.length - i >= MIN_RUN_ON_WORDS &&
    !isBareNumber(words[i - 1]) && !isBareNumber(words[i]) &&
    !DANGLING.has(bare(words[i - 1])) &&
    // "an hour and a half" is one amount.
    !(bare(words[i]) === "and" && /^(a|half)$/iu.test(words[i + 1] ?? "")) &&
    !/[/×x-]$/u.test(words[i - 1]);
  const strength = (i: number) =>
    RUN_ON_STRONG.has(bare(words[i]))
      ? 2
      : RUN_ON_WEAK.has(bare(words[i]))
      ? 1
      : 0;
  const pieces: string[] = [];
  let start = 0;
  while (start < words.length) {
    const rest = words.slice(start).join(" ");
    if ([...rest].length <= max) {
      pieces.push(rest);
      break;
    }
    // The last place within [max] — a strong one when it leaves a piece of
    // half the room, else any — else the first place past it.
    let best = -1;
    let bestStrong = -1;
    let first = -1;
    for (let i = start + MIN_RUN_ON_WORDS; i < words.length; i++) {
      if (!canCut(i) || strength(i) === 0) continue;
      const len = [...words.slice(start, i).join(" ")].length;
      if (len > max) {
        if (first < 0) first = i;
        break;
      }
      best = i;
      if (strength(i) === 2 && len >= max / 2) bestStrong = i;
    }
    const cut = bestStrong >= 0 ? bestStrong : best >= 0 ? best : first;
    if (cut < 0) {
      pieces.push(rest);
      break;
    }
    pieces.push(words.slice(start, cut).join(" "));
    start = cut;
  }
  return pieces
    .map((p) => p.replace(LEADING_FILLER, ""))
    .filter((p) =>
      p.split(" ").length >= MIN_RUN_ON_WORDS && !endsOnNumber(p) &&
      !DANGLING.has(bare(p.split(" ").at(-1)!))
    );
}

// A clause shown alone never opens on a connector (#469: "then from Riga
// to Istanbul" plays "from Riga to Istanbul"): still the user's words.
const CONNECTOR = /^(?:(?:and|then|so|because|which|и|а|потом|но)(?:\s+|$))+/iu;
export function withoutConnector(text: string): string {
  return text.replace(CONNECTOR, "").trim();
}

// A connector a clause can't stop on (#505: "…went up and").
const TRAILING_CONNECTOR =
  /(?:^|\s)(?:and|but|or|then|so|because|which|that|with|to|of|и|а|но|или|потом|что|чтобы|с|в|на)[,;:]?$/iu;

// A clause of a dictated run-on that opens on its subject ("we decided…",
// "it's really old…") reads as a sentence; one that opens on a verb
// ("found one of…") doesn't.
const SUBJECT_OPENER =
  /^(?:i|i'm|i've|we|we're|we've|you|he|she|it|it's|they|they're|that's|there|this|мы|я|ты|он|она|оно|они|это|там)(?=\s|$)/iu;

// A line that opens on a pronoun pointing back at something the film
// doesn't show ("He basically brought us there.", "They pulled like
// mad…", "Это было…") doesn't make sense alone (#562): a film that plays
// a line on its own prefers another sentence of the note. "It" and "we"
// stay: "It's so warm", "We swam" read alone.
const BACK_REFERENCE =
  /^(?:he|she|they|him|her|them|his|hers|their|theirs|this|that|these|those|there|он|она|оно|они|его|её|ее|их|ему|ей|им|это|этот|эта|эти|тот|та|те|там)(?![\p{L}\p{N}'’])/iu;

export function opensOnBackReference(text: string): boolean {
  return BACK_REFERENCE.test(text.trim().replace(/^[«"“'(]+/u, ""));
}

// [text] reads as a sentence on its own (#505): it opens a sentence of its
// note ([opens]), with a capital or with its subject, and stops neither on
// a bare number nor on a connector.
export function isCleanClause(text: string, opens: boolean): boolean {
  const t = text.trim();
  if (!t) return false;
  if (
    !opens && !/^[\p{Lu}\p{N}"«“'(]/u.test(t) &&
    !SUBJECT_OPENER.test(t.replace(/’/gu, "'"))
  ) return false;
  return !endsOnNumber(t) && !TRAILING_CONNECTOR.test(t);
}

// A measurement or a list's "Label: value" (#469: "Size: Measures
// approximately 60.90m × 70.50m"): facts from a page, not the user's
// impression — the lowest tier.
export function isMeasurement(text: string): boolean {
  const t = collapse(text).replace(/^[•·*–—\s-]+/u, "");
  // A list's label: one or two words ("Size:", "Weight:") — "UFC at the
  // bar: 3 rounds…" is a moment.
  if (/^\p{Lu}\p{L}*(?:\s\p{L}+)?:\s/u.test(t)) return true;
  // A size, an area, a weight or a count from a reference — never a
  // moment's quantity ("4,5 кг рёбер", "rode 12 km").
  return /×/u.test(t) ||
    /\d[\d.,]*\s?(?:sq\.?\s?(?:ft|m)|square\s(?:meters?|metres?|feet|km)|tons?|tonnes?|billion|million|тонн|млн|млрд|кв\.?\s?м)(?![\p{L}])/iu
      .test(t);
}

// Every excerpt [text] offers: its sentences, a long one cut into clauses,
// and a cut of its start or a clause that reads alone (#569).
export function excerptCandidates(text: string): string[] {
  const out: string[] = [];
  for (const sentence of sentencesOf(text)) {
    if ([...sentence].length <= MAX_EXCERPT_CHARS) {
      out.push(sentence);
    } else {
      for (const clause of clausesOf(sentence)) {
        if ([...clause].length <= MAX_EXCERPT_CHARS) out.push(clause);
      }
    }
    for (const cut of clauseCuts(sentence)) {
      if (!out.includes(cut)) out.push(cut);
    }
  }
  return out;
}

// Generic summaries (#398 R3): what a specific detail beats.
const GENERIC = [
  /\b(it )?was (so |really |very )?(fun|great|nice|cool|amazing)\b/iu,
  /\bhad (a )?(great |good )?(fun|time)\b/iu,
  /\b(everyone|we) (was|were|got) (so |very )?tired\b/iu,
  /\bwent (back )?home\b/iu,
  /\bwe (just )?sat\b/iu,
  /\b(good|nice|great) (day|night|time)\b/iu,
  /было (очень |так |супер )?(весело|классно|круто|здорово|хорошо)/iu,
  /все (очень )?устали/iu,
  /пошли (домой|спать)/iu,
  /(^|\s)сидели(\s|$|[.,!])/iu,
  /(хороший|отличный) (день|вечер)/iu,
  /отлично провели/iu,
  // A morning's routine (#450: "Проснулись собрались с силами и
  // позавтракали" over Brussels' "отличное пиво и вкусная еда").
  /(^|[^а-яё])проснулись/iu,
  /собрались с силами/iu,
  /(^|[^а-яё])(по)?завтракали/iu,
  /\bwoke up\b/iu,
  /\b(had|ate) breakfast\b/iu,
];

const FOOD =
  /ribs|beer|burger|pizza|pasta|coffee|breakfast|brunch|dinner|lunch|wine|cocktail|fries|waffle|steak|ребр|рёбр|ребер|рёбер|пив|бургер|пицц|кофе|завтрак|обед|ужин|вин[оа]|коктейл|вафл|стейк|картош/iu;
const FIRSTS =
  /\b(first|never|finally)\b|впервые|перв(ый|ая|ое|ые|ый раз)|никогда|наконец/iu;
// Emotions, feelings and impressions (#433, #469: "It's just surreal like
// really beautiful."): what the film plays first.
const FEELINGS =
  /\b(best|surreal|breathtaking|beautiful|astonishing|stunning|gorgeous|magical|wonderful|unforgettable|lov(e|ed|ing)|incredible|craziest|unreal|felt|feel(ing)?|happ(y|iest)|cried|tears|laugh(ed|ing)?|heart|goosebumps|scared|nervous|proud|excited|missed|miss|wish|alive)\b|самый|самая|самое|лучш|обожа|невероят|охренен|безумн|счастлив|плакал|слёз|слез|смеял|смех|люблю|любим|сердц|мурашк|страшно|волнов|горд|восторг|кайф|чувств|скуча/iu;

// What a film's vibe is about (#433): the lines that match it come right
// after the feelings.
export type LineTheme = "night" | "romance" | "outdoors";
const THEMES: Record<LineTheme, RegExp> = {
  night:
    /\b(music|dj|bass|crowd|danc(e|ed|ing)|track|song|lights?|dawn|sunrise|night|club|stage|beat|rave|party|sang)\b|музык|диджей|бас|толп|танц|трек|песн|рассвет|ноч|клуб|сцен|вечеринк|пели/iu,
  romance:
    /\b(us|we|together|kiss(ed)?|hands?|our|two of us|date|wedding|ring|proposed)\b|вместе|поцел|рук|вдвоём|вдвоем|наш|мы с|свидани|свадьб|кольц/iu,
  outdoors:
    /\b(trail|hike|hiked|summit|peak|forest|river|lake|sea|route|km|climb(ed)?|wind|mountains?|valley|camp|road|miles)\b|троп|поход|верш|лес|рек|озер|мор[еяю]|маршрут|км|подъ[её]м|ветер|гор[аыу]|долин|лагер|дорог/iu,
};

// The line theme of a played film: Neon Night is about the night, Golden
// Vows about the two of you, Field Notes about the outdoors; else none.
export function lineThemeFor(film: string): LineTheme | null {
  switch (film) {
    case "neon_night":
      return "night";
    case "golden_vows":
      return "romance";
    case "field_notes":
      return "outdoors";
    default:
      return null;
  }
}

// The tiers of a line's score (#433): feelings > the vibe > details >
// generic summaries. Details add up to at most 7, so a feeling or a vibe
// line always outranks one that only has details.
const FEELING_SCORE = 8;
const THEME_SCORE = 5;
// What a line's details add up to, at most (#569 added a concrete
// subject's points under this cap, so the tiers hold).
const MAX_DETAILS = 7;

// How good a line [excerpt] is for the film (#398 R3, #433): feelings
// first, then lines about [theme], then details — numbers, names and
// places, food, firsts, a good length; − generic summaries, a fragment.
export function excerptScore(
  excerpt: string,
  theme: LineTheme | null = null,
): number {
  const text = collapse(excerpt);
  const length = [...text].length;
  // The details, at most MAX_DETAILS together.
  let details = 0;
  if (/\d/u.test(text)) details += 2;
  // Names and places: a capitalised word that doesn't start the sentence.
  const names =
    text.split(" ").slice(1).filter((w) => /^[A-ZА-ЯЁ][a-zа-яё]/u.test(w))
      .length;
  details += Math.min(names, 2);
  if (FOOD.test(text)) details += 1;
  if (FIRSTS.test(text)) details += 1;
  // A person, a place or an activity (#569: "My friends invited me to
  // their house"), a meal too; a name already counts above.
  if (FOOD.test(text) || CONCRETE.test(text)) details += CONCRETE_SCORE;
  if (length >= 30 && length <= MAX_EXCERPT_CHARS) details += 1;
  let score = Math.min(details, MAX_DETAILS);
  if (FEELINGS.test(text)) score += FEELING_SCORE;
  else if (text.includes("!")) score += 1;
  if (theme && THEMES[theme].test(text)) score += THEME_SCORE;
  if (length < 15) score -= 1;
  // Generic summaries go last, whatever else they have.
  if (GENERIC.some((g) => g.test(text))) score -= FEELING_SCORE + THEME_SCORE;
  return score;
}

// A specific excerpt clears this; a generic one never does.
export const SPECIFIC_SCORE = 2;

export function isGeneric(excerpt: string): boolean {
  return GENERIC.some((g) => g.test(collapse(excerpt)));
}

// Drug references and profanity (#398 R6): never chosen for a headline,
// the note scene, the finale or a code-picked excerpt. The user's own
// captions and notes elsewhere stay as written.
// Drug references alone (#450): never a line code picks from a note —
// a card line or a moment's line — nor anything [SENSITIVE] keeps out.
const DRUGS = [
  /\b(mdma|molly|ecstasy|cocaine|ketamine|lsd|weed|stoned|drugs?)\b/iu,
  /\b(spliff|high af)\b/iu,
  // Word starts only: \b knows no Cyrillic, and "бля" hides in "корабля".
  /(^|[^а-яё])(мдма|экстази|кокаин|кетамин|наркот|упорот|обдолб)/iu,
  // Cannabis slang (#450: "косячок"); "накосячили" (messed up) is not.
  /(^|[^а-яё])(косяч(ок|ка|ку|ком|ки|ков)|косяк[аиу]?(?![а-яё])|марихуан|гашиш|ганджубас|дуднул|пыхнул|накурил)/iu,
  // Pills (#454: "бомбочки"). A coded or ambiguous line ("…или это М?")
  // is not a drug reference: a lone letter never is.
  /(^|[^а-яё])(бомбочк)/iu,
];

const SENSITIVE = [
  ...DRUGS,
  /\b(fuck\w*|shit(s|ty|ting|ted)?|bitch\w*|cunt)\b/iu,
  /(^|[^а-яё])(бля|хуй|хуё|хуе|пизд|ёб|еба[тлн]|ебу|сука|нахуй|залуп|мудак)/iu,
  // With a prefix (#448: "охуенный").
  /(^|[^а-яё])(о|от|на|по|за|при|до)ху[йеёя]/iu,
];

export function isDrugReference(text: string): boolean {
  return DRUGS.some((s) => s.test(text));
}

export function isSensitive(text: string): boolean {
  return SENSITIVE.some((s) => s.test(text));
}

export interface PickedLine {
  note_id: string;
  text: string;
  score: number;
}

// The best lines of [notes] (#419), given in time order: their specific
// candidates (score ≥ SPECIFIC_SCORE, nothing sensitive, at most
// [maxChars]), the [max] highest-scoring, then back in the notes' order —
// so a page reads like the note did. Never a line twice. Empty when the
// notes have nothing specific: the film shows the note as before.
export function bestLines(
  notes: readonly { id: string; content: string }[],
  max: number,
  maxChars = MAX_EXCERPT_CHARS,
  theme: LineTheme | null = null,
): PickedLine[] {
  const seen = new Set<string>();
  const candidates: (PickedLine & { at: number })[] = [];
  for (const note of notes) {
    for (const text of excerptCandidates(note.content)) {
      if (seen.has(text) || isSensitive(text) || isWeakLine(text)) continue;
      if ([...text].length > maxChars) continue;
      const score = excerptScore(text, theme);
      if (score < SPECIFIC_SCORE) continue;
      seen.add(text);
      candidates.push({ note_id: note.id, text, score, at: candidates.length });
    }
  }
  return candidates
    .sort((a, b) => b.score - a.score || a.at - b.at)
    .slice(0, max)
    .sort((a, b) => a.at - b.at)
    .map(({ at: _at, ...line }) => line);
}

// ── Line quality before any candidate list (#569) ──────────────────────
// What a film never offers as a line of a note, in every template: a
// stutter, praise with nothing in it, a scrap of a few words. And what it
// offers in their place: a long sentence's start, cut at a clause.

// The word as it reads, apostrophes made straight ("It’s" = "it's").
function plain(word: string): string {
  return bare(word.replace(/’/gu, "'"));
}

// The same word twice in a row ("It's it's really nice.", "the the"): a
// dictation's stutter, never a line.
export function hasWordRepeat(text: string): boolean {
  const words = text.split(/\s+/u).map(plain).filter((w) => w.length > 0);
  return words.some((w, i) => i > 0 && w === words[i - 1]);
}

// Generic praise: a line that is nothing but one of these about "it",
// "this", "that" or "you" ("It's really nice.", "you look nice",
// "Amazing!", "Это было очень красиво").
const PRAISE = new Set([
  "nice",
  "amazing",
  "great",
  "cool",
  "good",
  "beautiful",
  "awesome",
  "lovely",
  "fun",
  "incredible",
  "astonishing",
  "wonderful",
  "perfect",
  "crazy",
  "insane",
  "gorgeous",
  "stunning",
  "fantastic",
  "fabulous",
  "magical",
  "breathtaking",
  "unreal",
  "epic",
  "wow",
  "красиво",
  "круто",
  "классно",
  "здорово",
  "офигенно",
  "супер",
  "прикольно",
  "кайф",
  "шикарно",
  "восхитительно",
  "невероятно",
  "прекрасно",
  "чудесно",
  "отлично",
  "хорошо",
  "клёво",
  "клево",
  "потрясающе",
  "обалденно",
  "нереально",
  "волшебно",
]);
// The words such a line is padded with: a pronoun, a linking verb, an
// intensifier.
const PRAISE_FILLER = new Set([
  "it",
  "it's",
  "its",
  "this",
  "this's",
  "that",
  "that's",
  "is",
  "was",
  "were",
  "are",
  "be",
  "been",
  "really",
  "so",
  "very",
  "just",
  "absolutely",
  "totally",
  "truly",
  "quite",
  "pretty",
  "super",
  "you",
  "you're",
  "look",
  "looks",
  "looked",
  "seems",
  "seemed",
  "oh",
  "such",
  "a",
  "an",
  "the",
  "all",
  "too",
  "and",
  "everything",
  "это",
  "было",
  "был",
  "была",
  "были",
  "очень",
  "так",
  "просто",
  "прям",
  "прямо",
  "ты",
  "выглядишь",
  "же",
  "ну",
  "вообще",
  "всё",
  "все",
  "тут",
  "здесь",
  "и",
]);

export function isEmptyPraise(text: string): boolean {
  const words = text.split(/\s+/u).map(plain).filter((w) => w.length > 0);
  return words.some((w) => PRAISE.has(w)) &&
    words.every((w) => PRAISE.has(w) || PRAISE_FILLER.has(w));
}

// Words a sentence often starts with: capitalised there, but no name.
const STARTERS = new Set([
  ...PRAISE_FILLER,
  ...PRAISE,
  "i",
  "i'm",
  "i've",
  "i'd",
  "i'll",
  "we",
  "we're",
  "we've",
  "he",
  "she",
  "they",
  "there",
  "here",
  "my",
  "our",
  "your",
  "his",
  "her",
  "their",
  "then",
  "but",
  "or",
  "now",
  "today",
  "tonight",
  "yesterday",
  "finally",
  "first",
  "best",
  "what",
  "how",
  "why",
  "when",
  "where",
  "no",
  "yes",
  "ok",
  "okay",
  "lol",
  "haha",
  "omg",
  "day",
  "night",
  "morning",
  "evening",
  "мы",
  "я",
  "он",
  "она",
  "они",
  "там",
  "потом",
  "сегодня",
  "вчера",
  "наконец",
  "день",
  "ночь",
  "утро",
  "вечер",
]);

// [text] names someone or somewhere: a capitalised word past its first
// ("…with Ahmed", "Wadi Shab"), an acronym ("AMF"), or a first word that
// is capitalised and no common sentence opener ("Habibi in da house",
// "Muscat at night"). "I" is no name.
export function hasProperNoun(text: string): boolean {
  const words = text.trim().replace(/^[«"“'(]+/u, "").split(/\s+/u);
  return words.some((raw, i) => {
    const w = raw.replace(/^[^\p{L}]+|[^\p{L}'’]+$/gu, "");
    if (!/^\p{Lu}/u.test(w) || /^I(?:['’]\w+)?$/u.test(w)) return false;
    if (/^\p{Lu}{2,}$/u.test(w)) return true;
    if (i > 0) return true;
    // A verb opens a sentence, a name doesn't ("Swimming…", "Съели…").
    return !STARTERS.has(plain(w)) && !/(?:ing|ed)$/iu.test(w) &&
      !/\p{Script=Cyrillic}(?:ли|ла|ло|ть|ться|ем|ём|ют|ят|ся|сь)$/iu.test(w);
  });
}

// A line needs this many words, unless it names someone or somewhere.
export const MIN_LINE_WORDS = 4;

export function isTooShort(text: string): boolean {
  return text.trim().split(/\s+/u).length < MIN_LINE_WORDS &&
    !hasProperNoun(text);
}

// A line no film offers (#569): a stutter, empty praise, or a scrap.
export function isWeakLine(text: string): boolean {
  return hasWordRepeat(text) || isEmptyPraise(text) || isTooShort(text);
}

// The longest a cut of a long sentence may be: a Sunkissed page's only
// line (sunkissed.json soleLineChars).
export const CLAUSE_CUT_CHARS = 56;

// Words a cut opens a clause before (a spoken comma), and the subjects a
// dictated sentence restarts on ("…of course I've never seen…").
const CUT_BEFORE = new Set([
  "and",
  "where",
  "because",
  "but",
  "when",
  "which",
  "и",
  "где",
  "потому",
  "но",
  "когда",
]);
// (Not "we": "a place we would never go" is the same clause; Russian
// opens such a clause with "который", so "мы" restarts.)
const RESTART = new Set([
  "i",
  "i've",
  "i'm",
  "i'd",
  "я",
  "мы",
]);
// Words a cut never ends on: one that needs the next, a pronoun whose
// verb is cut off, a filler.
const NO_CUT_END = new Set([
  ...DANGLING,
  "they",
  "them",
  "he",
  "she",
  "we",
  "i",
  "you",
  "it",
  "it's",
  "their",
  "his",
  "her",
  "its",
  "where",
  "when",
  "which",
  "because",
  "but",
  "course",
  "like",
  "basically",
  "just",
  "really",
  "very",
  "well",
  "actually",
  "literally",
  "um",
  "uh",
  "как",
  "что",
  "где",
  "они",
  "мы",
  "я",
  "он",
  "она",
  "их",
]);

function cutEndsWell(words: readonly string[]): boolean {
  if (words.length < MIN_LINE_WORDS) return false;
  const text = words.join(" ").replace(/[,;:]$/u, "");
  // The sentence's own end ("…anything like that.") ends a thought.
  if (/[.!?…]["»)]?$/u.test(text)) return true;
  return !endsMidThought(text);
}

// A piece cut from a sentence that stops before its thought does (#569):
// on a word that needs the next, a pronoun whose verb is cut off ("…where
// them they"), a filler ("of course"), a bare number or a connector. A
// piece that ends its sentence never does.
export function endsMidThought(text: string): boolean {
  const t = collapse(text).replace(/[,;:]$/u, "");
  if (!t || /[.!?…]["»)]?$/u.test(t)) return false;
  const words = t.split(" ");
  return NO_CUT_END.has(plain(words[words.length - 1])) || endsOnNumber(t) ||
    TRAILING_CONNECTOR.test(t);
}

// A start that only sets the time or place of what follows.
const OPENS_SUBORDINATE =
  /^(?:after|before|when|while|if|since|as|once|until|during|in|at|on|from|to|with|by|after|после|перед|когда|пока|если|в|на|из|с|до)$/iu;

// The clause cuts of a long [sentence] (over [max] characters; #569), the
// user's exact words: its start up to the last clause boundary that keeps
// it within [max] — after a comma or semicolon, or before "and", "where",
// "because", "but", "when", "which" or a subject the sentence restarts on
// — and each later clause that opens on its subject ("I've never seen
// anything like that."), as long as it fits. A cut ends on a word that
// ends a thought (never "their", "of course", a bare number) and has 4
// words at least.
export function clauseCuts(
  sentence: string,
  max = CLAUSE_CUT_CHARS,
): string[] {
  const words = collapse(sentence).split(" ");
  if ([...words.join(" ")].length <= max) return [];
  const bounds: number[] = [];
  for (let i = 1; i < words.length; i++) {
    const w = plain(words[i]);
    // "an hour and a half" is one amount.
    if (w === "and" && /^(a|half)$/iu.test(words[i + 1] ?? "")) continue;
    if (
      /[,;]$/u.test(words[i - 1]) || CUT_BEFORE.has(w) ||
      (i >= 3 && RESTART.has(w))
    ) {
      if (!isBareNumber(words[i - 1]) && !isBareNumber(words[i])) {
        bounds.push(i);
      }
    }
  }
  const fits = (from: number, to: number) =>
    [...words.slice(from, to).join(" ").replace(/[,;:]$/u, "")].length <= max;
  const text = (from: number, to: number) =>
    words.slice(from, to).join(" ").replace(/[,;:]$/u, "");
  const out: string[] = [];
  // The sentence's start, cut at its last boundary that fits; never a
  // start that is only a time or a place ("After Sultan Kabul mosque").
  const subordinate = OPENS_SUBORDINATE.test(words[0]);
  for (let k = bounds.length - 1; k >= 0 && !subordinate; k--) {
    const to = bounds[k];
    if (fits(0, to) && cutEndsWell(words.slice(0, to))) {
      out.push(text(0, to));
      break;
    }
  }
  // A later clause that reads alone: it opens on its subject.
  const ends = [...bounds, words.length];
  for (const from of bounds) {
    const opener = plain(words[from]);
    if (!RESTART.has(opener) && !SUBJECT_OPENER.test(opener)) continue;
    for (let e = ends.length - 1; e >= 0; e--) {
      const to = ends[e];
      if (to <= from) break;
      if (fits(from, to) && cutEndsWell(words.slice(from, to))) {
        const t = text(from, to);
        if (!out.includes(t)) out.push(t);
        break;
      }
    }
  }
  return out;
}

// A concrete subject (#569): a person, a place or an activity. A line
// about one ranks above one about nothing in particular.
const CONCRETE =
  /\b(friends?|mom|mum|mother|dad|father|parents|family|wife|husband|brother|sister|kids?|son|daughter|guide|driver|host|locals?|people|guys|grandma|grandpa|uncle|aunt|house|home|village|town|city|beach|sea|ocean|desert|dunes?|mosque|souk|market|fort|castle|palace|museum|restaurant|caf[eé]|hotel|camp|wadi|canyon|mountains?|island|pool|river|lake|garden|harbou?r|port|street|boat|car|swam|swim(?:ming)?|hiked?|hiking|drove|driving|dove|diving|snorkel\w*|kayak\w*|climb\w*|danc\w+|cook\w*|invited|visited|explored|rode|walked|sailed|surfed|camped|tasted|played)\b|друз|мам[аыуе]|пап[аыуе]|семь|жен[аыуе]|муж|брат|сестр|дет[иья]|гид|водител|местн|люд[иья]|дом[аеу]?(?![а-яё])|деревн|город|пляж|пустын|мечет|рын[ок]|крепост|замок|музе|ресторан|кафе|отел|гостиниц|остров|бассейн|сад(?![а-яё])|улиц|лодк|машин|купал|плавал|нырял|гуляли|поехали|ходили|готовил|танцев|пригласил|катал|поднял/iu;

export const CONCRETE_SCORE = 1;

export function hasConcreteSubject(text: string): boolean {
  return CONCRETE.test(text);
}
