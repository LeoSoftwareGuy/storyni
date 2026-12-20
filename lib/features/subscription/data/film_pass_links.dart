/// The options sheet's footer links (#600, FILM_PASSES.md §5): Terms, and
/// the Privacy Policy, from `.env`. Terms defaults to Apple's standard EULA
/// (docs/film-passes-setup.md §5); Privacy is hidden until it's set.
class FilmPassLinks {
  const FilmPassLinks({required this.terms, this.privacy});

  factory FilmPassLinks.fromEnv(Map<String, String> env) {
    Uri? parse(String? v) =>
        v == null || v.trim().isEmpty ? null : Uri.tryParse(v.trim());
    return FilmPassLinks(
      terms: parse(env['TERMS_URL']) ?? Uri.parse(appleStandardEula),
      privacy: parse(env['PRIVACY_URL']),
    );
  }

  static const appleStandardEula =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

  /// The App Store's own subscriptions page (Pro's "Manage subscription").
  static final manageSubscriptions = Uri.parse(
    'https://apps.apple.com/account/subscriptions',
  );

  final Uri terms;
  final Uri? privacy;
}
