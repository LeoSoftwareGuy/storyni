import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_ambient.dart';
import 'lr_background.dart';
import 'lr_card_painter.dart';
import 'lr_close_painter.dart';
import 'lr_moment_painter.dart';
import 'lr_motion.dart';
import 'lr_neon.dart';
import 'lr_opening_painter.dart';
import 'lr_props.dart';
import 'lr_text.dart';
import 'lr_track.dart';
import 'lr_words.dart';

/// One frame of the Last Round film (#476): a pure function of film time
/// T, painted into a 1080 × 1920 canvas in the prototype's layer order
/// (`last-round.jsx` `Piece`):
/// 1. the hand-held drift (and the stamp's thud) moves everything up to
///    the balloon;
/// 2. the background: the bar photo, its grade and overlay, the table's
///    ring stains, wet spots and bottle (cached);
/// 3. the scene; from the Finale on, the Finale's layers stay under the
///    Ending;
/// 4. smoke;
/// 5. the neon balloon sign;
/// 6. still, over all: the Finale's flashes, the warm grade, grain, the
///    vignette and the last two beats' fade to black.
class LrFrame {
  LrFrame({
    required this.story,
    required this.timeline,
    required this.words,
    required this.text,
    required this.photos,
    required this.background,
    required this.grain,
    this.reduced = false,
  }) : ambient = LrAmbient(reduced: reduced),
       balloon = LrBalloon(timeline, reduced: reduced),
       _opening = LrOpeningPainter(
         text: text,
         words: words,
         beat: timeline.beat.beat,
         reduced: reduced,
       ),
       _card = LrCardPainter(
         text: text,
         words: words,
         photos: photos,
         beat: timeline.beat,
         reduced: reduced,
       ),
       _moment = LrMomentPainter(
         text: text,
         words: words,
         photos: photos,
         beat: timeline.beat,
         reduced: reduced,
       ),
       _close = LrClosePainter(
         text: text,
         words: words,
         photos: photos,
         beat: timeline.beat,
         reduced: reduced,
       );

  final LastRoundStory story;
  final LastRoundTimeline timeline;
  final LrWords words;
  final LrText text;
  final LrPhotoSource photos;
  final ui.Image? background;
  final ui.Image grain;
  final bool reduced;
  final LrAmbient ambient;
  final LrBalloon balloon;
  final LrOpeningPainter _opening;
  final LrCardPainter _card;
  final LrMomentPainter _moment;
  final LrClosePainter _close;

  double get _b => timeline.beat.beat;

  /// When the receipt's balloon sticker lands, in film time.
  double get stampAt =>
      timeline.ending.start +
      LrClosePainter.stampBeat(_close.receiptLines(story).length) * _b;

  void paint(Canvas canvas, double t) {
    final (:scene, :lb) = timeline.sceneAt(t);
    final finale = timeline.finale;
    final end = timeline.total;
    final outro = LrMotion.p(t, end - 2 * _b, 2 * _b);
    canvas.save();
    ambient.applyDrift(
      canvas,
      t,
      thud: t >= timeline.ending.start
          ? 7 * LrMotion.flare(t, stampAt, .09)
          : 0,
    );
    if (background case final bg?) {
      canvas.drawImage(bg, Offset.zero, Paint());
    } else {
      LrBackground.paint(canvas, null, 0);
    }
    switch (scene.spec) {
      case LrIgnitionSpec():
        _opening.ignition(canvas, story, lb);
      case LrSpecialsSpec():
        _opening.specials(canvas, story, lb);
      case final LrCardSpec spec:
        _card.paint(canvas, story, spec, lb);
      case final LrMomentSpec spec:
        _moment.paint(canvas, story, spec, lb);
      case final LrNoteSpec spec:
        if (timeline.noteLines case final lines?) {
          _close.note(canvas, story, lines, spec.beats, lb);
        }
      case LrFinaleSpec():
      case LrEndingSpec():
        break;
    }
    if (t >= finale.start) {
      _close.finale(
        canvas,
        story,
        finale.spec.beats,
        (t - finale.start) / _b,
      );
    }
    if (scene.spec is LrEndingSpec) _close.ending(canvas, story, lb);
    ambient.paintSmoke(canvas, t, amount: 1 - outro);
    balloon.paint(canvas, t);
    canvas.restore();
    ambient.paintFront(
      canvas,
      t,
      grain,
      flash: t < finale.start ? 0 : _dropFlash(t, finale.start),
      outro: outro,
    );
  }

  /// The Finale's full-frame flashes: the drop, then the glow-up.
  double _dropFlash(double t, double f) =>
      LrMotion.flare(t, f, reduced ? .4 : .12) * (reduced ? .12 : .5) +
      LrMotion.flare(t, f + LastRoundTrack.finaleHitBeat * _b, .3) *
          (reduced ? .08 : .22);
}
