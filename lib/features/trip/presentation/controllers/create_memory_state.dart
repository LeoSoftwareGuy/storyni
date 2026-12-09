import 'dart:typed_data';

import '../../../../core/places/place.dart';

/// The five steps of the create-memory journey, in order.
enum CreateStep {
  cover(isRequired: false),
  name(isRequired: true),
  where(isRequired: false),
  dates(isRequired: true),
  vibes(isRequired: false);

  const CreateStep({required this.isRequired});

  final bool isRequired;

  static const count = 5;
}

/// What is wrong with the picked days, shown on the Dates field.
enum DatesProblem { missing, onlyStart }

/// The draft of the memory being created and where the journey is.
///
/// Plain (not Equatable): [customCoverBytes] can be megabytes, and a deep
/// compare on every state change would copy that cost into each rebuild.
class CreateMemoryState {
  const CreateMemoryState({
    this.step = CreateStep.cover,
    this.movedForward = true,
    this.name = '',
    this.nameError = false,
    this.shakes = 0,
    this.destination = '',
    this.place,
    this.placeText,
    this.coverId,
    this.customCoverBytes,
    this.start,
    this.end,
    this.datesProblem,
    this.datesSwapped = false,
    this.vibes = const {},
  });

  final CreateStep step;

  /// Which way the last step change went, for the content's slide.
  final bool movedForward;
  final String name;
  final bool nameError;

  /// Counts failed Next taps so a step can shake once per failure.
  final int shakes;
  final String destination;

  /// The place picked from the suggestions, while the text is still it.
  final Place? place;

  /// The text the pick filled in; typing over it drops the pick.
  final String? placeText;
  final String? coverId;
  final Uint8List? customCoverBytes;
  final DateTime? start;
  final DateTime? end;
  final DatesProblem? datesProblem;

  /// The last second tap came before the first and was swapped.
  final bool datesSwapped;
  final Set<String> vibes;

  bool get hasDates => start != null && end != null;

  /// Whether the step's primary button reads "Skip this step".
  bool get isSkip => switch (step) {
    CreateStep.cover => coverId == null && customCoverBytes == null,
    CreateStep.where => destination.trim().isEmpty,
    _ => false,
  };

  CreateMemoryState copyWith({
    CreateStep? step,
    bool? movedForward,
    String? name,
    bool? nameError,
    int? shakes,
    String? destination,
    Place? Function()? place,
    String? Function()? placeText,
    String? Function()? coverId,
    Uint8List? Function()? customCoverBytes,
    DateTime? Function()? start,
    DateTime? Function()? end,
    DatesProblem? Function()? datesProblem,
    bool? datesSwapped,
    Set<String>? vibes,
  }) {
    return CreateMemoryState(
      step: step ?? this.step,
      movedForward: movedForward ?? this.movedForward,
      name: name ?? this.name,
      nameError: nameError ?? this.nameError,
      shakes: shakes ?? this.shakes,
      destination: destination ?? this.destination,
      place: place != null ? place() : this.place,
      placeText: placeText != null ? placeText() : this.placeText,
      coverId: coverId != null ? coverId() : this.coverId,
      customCoverBytes: customCoverBytes != null
          ? customCoverBytes()
          : this.customCoverBytes,
      start: start != null ? start() : this.start,
      end: end != null ? end() : this.end,
      datesProblem: datesProblem != null ? datesProblem() : this.datesProblem,
      datesSwapped: datesSwapped ?? this.datesSwapped,
      vibes: vibes ?? this.vibes,
    );
  }
}
