import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/storyni_director/presentation/widgets/director_pose.dart';

void main() {
  const stage = Size(342, 150);
  DirectorPose at(double t) => DirectorPose(t, stage);

  List<DirectorBox> boxes(DirectorPose p) => [
    p.cardA,
    p.cardB,
    p.cardC,
    p.heroFrame,
    p.hero,
    p.notePaper,
    p.noteWords,
    p.title,
    p.page,
    p.kicker,
    p.stamp,
    ...p.corners,
  ];

  test('it starts loose: three cards and the note, no film page', () {
    final p = at(0);
    expect(p.cardA.opacity, 1);
    expect(p.cardB.opacity, 1);
    expect(p.cardC.opacity, 1);
    expect(p.notePaper.opacity, 1);
    expect(p.noteWords.opacity, 1);
    for (final box in [p.hero, p.title, p.page, p.stamp, ...p.corners]) {
      expect(box.opacity, 0);
    }
    expect(p.cardA.degrees, -9);
    expect(p.cardA.center.dx, closeTo(171 - .31 * 342, .01));
  });

  test('at the still moment the finished page is framed', () {
    final p = at(DirectorPose.still);
    // Height 150 at 9:16.
    expect(p.hero.size, const Size(84, 150));
    expect(p.hero.center, stage.center(Offset.zero));
    expect(p.hero.degrees, 0);
    expect(p.heroRadius, DirectorPose.pageRadius);
    expect(p.title.opacity, 1);
    expect(p.page.opacity, 1);
    expect(p.stamp.opacity, closeTo(.9, .001));
    expect(p.stamp.scale, 1);
    for (final box in [p.cardA, p.cardB, p.cardC, p.notePaper, p.noteWords]) {
      expect(box.opacity, 0);
    }
    final topLeft = p.corners.first;
    expect(topLeft.opacity, closeTo(.9, .001));
    // Its outer edge sits 5 % of the page's width outside the page.
    expect(
      topLeft.center.dx - topLeft.size.width / 2,
      closeTo(171 - 42 - .05 * 84, .01),
    );
  });

  test('the loop closes with no jump, and nothing jumps on the way', () {
    const step = 1 / 120;
    var last = boxes(at(0));
    for (var t = step; t < DirectorPose.loop + step; t += step) {
      final now = boxes(at(t));
      for (final (i, box) in now.indexed) {
        expect(box.opacity, inInclusiveRange(0, 1));
        // The hero's photo and its loose card swap at the same spot.
        if (box.opacity < .02 || last[i].opacity < .02) continue;
        expect(
          (box.center - last[i].center).distance,
          lessThan(6),
          reason: 'element $i at $t',
        );
      }
      last = now;
    }
  });
}
