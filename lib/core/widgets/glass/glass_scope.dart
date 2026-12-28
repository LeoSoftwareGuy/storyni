import 'package:flutter/widgets.dart';

/// Whether the glass controls below may blur what's behind them (#663).
/// The app root sets it from the phone ([GlassSupport]); a screen can put
/// `GlassScope(blur: false)` over a part where a blur costs too much (a
/// playing film) or shows nothing (an opaque sheet).
class GlassScope extends InheritedWidget {
  const GlassScope({required this.blur, required super.child, super.key});

  final bool blur;

  /// The nearest scope's [blur]; true with no scope above.
  static bool blurOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassScope>()?.blur ?? true;

  @override
  bool updateShouldNotify(GlassScope oldWidget) => oldWidget.blur != blur;
}
