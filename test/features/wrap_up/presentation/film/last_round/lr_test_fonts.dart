import 'package:flutter/services.dart';

/// The film's bundled fonts; widget tests otherwise render text in Ahem.
Future<void> loadLastRoundFonts() async {
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    return loader.load();
  }

  await Future.wait([
    load('PermanentMarker', ['PermanentMarker-Regular.ttf']),
    load('Caveat', ['Caveat[wght].ttf']),
    load('Yellowtail', ['Yellowtail-Regular.ttf']),
    load('MarckScript', ['MarckScript-Regular.ttf']),
    load('JetBrainsMono', ['JetBrainsMono[wght].ttf']),
    load('BigShouldersDisplay', ['BigShouldersDisplay[wght].ttf']),
  ]);
}
