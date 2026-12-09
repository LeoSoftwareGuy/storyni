import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Has the screen reader say [message] now, in the reading direction of
/// [context]. Kept to moments a person would otherwise miss (a range
/// committed, a step changed), not to every change while dragging.
void announce(BuildContext context, String message) {
  final view = View.maybeOf(context);
  if (view == null) return;
  // ignore: discarded_futures
  SemanticsService.sendAnnouncement(view, message, Directionality.of(context));
}
