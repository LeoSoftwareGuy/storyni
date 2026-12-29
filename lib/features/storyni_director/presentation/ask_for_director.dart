import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'controllers/storyni_director_controller.dart';
import 'widgets/director_turn_on_sheet.dart';

/// Shows the Turn on sheet; true when the user turned the Storyni Director
/// on (#672).
Future<bool> askForDirector(
  BuildContext context,
  WidgetRef ref, {
  bool fromProfile = false,
}) async {
  final director = ref.read(storyniDirectorControllerProvider.notifier);
  final yes = await DirectorTurnOnSheet.show(
    context,
    fromProfile: fromProfile,
  );
  if (!yes) return false;
  // Not waited for: a film build waits until it's saved.
  unawaited(director.answer(enabled: true));
  return true;
}
