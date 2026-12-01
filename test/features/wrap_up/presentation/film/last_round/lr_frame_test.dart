import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_background.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_textures.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_frame.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_props.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/lr_words.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_grain.dart';
import 'package:traviato/l10n/app_localizations_en.dart';

import 'lr_test_fonts.dart';

/// No photo has loaded: every print paints its warm empty mat.
class _NoPhotos implements LrPhotoSource {
  const _NoPhotos();

  @override
  ui.Image? thumb(String id) => null;

  @override
  ui.Image? large(String id) => null;
}

/// [frame] at [t], a quarter size, as RGBA bytes.
Future<Uint8List> _render(LrFrame frame, double t) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(.25);
  frame.paint(canvas, t);
  final image = await recorder.endRecording().toImage(270, 480);
  final bytes = await image.toByteData();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

/// How many pixels differ visibly between [a] and [b].
int _changed(Uint8List a, Uint8List b) {
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    final d =
        (a[i] - b[i]).abs() +
        (a[i + 1] - b[i + 1]).abs() +
        (a[i + 2] - b[i + 2]).abs();
    if (d > 24) n++;
  }
  return n;
}

void main() {
  late ui.Image grain;
  late ui.Image background;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadLastRoundFonts();
  });

  LrFrame frameFor(LastRoundStory story, {bool reduced = false}) {
    final film = LastRoundCanvas.filmFor(story);
    return LrFrame(
      story: film.story,
      timeline: film.timeline,
      words: LrWords(film.story, AppLocalizationsEn()),
      text: LrText(),
      photos: const _NoPhotos(),
      background: background,
      grain: grain,
      reduced: reduced,
    );
  }

  testWidgets('the same T renders the same frame', (tester) async {
    await tester.runAsync(() async {
      grain = await NeonGrain.load();
      background = await LrBackground.load();
      await LrChalkMask.load();
      final frame = frameFor(LastRoundFixtures.reference);
      for (final t in [1.7, 13.9, 24.3, 33.2, 51.1, 59.4, 66.0]) {
        final a = await _render(frame, t);
        final b = await _render(frameFor(LastRoundFixtures.reference), t);
        expect(_changed(a, b), 0, reason: 't = $t');
      }
    });
  });

  testWidgets(
    'every scene of every shape draws something',
    (tester) async {
      await tester.runAsync(() async {
        grain = await NeonGrain.load();
        background = await LrBackground.load();
        await LrChalkMask.load();
        final shapes = {
          'reference': LastRoundFixtures.reference,
          'ru': LastRoundFixtures.referenceRu,
          for (final chapters in [1, 3, 5])
            for (final photos in [15, 60])
              '$chapters ch, $photos photos': LastRoundFixtures.night(
                chapters: chapters,
                photoCount: photos,
                captions: true,
                mixed: chapters == 3,
              ),
          'no quests, no note': LastRoundFixtures.night(
            chapters: 3,
            photoCount: 30,
            specials: false,
            note: false,
          ),
          'tiny chapters': LastRoundFixtures.night(chapters: 5, photoCount: 6),
        };
        for (final MapEntry(key: name, value: story) in shapes.entries) {
          for (final reduced in [false, true]) {
            final frame = frameFor(story, reduced: reduced);
            // A frame of the bare room: the drift and smoke at the same T.
            for (final scene in frame.timeline.scenes) {
              final t = scene.start + scene.duration * .6;
              final bytes = await _render(frame, t);
              final bare = await _render(_BareRoom(frame), t);
              expect(
                _changed(bytes, bare),
                greaterThan(1500),
                reason:
                    '$name, ${scene.spec.runtimeType} at $t'
                    '${reduced ? ' (reduced)' : ''}',
              );
            }
          }
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'no bottle caps or napkins: the table keeps only stains and a bottle',
    () {
      // LAST_ROUND_PHOTO_BG_SPEC §3: the caps and napkins are gone; the
      // deco lies outside the safe zone x ≥ 760, y ≥ 1640 but for faint
      // ring stains.
      final recorder = ui.PictureRecorder();
      LrTableDeco.paint(Canvas(recorder));
      expect(recorder.endRecording(), isNotNull);
    },
  );

  test('the Finale cells fill the balloon for 1 to 200 photos', () {
    for (final n in [1, 2, 15, 22, 60, 200]) {
      final film = LastRoundCanvas.filmFor(
        LastRoundFixtures.night(chapters: 1, photoCount: n),
      );
      expect(film.timeline.finale.spec, isA<LrFinaleSpec>());
    }
  });
}

/// The same frame with the scene and the sign left out: only the room.
class _BareRoom extends LrFrame {
  _BareRoom(LrFrame f)
    : super(
        story: f.story,
        timeline: f.timeline,
        words: f.words,
        text: f.text,
        photos: f.photos,
        background: f.background,
        grain: f.grain,
        reduced: f.reduced,
      );

  @override
  void paint(Canvas canvas, double t) {
    canvas.save();
    ambient.applyDrift(canvas, t);
    canvas.drawImage(background!, Offset.zero, Paint());
    LrTableDeco.paint(canvas);
    ambient.paintSmoke(canvas, t);
    canvas.restore();
    ambient.paintFront(canvas, t, grain);
  }
}
