import 'package:flutter/services.dart';

/// First Snow's bundled fonts (#508); widget tests otherwise render text
/// in Ahem.
Future<void> loadFirstSnowFonts() async {
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f'));
    }
    return loader.load();
  }

  await Future.wait([
    load('FSHand', ['FirstSnowHand-Pangolin-400.ttf']),
    load('FSMarker', ['FirstSnowMarker-Caveat-600.ttf']),
    load('FSSerif', [
      'FirstSnowSerif-CormorantGaramond-500.ttf',
      'FirstSnowSerif-CormorantGaramond-500-Italic.ttf',
    ]),
    load('FSCaps', ['FirstSnowCaps-CormorantSC-500.ttf']),
    load('FSMono', ['FirstSnowMono-PTMono-400.ttf']),
  ]);
}
