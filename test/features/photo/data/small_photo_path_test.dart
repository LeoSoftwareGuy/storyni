import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/photo/data/small_photo_path.dart';

void main() {
  // The same cases as generate_wrap_up/photo_analysis.test.ts.
  test('sits next to the photo, always a .small.jpg', () {
    expect(smallPhotoPath('u/t/a.jpg'), 'u/t/a.small.jpg');
    expect(smallPhotoPath('u/t/a.heic'), 'u/t/a.small.jpg');
    expect(smallPhotoPath('u/t.x/a'), 'u/t.x/a.small.jpg');
  });
}
