/// The rules of the Add expense keypad (#516, `ADD_EXPENSE_SPEC.md` § 3).
///
/// The amount is a string while it is typed (so `24.5` can show a faint
/// trailing `0`) and **integer cents** once parsed — never a `double`.
abstract final class ExpenseAmountInput {
  /// The largest amount the sheet accepts: 99 999.99 (5 integer digits).
  static const maxCents = 9999999;

  static const _maxIntegerDigits = 5;
  static const _maxDecimals = 2;

  /// Key ids the keypad sends to [press].
  static const point = '.';
  static const delete = 'del';

  /// The amount [text] after [key] is pressed.
  ///
  /// A digit appends; a leading `0` is replaced (`0` → `5`) but `0.` is
  /// kept; `.` is accepted once (on an empty amount it gives `0.`); at most
  /// 5 integer digits and 2 decimals — an extra press returns [text]
  /// unchanged, so the caller can skip its haptic. `del` drops one
  /// character.
  static String press(String text, String key) {
    if (key == delete) {
      return text.isEmpty ? text : text.substring(0, text.length - 1);
    }
    if (key == point) {
      if (text.contains('.')) return text;
      return '${text.isEmpty ? '0' : text}.';
    }
    final dot = text.indexOf('.');
    if (dot != -1) {
      return text.length - dot - 1 >= _maxDecimals ? text : '$text$key';
    }
    if (text == '0') return key;
    if (text.length >= _maxIntegerDigits) return text;
    return '$text$key';
  }

  /// [raw] run through the same rules character by character — a hardware
  /// keyboard, a paste or a screen reader's `onSetText`. A decimal comma
  /// counts as a point; every other character is ignored.
  static String fromTyped(String raw) {
    var text = '';
    for (final rune in raw.runes) {
      final char = String.fromCharCode(rune);
      if (char == ',' || char == '.') {
        text = press(text, point);
      } else if (char.compareTo('0') >= 0 && char.compareTo('9') <= 0) {
        text = press(text, char);
      }
    }
    return text;
  }

  /// [text] as integer cents; 0 for an empty or lone-point amount.
  static int cents(String text) {
    if (text.isEmpty) return 0;
    final parts = text.split('.');
    final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    final fraction = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return whole * 100 + (int.tryParse(fraction.substring(0, 2)) ?? 0);
  }

  /// The typed form of [cents] for the editor: `18` for a whole amount,
  /// `6.50` otherwise.
  static String textOf(int cents) {
    final whole = cents ~/ 100;
    final fraction = cents % 100;
    return fraction == 0
        ? '$whole'
        : '$whole.${fraction.toString().padLeft(2, '0')}';
  }

  /// An amount stored as a decimal (`numeric(10,2)`), as integer cents.
  static int centsOfAmount(double amount) => (amount * 100).round();
}
