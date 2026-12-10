import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The big `€ 24.50` of the Add expense sheet (#516): the euro sign in
/// primary light, the typed value in cream, decimals not yet typed faint,
/// and a blinking primary caret. Screen readers get it as an editable text
/// field (`onSetText` runs the keypad's own rules).
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    required this.text,
    required this.hasError,
    required this.showCaret,
    required this.semanticLabel,
    required this.semanticValue,
    required this.onSetText,
    super.key,
  });

  /// The typed amount: `''`, `24`, `24.`, `24.5`, `24.50`.
  final String text;
  final bool hasError;
  final bool showCaret;
  final String semanticLabel;
  final String semanticValue;
  final ValueChanged<String> onSetText;

  @override
  Widget build(BuildContext context) {
    final isEmpty = text.isEmpty;
    final valueColor = hasError
        ? AppColors.accentCoral
        : (isEmpty ? AppColors.textTertiary : AppColors.textPrimary);
    final style = AppTypography.serif(
      fontSize: 56,
      height: 1,
      letterSpacing: -.56,
      color: valueColor,
    );
    final dot = text.indexOf('.');
    final whole = dot == -1 ? text : text.substring(0, dot);
    final typedDecimals = dot == -1 ? null : text.substring(dot + 1);

    return Semantics(
      textField: true,
      label: semanticLabel,
      value: semanticValue,
      onSetText: onSetText,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 66,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '€',
                style: AppTypography.serif(
                  fontSize: 30,
                  color: hasError
                      ? AppColors.accentCoral
                      : AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: 8),
              if (isEmpty)
                Text('0.00', style: style)
              else
                Text.rich(
                  TextSpan(
                    style: style,
                    children: [
                      TextSpan(text: whole.isEmpty ? '0' : whole),
                      if (typedDecimals != null)
                        TextSpan(text: '.$typedDecimals'),
                      if (typedDecimals != null && typedDecimals.length < 2)
                        TextSpan(
                          text: '00'.substring(typedDecimals.length),
                          style: style.copyWith(
                            color: hasError
                                ? AppColors.accentCoral
                                : AppColors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ),
              if (showCaret) _Caret(text: text),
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
  const _Caret({required this.text});

  /// The typed amount: a change restarts the blink.
  final String text;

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
          height: 44,
          margin: const EdgeInsets.only(left: 4),
          color: AppColors.primary,
        ),
      ),
    );
  }
}
