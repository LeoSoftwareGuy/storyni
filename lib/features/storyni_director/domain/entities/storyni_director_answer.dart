import 'package:equatable/equatable.dart';

/// The account's answer to "Turn on the Storyni Director?" (#672,
/// docs/storyni-director.md): may the AI make its films.
class StoryniDirectorAnswer extends Equatable {
  const StoryniDirectorAnswer({
    required this.enabled,
    this.wordingVersion = currentWording,
  });

  /// The version of the wording the app shows. Raised together with
  /// `generate_wrap_up/storyni_director.json` (a test compares them)
  /// whenever what is sent changes: an older "yes" then counts as off.
  static const currentWording = 1;

  final bool enabled;

  /// The wording the user saw when they answered.
  final int wordingVersion;

  /// A "yes" to the current wording.
  bool get isOn => enabled && wordingVersion >= currentWording;

  @override
  List<Object?> get props => [enabled, wordingVersion];
}
