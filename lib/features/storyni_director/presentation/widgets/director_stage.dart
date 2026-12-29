import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/widgets/balloon/balloon_clock.dart';
import '../../../journal/presentation/widgets/journal_images.dart';
import 'director_painter.dart';

/// The Storyni Director at work on a sample memory (#672): the app's own
/// balloon photos and a sample note, none of the user's. Fills the box it's
/// given. With Reduce Motion it shows the finished page, still.
class DirectorStage extends StatefulWidget {
  const DirectorStage({super.key});

  @override
  State<DirectorStage> createState() => _DirectorStageState();
}

class _DirectorStageState extends State<DirectorStage> {
  /// The hero last.
  static const _assets = JournalImages.dayTiles;

  final _photos = List<ImageInfo?>.filled(_assets.length, null);
  final _streams = <(ImageStream, ImageStreamListener)>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streams.isNotEmpty) return;
    for (final (i, asset) in _assets.indexed) {
      final stream = AssetImage(
        asset,
      ).resolve(createLocalImageConfiguration(context));
      final listener = ImageStreamListener(
        (info, _) => setState(() {
          _photos[i]?.dispose();
          _photos[i] = info;
        }),
        // Decorative: its window stays dark.
        onError: (error, _) =>
            debugPrint('director sample photo $asset failed: $error'),
      );
      stream.addListener(listener);
      _streams.add((stream, listener));
    }
  }

  @override
  void dispose() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final photo in _photos) {
      photo?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sample = DirectorSample(
      note: l10n.director_sampleNote,
      title: l10n.director_sampleTitle,
      kicker: l10n.director_sampleKicker,
    );
    final photos = <ui.Image?>[for (final p in _photos) p?.image];
    Widget draw(ValueListenable<double>? time) => RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: DirectorPainter(photos: photos, sample: sample, time: time),
      ),
    );
    return Semantics(
      image: true,
      label: l10n.director_a11yStage,
      child: MediaQuery.disableAnimationsOf(context)
          ? draw(null)
          : BalloonClock(builder: (context, time) => draw(time)),
    );
  }
}
