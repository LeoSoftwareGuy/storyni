import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/subscription/data/models/film_access_model.dart';

void main() {
  test('reads film_access_for (#600)', () {
    final m = FilmAccessModel.fromJson({
      'access': 'full',
      'passes': 2,
      'pro_active': true,
    });
    expect(m.isFull, isTrue);
    expect(m.passes, 2);
    expect(m.hasPasses, isTrue);
    expect(m.isProActive, isTrue);
  });

  test('a negative balance (after a refund) has no passes', () {
    final m = FilmAccessModel.fromJson({'access': 'preview', 'passes': -1});
    expect(m.isFull, isFalse);
    expect(m.hasPasses, isFalse);
  });

  test('anything unexpected is a preview with no passes', () {
    final m = FilmAccessModel.fromJson('nonsense');
    expect(m.isFull, isFalse);
    expect(m.passes, 0);
    expect(m.isProActive, isFalse);
  });
}
