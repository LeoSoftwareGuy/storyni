import 'package:equatable/equatable.dart';

/// A film that crashed while playing and handed over to the next one
/// (a template → Sky Story → the classic film), logged so its cause can be
/// fixed (#632). The hand-over itself is unchanged.
class FilmFallbackEvent extends Equatable {
  const FilmFallbackEvent({
    required this.tripId,
    required this.fromTemplate,
    required this.toTemplate,
    required this.error,
    required this.stack,
    this.appVersion,
    this.deviceModel,
  });

  final String tripId;

  /// The film that failed: `sky_story`, `sunkissed`, …
  final String fromTemplate;

  /// The film it handed over to; `classic` for the classic film.
  final String toTemplate;
  final String error;

  /// The top of the stack trace (at most [maxStackLines] lines).
  final String stack;
  final String? appVersion;
  final String? deviceModel;

  static const maxStackLines = 30;

  /// [stack]'s first [maxStackLines] lines, at most 4000 characters (the
  /// table's limit).
  static String shortStack(StackTrace stack) {
    final lines = stack.toString().split('\n').take(maxStackLines).join('\n');
    return lines.length <= 4000 ? lines : lines.substring(0, 4000);
  }

  /// [error] as text, at most 1000 characters (the table's limit).
  static String shortError(Object error) {
    final text = error.toString();
    return text.length <= 1000 ? text : text.substring(0, 1000);
  }

  @override
  List<Object?> get props => [
    tripId,
    fromTemplate,
    toTemplate,
    error,
    stack,
    appVersion,
    deviceModel,
  ];
}
