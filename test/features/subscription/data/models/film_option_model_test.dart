import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/subscription/data/film_pass_links.dart';
import 'package:traviato/features/subscription/data/models/film_option_model.dart';
import 'package:traviato/features/subscription/data/models/film_plan_model.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';

void main() {
  test('a package maps to its option by package id, else product id', () {
    expect(
      FilmOptionModel.kindOf(
        packageIdentifier: 'film_pass_1',
        productIdentifier: 'x',
      ),
      FilmOptionKind.filmPass,
    );
    expect(
      FilmOptionModel.kindOf(
        packageIdentifier: 'custom',
        productIdentifier: 'storyni_film_pass_3',
      ),
      FilmOptionKind.threePasses,
    );
    expect(
      FilmOptionModel.kindOf(
        packageIdentifier: r'$rc_annual',
        productIdentifier: 'storyni_pro_yearly',
      ),
      FilmOptionKind.pro,
    );
    // The old monthly Pro isn't sold here.
    expect(
      FilmOptionModel.kindOf(
        packageIdentifier: r'$rc_monthly',
        productIdentifier: 'traviato_pro_monthly',
      ),
      isNull,
    );
  });

  test('film_plan parses, a bad answer reads as nothing', () {
    final plan = FilmPlanModel.fromJson({
      'passes': 2,
      'pro_active': true,
      'pro_expires_at': '2027-12-20T00:00:00Z',
      'first_film_used': true,
    });
    expect(plan.passes, 2);
    expect(plan.isProActive, isTrue);
    expect(plan.proExpiresAt, DateTime.utc(2027, 12, 20));
    expect(plan.firstFilmUsed, isTrue);
    expect(FilmPlanModel.fromJson(null).passes, 0);
  });

  test('links: Terms defaults to Apple EULA, Privacy only once set', () {
    final none = FilmPassLinks.fromEnv(const {});
    expect(none.terms.toString(), FilmPassLinks.appleStandardEula);
    expect(none.privacy, isNull);
    final set = FilmPassLinks.fromEnv(const {
      'PRIVACY_POLICY_URL': 'https://storyni.app/privacy',
    });
    expect(set.privacy.toString(), 'https://storyni.app/privacy');
  });
}
