import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The hero price of the Add expense sheet (v2): `€` in Fraunces 32 (28 on a
/// short phone) in primary light, the value in Fraunces 62 (54) exactly as
/// typed — `€ 8`, `€ 8.5` — a faint `0` when empty, and a 2 px blinking
/// primary caret. Screen readers get it as an editable text field
/// (`onSetText` runs the keypad's own rules).
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    required this.text,
    required this.hasError,
    required this.showCaret,
    required this.isCompact,
    required this.semanticLabel,
    required this.semanticValue,
    required this.onSetText,
    super.key,
  });

  /// The typed amount: `''`, `24`, `24.`, `24.5`, `24.50`.
  final String text;
  final bool hasError;
  final bool showCaret;

  /// A short phone (iPhone SE): smaller price.
  final bool isCompact;
  final String semanticLabel;
  final String semanticValue;
  final ValueChanged<String> onSetText;

  @override
  Widget build(BuildContext context) {
    final isEmpty = text.isEmpty;
    final valueColor = hasError
        ? AppColors.accentCoral
        : (isEmpty ? AppColors.textTertiary : AppColors.textPrimary);
    final fontSize = isCompact ? 54.0 : 62.0;
    final style = AppTypography.serif(
      fontSize: fontSize,
      height: 1,
      letterSpacing: -.6,
      color: valueColor,
    );

    return Semantics(
      textField: true,
      label: semanticLabel,
      value: semanticValue,
      onSetText: onSetText,
      child: ExcludeSemantics(
        child: SizedBox(
          height: isCompact ? 64 : 76,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '€',
                style: AppTypography.serif(
                  fontSize: isCompact ? 28 : 32,
                  color: hasError
                      ? AppColors.accentCoral
                      : AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isEmpty ? '0' : text,
                key: const Key('expense-amount'),
                style: style,
              ),
              if (showCaret) _Caret(text: text, height: fontSize * .7),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 2 px primary caret. It blinks (1 s) while the amount is being typed and
/// for a few seconds after, then rests solid — an endless blink would also
/// keep every frame scheduled. Steady under reduce motion.
class _Caret extends StatefulWidget {
  const _Caret({required this.text, required this.height});

  /// The typed amount: a change restarts the blink.
  final String text;
  final double height;

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  static const _blinkFor = Duration(seconds: 6);

  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  Timer? _rest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(_Caret old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _restart();
  }

  void _restart() {
    _rest?.cancel();
    _blink.value = 0;
    if (MediaQuery.disableAnimationsOf(context)) return;
    unawaited(_blink.repeat());
    _rest = Timer(_blinkFor, () {
      _blink
        ..stop()
        ..value = 0;
    });
  }

  @override
  void dispose() {
    _rest?.cancel();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _blink,
      builder: (context, _) => Opacity(
        opacity: _blink.value < .5 ? 1 : 0,
        child: Container(
          width: 2,
          height: widget.height,
          margin: const EdgeInsets.only(left: 4),
          color: AppColors.primary,
        ),
      ),
    );
  }
}
