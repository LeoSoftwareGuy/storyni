import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_cover_image.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_polaroid.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_canvas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final photo = MemoryImage(Uint8List.fromList(const [1]));

  test('a page photo covers the hero at its largest (#637)', () {
    final hero = SkyPolaroidFrame.hero.photo.size;
    expect(hero, const Size(700, 695));
    // The entry pop (×1.12) and the Ken Burns (×1.04) together.
    expect(SkyPhotoSizes.pageBox.width, greaterThanOrEqualTo(700 * 1.12));
    expect(SkyPhotoSizes.pageBox.width, closeTo(700 * 1.12 * 1.04, 1e-9));
    expect(SkyPhotoSizes.pageBox.height, closeTo(695 * 1.12 * 1.04, 1e-9));
  });

  test('page photos decode at the export or the screen, the larger', () {
    // Export: 1 pixel a design unit.
    final export = SkyPhotoSizes.page(photo, 1)! as FilmCoverImage;
    expect(export.box.at(1), const Size(816, 810));
    // Leo's 1320 px screen: 1080 design units fitted in, ×1.22.
    final phone = SkyPhotoSizes.page(photo, 1320 / 1080)! as FilmCoverImage;
    expect(phone.box.at(1), const Size(997, 990));
  });

  test('mosaic tiles decode to cover their tile', () {
    final tile = SkyPhotoSizes.tile(photo, 1320 / 1080)! as FilmCoverImage;
    expect(tile.box.at(1), const Size(66, 66));
  });

  test('no photo, nothing to decode', () {
    expect(SkyPhotoSizes.page(null, 1), isNull);
    expect(SkyPhotoSizes.tile(null, 1), isNull);
  });

  test('the pixel scale is never under the export\'s', () {
    expect(
      FilmCoverImage.pixelScale(designWidth: 1080, designHeight: 1920),
      greaterThanOrEqualTo(1),
    );
  });
}
