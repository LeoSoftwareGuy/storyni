import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/expense/domain/entities/expense_amount_input.dart';

String type(String keys, {String from = ''}) {
  var text = from;
  for (final key in keys.split(' ')) {
    text = ExpenseAmountInput.press(text, key);
  }
  return text;
}

void main() {
  group('press — the keypad rules (#516)', () {
    test('digits append', () {
      expect(type('2 4'), '24');
    });

    test('a leading 0 is replaced', () {
      expect(type('0 5'), '5');
      expect(type('0 0 0'), '0');
    });

    test('0. is kept, and its decimals follow', () {
      expect(type('0 . 5'), '0.5');
    });

    test('. on an empty amount gives 0.', () {
      expect(type('.'), '0.');
    });

    test('. is accepted once', () {
      expect(type('2 . 5 .'), '2.5');
      expect(type('2 . .'), '2.');
    });

    test('at most 5 integer digits; extra presses change nothing', () {
      expect(type('1 2 3 4 5 6'), '12345');
      expect(ExpenseAmountInput.press('12345', '6'), '12345');
    });

    test('at most 2 decimals; extra presses change nothing', () {
      expect(type('1 . 2 3 4'), '1.23');
      expect(ExpenseAmountInput.press('1.23', '4'), '1.23');
    });

    test('five integer digits still take decimals', () {
      expect(type('9 9 9 9 9 . 9 9'), '99999.99');
    });

    test('del drops one character, and does nothing when empty', () {
      expect(type('2 4 . 5 del'), '24.');
      expect(type('2 4 . 5 del del'), '24');
      expect(ExpenseAmountInput.press('', 'del'), '');
    });
  });

  group('fromTyped — hardware keyboard, paste, screen reader', () {
    test('a decimal comma counts as a point', () {
      expect(ExpenseAmountInput.fromTyped('12,50'), '12.50');
    });

    test('other characters are ignored and the rules still apply', () {
      expect(ExpenseAmountInput.fromTyped('€ 1 234.567'), '1234.56');
      expect(ExpenseAmountInput.fromTyped('abc'), '');
      expect(ExpenseAmountInput.fromTyped('1234567'), '12345');
    });
  });

  group('cents', () {
    test('parses without a double', () {
      expect(ExpenseAmountInput.cents(''), 0);
      expect(ExpenseAmountInput.cents('.'), 0);
      expect(ExpenseAmountInput.cents('0.'), 0);
      expect(ExpenseAmountInput.cents('24'), 2400);
      expect(ExpenseAmountInput.cents('24.'), 2400);
      expect(ExpenseAmountInput.cents('24.5'), 2450);
      expect(ExpenseAmountInput.cents('24.50'), 2450);
      expect(ExpenseAmountInput.cents('0.07'), 7);
      expect(ExpenseAmountInput.cents('99999.99'), ExpenseAmountInput.maxCents);
    });

    test('textOf round-trips for the editor', () {
      expect(ExpenseAmountInput.textOf(1800), '18');
      expect(ExpenseAmountInput.textOf(650), '6.50');
      expect(ExpenseAmountInput.textOf(7), '0.07');
      expect(ExpenseAmountInput.cents(ExpenseAmountInput.textOf(1234)), 1234);
    });

    test('centsOfAmount rounds a stored decimal', () {
      expect(ExpenseAmountInput.centsOfAmount(0.07), 7);
      expect(ExpenseAmountInput.centsOfAmount(1.1), 110);
      expect(ExpenseAmountInput.centsOfAmount(19.99), 1999);
    });
  });
}
