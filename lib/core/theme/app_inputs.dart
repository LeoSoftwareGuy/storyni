import 'package:flutter/material.dart';

abstract final class AppInputs {
  /// A text field with nothing of its own drawn, for one inside a card that
  /// has the border. `InputDecoration.collapsed` clears only `border`, so
  /// the theme's enabled and focused outlines still showed inside the card
  /// (#662).
  static InputDecoration bare({
    required String hintText,
    required TextStyle hintStyle,
    int? hintMaxLines,
  }) => InputDecoration(
    isCollapsed: true,
    filled: false,
    contentPadding: EdgeInsets.zero,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    hintText: hintText,
    hintStyle: hintStyle,
    hintMaxLines: hintMaxLines,
  );
}
