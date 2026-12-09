import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/widgets/cover_options.dart';
import 'package:traviato/features/trip/presentation/widgets/cover_thumbnail_strip.dart';
import 'package:traviato/features/trip/presentation/widgets/create/cover_grid.dart';

import '../../../../../helpers/localized_app.dart';

// A minimal valid 1x1 transparent PNG — Image.memory needs real image bytes.
final _onePixelPng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

Future<void> _pump(
  WidgetTester tester, {
  String? selectedCoverId,
  Uint8List? customCoverBytes,
  ValueChanged<String>? onSelect,
}) {
  setScreenSize(tester, width: 402, height: 874);
  return tester.pumpWidget(
    localizedApp(
      locale: const Locale('en'),
      home: Scaffold(
        body: CoverGrid(
          selectedCoverId: selectedCoverId,
          customCoverBytes: customCoverBytes,
          onSelect: onSelect ?? (_) {},
          onUploadCustom: (_) async {},
        ),
      ),
    ),
  );
}

bool _isSelected(WidgetTester tester, Key key) => tester
    .getSemantics(find.byKey(key))
    .flagsCollection
    .isSelected
    .toBoolOrNull()!;

void main() {
  group('CoverGrid (#529)', () {
    testWidgets('fills its space: three tiles a row, no words', (
      tester,
    ) async {
      await _pump(tester);
      final first = tester.getRect(find.byKey(const Key('cover-upload-tile')));
      final second = tester.getRect(
        find.byKey(Key('cover-thumbnail-${kCoverOptions[0].id}')),
      );
      expect(second.top, first.top);
      expect(first.width, greaterThan(110));
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('upload first, then every bundled cover', (tester) async {
      await _pump(tester);
      expect(find.byKey(const Key('cover-upload-tile')), findsOneWidget);
      for (final option in kCoverOptions) {
        await tester.scrollUntilVisible(
          find.byKey(Key('cover-thumbnail-${option.id}')),
          200,
        );
      }
    });

    testWidgets('tapping a cover calls onSelect with its id', (tester) async {
      String? picked;
      await _pump(tester, onSelect: (id) => picked = id);
      await tester.tap(find.byKey(const Key('cover-thumbnail-solo_getaway')));
      expect(picked, 'solo_getaway');
    });

    testWidgets('the chosen cover is marked selected', (tester) async {
      await _pump(tester, selectedCoverId: 'solo_getaway');
      expect(
        _isSelected(tester, const Key('cover-thumbnail-solo_getaway')),
        isTrue,
      );
      expect(_isSelected(tester, const Key('cover-thumbnail-hero')), isFalse);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('an uploaded photo shows in the upload tile and wins', (
      tester,
    ) async {
      await _pump(
        tester,
        selectedCoverId: 'solo_getaway',
        customCoverBytes: _onePixelPng,
      );
      expect(_isSelected(tester, const Key('cover-upload-tile')), isTrue);
      expect(
        _isSelected(tester, const Key('cover-thumbnail-solo_getaway')),
        isFalse,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('cover-upload-tile')),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the upload tile opens the camera / gallery sheet', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('cover-upload-tile')));
      await tester.pumpAndSettle();
      expect(find.text('Take a photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
    });
  });

  group('CoverThumbnailStrip', () {
    testWidgets('tapping a thumbnail calls onSelect with its id', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoverThumbnailStrip(
              selectedCoverId: null,
              onSelect: (id) => picked = id,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('cover-thumbnail-hero')));
      expect(picked, 'hero');
    });
  });
}
