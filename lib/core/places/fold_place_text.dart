/// Folds a place name for matching (#487): lower case, Latin diacritics
/// off ("Zürich" → "zurich"), ё → е, punctuation and dashes to single
/// spaces ("Saint-Petersburg" → "saint petersburg").
String foldPlaceText(String text) {
  final out = StringBuffer();
  var lastWasSpace = true;
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final folded = _diacritics[char] ?? char;
    if (_isSeparator(rune)) {
      if (!lastWasSpace) out.write(' ');
      lastWasSpace = true;
    } else {
      out.write(folded);
      lastWasSpace = false;
    }
  }
  return out.toString().trimRight();
}

bool _isSeparator(int rune) =>
    rune == 0x20 || // space
    rune == 0x09 ||
    rune == 0x2D || // -
    rune == 0x2010 ||
    rune == 0x2013 ||
    rune == 0x2014 ||
    rune == 0x2E || // .
    rune == 0x27 || // '
    rune == 0x2019 ||
    rune == 0x60 ||
    rune == 0x28 ||
    rune == 0x29 ||
    rune == 0x2F || // /
    rune == 0xA0;

const _diacritics = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', //
  'ă': 'a', 'ą': 'a', 'æ': 'ae', 'ç': 'c', 'ć': 'c', 'č': 'c', 'ĉ': 'c', //
  'ċ': 'c', 'ď': 'd', 'đ': 'd', 'ð': 'd', 'è': 'e', 'é': 'e', 'ê': 'e', //
  'ë': 'e', 'ē': 'e', 'ė': 'e', 'ę': 'e', 'ě': 'e', 'ğ': 'g', 'ģ': 'g', //
  'ġ': 'g', 'ħ': 'h', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', //
  'į': 'i', 'ı': 'i', 'ķ': 'k', 'ĺ': 'l', 'ļ': 'l', 'ľ': 'l', 'ł': 'l', //
  'ñ': 'n', 'ń': 'n', 'ņ': 'n', 'ň': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', //
  'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o', 'ő': 'o', 'œ': 'oe', 'ŕ': 'r', //
  'ř': 'r', 'ś': 's', 'š': 's', 'ş': 's', 'ș': 's', 'ß': 'ss', 'ť': 't', //
  'ţ': 't', 'ț': 't', 'þ': 'th', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', //
  'ū': 'u', 'ů': 'u', 'ű': 'u', 'ų': 'u', 'ý': 'y', 'ÿ': 'y', 'ź': 'z', //
  'ż': 'z', 'ž': 'z', 'ё': 'е',
};
