import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:traviato/core/widgets/glass/glass_icon_button.dart';
import 'package:traviato/core/widgets/glass/glass_pinned_top_bar.dart';
import 'package:traviato/core/widgets/glass/glass_text_button.dart';
import 'package:traviato/core/widgets/glass/glass_top_bar.dart';

const _se = Size(375, 667);

final _back = GlassIconButton.back(semanticLabel: 'Back', onPressed: () {});

Future<void> _pump(
  WidgetTester tester,
  GlassTopBar bar, {
  Widget? child,
  double textScale = 1,
}) {
  tester.view
    ..physicalSize = _se
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: _se,
          padding: const EdgeInsets.only(top: 20),
          textScaler: TextScaler.linear(textScale),
        ),
        child: GlassPinnedTopBar(
          bar: bar,
          child: child ?? const SizedBox.expand(),
        ),
      ),
    ),
  );
}

double _fade(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(find.byKey(const Key('glass-scroll-fade')))
    .opacity;

Widget _page({Widget? strip}) => ListView(
  key: const Key('page'),
  children: [?strip, const SizedBox(height: 3000)],
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Back sits at 16, safe area + 6, whatever is on the right', (
    tester,
  ) async {
    await _pump(tester, GlassTopBar(left: _back, title: 'Journal'));
    const spot = Offset(16, 26);
    expect(tester.getTopLeft(find.byType(GlassIconButton)), spot);
    await _pump(
      tester,
      GlassTopBar(
        left: _back,
        title: 'Профиль',
        right: GlassTextButton(
          label: 'Изменить',
          isPrimary: true,
          onPressed: () {},
        ),
      ),
    );
    expect(tester.getTopLeft(find.byType(GlassIconButton)), spot);
    expect(tester.getTopRight(find.byType(GlassTextButton)).dx, 375 - 16);
  });

  testWidgets('the title is in caps and centred on the screen', (tester) async {
    await _pump(
      tester,
      GlassTopBar(
        left: _back,
        title: 'Note',
        right: GlassTextButton(label: 'Done', onPressed: () {}),
      ),
    );
    expect(tester.getCenter(find.text('NOTE')).dx, closeTo(375 / 2, .5));
    expect(
      tester.getCenter(find.text('NOTE')).dy,
      closeTo(tester.getCenter(find.byType(GlassIconButton)).dy, .5),
    );
  });

  testWidgets('a long title stays clear of the wider side', (tester) async {
    const long = 'A very long memory name that cannot fit in the bar';
    await _pump(
      tester,
      GlassTopBar(
        left: _back,
        title: long,
        right: GlassTextButton(label: 'Edit', onPressed: () {}),
      ),
      textScale: 1.15,
    );
    final title = tester.getRect(find.text(long.toUpperCase()));
    expect(
      title.right,
      lessThanOrEqualTo(tester.getRect(find.byType(GlassTextButton)).left - 8),
    );
    expect(title.center.dx, closeTo(375 / 2, .5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no room left the title goes', (tester) async {
    await _pump(
      tester,
      const GlassTopBar(
        left: _back2,
        title: 'Note',
        right: SizedBox(width: 160, height: 44),
      ),
    );
    expect(tester.getSize(find.text('NOTE')), Size.zero);
  });

  testWidgets('the fade grows over the first 24 pt and goes at the top', (
    tester,
  ) async {
    await _pump(tester, GlassTopBar(left: _back), child: _page());
    expect(_fade(tester), 0);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    scroll.position.jumpTo(12);
    await tester.pump();
    expect(_fade(tester), .5);
    scroll.position.jumpTo(300);
    await tester.pump();
    expect(_fade(tester), 1);
    scroll.position.jumpTo(0);
    await tester.pump();
    expect(_fade(tester), 0);
    // Below the bar: safe area + 6 + 44 + 28.
    expect(
      tester.getSize(find.byKey(const Key('glass-scroll-fade'))).height,
      98,
    );
  });

  testWidgets('a strip inside the page leaves the fade alone', (tester) async {
    await _pump(
      tester,
      GlassTopBar(left: _back),
      child: _page(
        strip: SizedBox(
          height: 80,
          child: ListView(
            key: const Key('strip'),
            scrollDirection: Axis.horizontal,
            children: const [SizedBox(width: 2000)],
          ),
        ),
      ),
    );
    await tester.drag(find.byKey(const Key('strip')), const Offset(-200, 0));
    await tester.pump();
    expect(_fade(tester), 0);
  });

  testWidgets('a page rebuilt at its top drops an old fade', (tester) async {
    await _pump(tester, GlassTopBar(left: _back), child: _page());
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(300);
    await tester.pump();
    expect(_fade(tester), 1);
    await _pump(
      tester,
      GlassTopBar(left: _back),
      child: KeyedSubtree(key: UniqueKey(), child: _page()),
    );
    await tester.pump();
    expect(_fade(tester), 0);
  });

  testWidgets('content under the faded bar still scrolls by the title', (
    tester,
  ) async {
    await _pump(
      tester,
      GlassTopBar(left: _back, title: 'Journal'),
      child: _page(),
    );
    await tester.dragFrom(const Offset(120, 90), const Offset(0, -80));
    await tester.pump();
    expect(_fade(tester), 1);
  });
}

const _back2 = GlassIconButton.back(semanticLabel: 'Back', onPressed: null);
