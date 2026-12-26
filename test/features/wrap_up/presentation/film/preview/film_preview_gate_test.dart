import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_music.dart';
import 'package:traviato/features/wrap_up/presentation/film/preview/film_preview_gate.dart';

import '../../../fakes/fake_film_music_player.dart';

/// A 40 s film whose preview stops at 10 s.
const _total = 40.0;
const _stop = 10.0;

void main() {
  late AnimationController controller;

  Future<void> pumpClock(WidgetTester tester) async {
    controller = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(seconds: 40),
    );
    addTearDown(controller.dispose);
  }

  testWidgets('a preview holds at its stop and says so (#600)', (
    tester,
  ) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: true)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    var notified = 0;
    gate.addListener(() => notified++);

    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(gate.reached, isFalse);

    await tester.pump(const Duration(seconds: 6));
    expect(gate.reached, isTrue);
    expect(controller.isAnimating, isFalse);
    expect(controller.value * _total, closeTo(_stop, 1e-6));
    expect(gate.remainingSeconds, 30);
    expect(notified, 1);

    // Nothing moves it past the stop while locked: a resumed clock is
    // pulled back (a replay or a scrub, §4 "clamped").
    unawaited(controller.repeat());
    await tester.pump(const Duration(seconds: 2));
    expect(controller.value * _total, closeTo(_stop, 1e-6));
    controller.value = 0.9;
    expect(controller.value * _total, closeTo(_stop, 1e-6));
  });

  testWidgets('unlocking plays on from the stop', (tester) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: true)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 11));
    expect(gate.reached, isTrue);

    gate.unlock();
    expect(gate.isPreview, isFalse);
    expect(gate.reached, isFalse);
    expect(controller.isAnimating, isTrue);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(controller.value * _total, closeTo(_stop + 5, 0.1));
    controller.stop();
  });

  testWidgets('a full film never stops', (tester) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: false)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 20));
    expect(gate.reached, isFalse);
    expect(controller.isAnimating, isTrue);
    controller.stop();
  });

  testWidgets("start_film's answer settles the gate", (tester) async {
    await pumpClock(tester);
    final full = FilmPreviewGate(isPreview: true)
      ..attach(controller: controller, total: _total, stopAt: _stop)
      ..confirm(isFull: true);
    expect(full.isPreview, isFalse);
    full.dispose();

    final locked = FilmPreviewGate(isPreview: false)
      ..attach(controller: controller, total: _total, stopAt: _stop)
      ..confirm(isFull: false);
    expect(locked.isPreview, isTrue);
    // Unlocked here first: a late "preview" answer never locks it again.
    locked
      ..unlock()
      ..confirm(isFull: false);
    expect(locked.isPreview, isFalse);
    locked.dispose();
  });

  testWidgets('the music fades out at the stop and back in on unlock', (
    tester,
  ) async {
    await pumpClock(tester);
    final player = FakeFilmMusicPlayer();
    final music = FilmMusic(player, filmLength: _total);
    await tester.runAsync(() => music.ready);
    final gate = FilmPreviewGate(isPreview: true)
      ..attach(
        controller: controller,
        total: _total,
        stopAt: _stop,
        music: music,
      );
    addTearDown(gate.dispose);
    controller.addListener(
      () => music.sync(
        controller.value * _total,
        running: controller.isAnimating,
      ),
    );
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    expect(player.playing, isTrue);

    await tester.pump(const Duration(milliseconds: 1050));
    expect(gate.reached, isTrue);
    // Still playing while it fades (the picture holds).
    expect(player.playing, isTrue);
    await tester.pump(FilmMusic.freezeFade + const Duration(milliseconds: 50));
    expect(player.volumes.last, closeTo(0, 1e-6));
    expect(player.playing, isFalse);

    gate.unlock();
    await tester.pump();
    await tester.pump(FilmMusic.thawFade + const Duration(milliseconds: 50));
    expect(player.playing, isTrue);
    expect(player.volumes.last, closeTo(1, 1e-6));
    controller.stop();
    await music.dispose();
  });

  testWidgets('holdStart parks the film on its first frame until released '
      '(#618)', (tester) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: false, holdStart: true)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    expect(gate.firstFrameReady, isFalse);

    // The template starts its clock once its photos are in.
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(gate.firstFrameReady, isTrue);
    expect(gate.isHoldingStart, isTrue);
    expect(controller.isAnimating, isFalse);
    expect(controller.value, 0);

    gate.releaseStart();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(gate.isHoldingStart, isFalse);
    expect(controller.isAnimating, isTrue);
    expect(controller.value * _total, closeTo(2, 0.1));
    controller.stop();
  });

  testWidgets('released before its photos are in, the film starts by itself '
      '(#618)', (tester) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: false, holdStart: true)
      ..attach(controller: controller, total: _total, stopAt: _stop)
      ..releaseStart();
    addTearDown(gate.dispose);

    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(controller.isAnimating, isTrue);
    controller.stop();
  });

  testWidgets('Save video holds an unlocked film and plays it on (#617)', (
    tester,
  ) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: false)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    gate.pause();
    expect(gate.isPaused, isTrue);
    expect(controller.isAnimating, isFalse);
    final held = controller.value;
    await tester.pump(const Duration(seconds: 5));
    expect(controller.value, held);

    gate.resume();
    expect(gate.isPaused, isFalse);
    expect(controller.isAnimating, isTrue);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    // From where it held, not from the start.
    expect(controller.value * _total, closeTo(held * _total + 2, 0.05));
    controller.stop();
  });

  testWidgets('a preview at its stop stays there after Save video', (
    tester,
  ) async {
    await pumpClock(tester);
    final gate = FilmPreviewGate(isPreview: true)
      ..attach(controller: controller, total: _total, stopAt: _stop);
    addTearDown(gate.dispose);
    unawaited(controller.repeat());
    await tester.pump();
    await tester.pump(const Duration(seconds: 11));
    expect(gate.reached, isTrue);
    // Nothing to pause: the preview already holds.
    gate
      ..pause()
      ..resume();
    expect(controller.isAnimating, isFalse);
  });
}
