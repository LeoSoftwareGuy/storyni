import 'package:flutter/services.dart';

/// Field Notes' bundled fonts (#494); widget tests otherwise render text
/// in Ahem.
Future<void> loadFieldNotesFonts() async {
  Future<void> load(String family, String file) => (FontLoader(
    family,
  )..addFont(rootBundle.load('assets/fonts/$file'))).load();

  await Future.wait([
    load('FNHand', 'FieldHand-Caveat-500.ttf'),
    load('FNHandBold', 'FieldHand-Caveat-700.ttf'),
    load('FNPencil', 'FieldPencil-Neucha-400.ttf'),
    load('FNLabel', 'FieldLabel-PlexMono-500.ttf'),
    load('FNStamp', 'FieldStamp-Oswald-600.ttf'),
  ]);
}
