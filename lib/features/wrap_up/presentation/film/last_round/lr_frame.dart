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
import 'lr_neon.dart';
import 'lr_opening_painter.dart';
import 'lr_props.dart';
import 'lr_text.dart';
import 'lr_words.dart';

/// One frame of the Last Round film (#476): a pure function of film time
/// T, painted into a 1080 × 1920 canvas in layer order:
/// 1. the hand-held drift moves everything below the grain;
/// 2. the background (bar photo, grade, overlay; cached) and the table's
///    ring stains and bottle;
/// 3. the scene;
/// 4. the neon balloon sign;
/// 5. smoke;
/// 6. grain and the front vignette, still;
/// 7. the ending's fade to black.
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
       _card = LrCardPainter(
         text: text,
         words: words,
         photos: photos,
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
  final LrCardPainter _card;
  final LrMomentPainter _moment;
  final LrClosePainter _close;

  void paint(Canvas canvas, double t) {
    final (:scene, :lb) = timeline.sceneAt(t);
    canvas.save();
    ambient.applyDrift(canvas, t);
    if (background case final bg?) {
      canvas.drawImage(bg, Offset.zero, Paint());
    } else {
      LrBackground.paint(canvas, null, 0);
    }
    LrTableDeco.paint(canvas);
    switch (scene.spec) {
      case LrIgnitionSpec():
        LrOpeningPainter.ignition(canvas, text, story, words, lb);
      case LrSpecialsSpec():
        LrOpeningPainter.specials(canvas, text, story, words, lb);
      case final LrCardSpec spec:
        _card.paint(canvas, story, spec, lb);
      case final LrMomentSpec spec:
        _moment.paint(canvas, story, spec, lb);
      case LrNoteSpec():
        if (timeline.noteLines case final lines?) {
          _close.note(canvas, story, lines, lb);
        }
      case LrFinaleSpec():
        _close.finale(canvas, story, lb);
      case LrEndingSpec():
        _close.ending(canvas, story, lb);
    }
    balloon.paint(canvas, t);
    ambient.paintSmoke(canvas, t);
    canvas.restore();
    ambient.paintFront(canvas, t, grain);
    if (scene.spec is LrEndingSpec) {
      final fade = LrClosePainter.fadeOut(lb);
      if (fade > 0) {
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, LrAmbient.width, LrAmbient.height),
          Paint()..color = Color.fromRGBO(0, 0, 0, fade),
        );
      }
    }
  }
}
