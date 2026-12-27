import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_effect_tier.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_motion.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_painter.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_canvas.dart';

import 'first_snow/fs_render_helper.dart';
import 'sunkissed/sk_examples.dart';
import 'sunkissed/sk_render_helper.dart';

const _gib = 1024 * 1024 * 1024;

/// What iPhones report as their RAM (`ProcessInfo.physicalMemory`).
const _iPhoneSE2 = 2914 * 1024 * 1024; // 3 GB
const _iPhone13 = 3794 * 1024 * 1024; // 4 GB
const _iPhone13Pro = 5662 * 1024 * 1024; // 6 GB
const _iPhone17ProMax = 11800 * 1024 * 1024; // 12 GB

Future<List<int>> _pixels(void Function(ui.Canvas canvas) paint) async {
  final rec = ui.PictureRecorder();
  paint(ui.Canvas(rec));
  final image = await rec.endRecording().toImage(540, 960);
  final bytes = await image.toByteData();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  tearDown(() => FilmEffectTier.debugPhysicalBytes = null);

  test('a save keeps 2 frames in flight under 6 GB, else 3 (#644)', () {
    expect(FilmEffectTier.exportInFlightFor(_iPhoneSE2), 2);
    expect(FilmEffectTier.exportInFlightFor(_iPhone13), 2);
    expect(FilmEffectTier.exportInFlightFor(_iPhone13Pro), 3);
    expect(FilmEffectTier.exportInFlightFor(_iPhone17ProMax), 3);
    expect(FilmEffectTier.exportInFlightFor(null), 3);
    FilmEffectTier.debugPhysicalBytes = _iPhone13;
    expect(FilmEffectTier.exportInFlight, 2);
  });

  group('a film plays light effects under 6 GB of RAM (#634)', () {
    test('3 and 4 GB phones: light; 6 GB and up: full', () {
      expect(FilmEffectTier.forMemory(_iPhoneSE2), FilmEffects.light);
      expect(FilmEffectTier.forMemory(_iPhone13), FilmEffects.light);
      expect(FilmEffectTier.forMemory(_iPhone13Pro), FilmEffects.full);
      expect(FilmEffectTier.forMemory(8 * _gib), FilmEffects.full);
      expect(FilmEffectTier.forMemory(_iPhone17ProMax), FilmEffects.full);
    });

    test('unknown memory plays the full effects', () {
      expect(FilmEffectTier.forMemory(null), FilmEffects.full);
      expect(FilmEffectTier.forMemory(0), FilmEffects.full);
      FilmEffectTier.debugPhysicalBytes = null;
      expect(FilmEffectTier.light, isFalse);
    });

    test('the phone decides what plays on screen', () {
      FilmEffectTier.debugPhysicalBytes = _iPhone13;
      expect(FilmEffectTier.onScreen, FilmEffects.light);
      expect(FilmEffectTier.light, isTrue);
      expect(FilmEffectTier.label, startsWith('light'));
      FilmEffectTier.debugPhysicalBytes = _iPhone17ProMax;
      expect(FilmEffectTier.light, isFalse);
    });
  });

  group('the memory is read from the phone once', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('storyni/film_export');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test("from the encoder's device state", () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'deviceState');
        return {'physicalBytes': _iPhoneSE2};
      });
      await FilmEffectTier.load();
      expect(FilmEffectTier.light, isTrue);
    });

    test('a failed read plays the full effects', () async {
      FilmEffectTier.debugPhysicalBytes = _iPhoneSE2;
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'nope');
      });
      await FilmEffectTier.load();
      expect(FilmEffectTier.light, isFalse);
    });
  });

  group('a saved video always draws the full effects (#634)', () {
    test('whatever the phone', () {
      FilmEffectTier.debugPhysicalBytes = _iPhoneSE2;
      expect(FilmEffectTier.light, isTrue);
      expect(FilmEffectTier.export, FilmEffects.full);
    });

    testWidgets('Sunkissed: the export paints the full tier on a light phone', (
      tester,
    ) async {
      FilmEffectTier.debugPhysicalBytes = _iPhoneSE2;
      await tester.runAsync(() async {
        final plan = SkExample.named('n30').plan;
        final images = SkTestImages();
        await images.load({
          for (final s in plan.scenes) ...s.photos,
        });
        final source = SunkissedCanvas.exportFrames(plan, images);
        // The splash ripple, the finale's glitter: where the tiers differ.
        final times = [
          for (final s in plan.scenes)
            if (s.transitionIn == SkTransitionKind.splash) s.start,
          for (final s in plan.scenes)
            if (s.type == SkSceneType.finale) s.start + s.dur * .5,
        ];
        expect(times, isNotEmpty);
        var differs = false;
        for (final t in times) {
          final exported = await _pixels((c) => source.paint(c, t));
          final full = await _pixels(
            (c) => SkFilm.paint(c, plan, t, images, lowTier: false),
          );
          final light = await _pixels(
            (c) => SkFilm.paint(c, plan, t, images, lowTier: true),
          );
          expect(exported, full, reason: 'at $t s');
          if (!listEquals(full, light)) differs = true;
        }
        expect(differs, isTrue, reason: 'the tiers draw the same frames');
      });
    });

    testWidgets('First Snow: the export asks for the full tier on a light '
        'phone', (tester) async {
      FilmEffectTier.debugPhysicalBytes = _iPhoneSE2;
      await tester.runAsync(() async {
        final film = await FsRenderedFilm.load(FsExamples.ski);
        try {
          final asked = <FsQuality>[];
          final source = FirstSnowCanvas.exportFrames(film.timeline, (q) {
            asked.add(q);
            return FsFilmPainter(
              story: film.story,
              timeline: film.timeline,
              images: film.images,
              text: FsText(),
              quality: q,
            );
          });
          expect(asked, [FsQuality.full]);
          expect(source.length, film.timeline.total);
        } finally {
          film.dispose();
        }
      });
    });
  });
}
