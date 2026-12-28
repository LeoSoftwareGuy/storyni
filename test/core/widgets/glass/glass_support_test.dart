import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/glass/glass_scope.dart';
import 'package:traviato/core/widgets/glass/glass_support.dart';

void main() {
  late bool blur;
  late MockStreamHandlerEventSink events;

  Future<void> pump(WidgetTester tester, {bool isLowMemory = false}) =>
      tester.pumpWidget(
        GlassSupport(
          isLowMemory: isLowMemory,
          child: Builder(
            builder: (context) {
              blur = GlassScope.blurOf(context);
              return const SizedBox();
            },
          ),
        ),
      );

  void mockPhone(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockStreamHandler(
      GlassSupport.channel,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          events = sink;
        },
      ),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockStreamHandler(
        GlassSupport.channel,
        null,
      ),
    );
  }

  Future<void> send(
    WidgetTester tester, {
    bool reduceTransparency = false,
    bool lowPower = false,
  }) async {
    events.success({
      'reduceTransparency': reduceTransparency,
      'lowPower': lowPower,
    });
    await tester.pumpAndSettle();
  }

  testWidgets(
    'follows Reduce Transparency and Low Power Mode as they change',
    (tester) async {
      mockPhone(tester);
      await pump(tester);
      await tester.pumpAndSettle();
      await send(tester);
      expect(blur, isTrue);
      await send(tester, reduceTransparency: true);
      expect(blur, isFalse);
      await send(tester);
      expect(blur, isTrue);
      await send(tester, lowPower: true);
      expect(blur, isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a phone under 6 GB never blurs',
    (tester) async {
      mockPhone(tester);
      await pump(tester, isLowMemory: true);
      await tester.pumpAndSettle();
      await send(tester);
      expect(blur, isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Android has no channel: only memory counts',
    (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      expect(blur, isTrue);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('a nested scope turns the blur off for its part', (tester) async {
    late bool inner;
    await tester.pumpWidget(
      GlassScope(
        blur: true,
        child: GlassScope(
          blur: false,
          child: Builder(
            builder: (context) {
              inner = GlassScope.blurOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(inner, isFalse);
  });
}
