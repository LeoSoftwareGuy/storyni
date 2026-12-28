import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The field draws no border of its own, from the app's theme or not (#662).
void expectNoFieldBorder(WidgetTester tester, Finder field) {
  final decoration = tester
      .widget<InputDecorator>(
        find.descendant(of: field, matching: find.byType(InputDecorator)),
      )
      .decoration;
  for (final border in [
    decoration.border,
    decoration.enabledBorder,
    decoration.focusedBorder,
    decoration.disabledBorder,
    decoration.errorBorder,
    decoration.focusedErrorBorder,
  ]) {
    expect(border, InputBorder.none);
  }
}
