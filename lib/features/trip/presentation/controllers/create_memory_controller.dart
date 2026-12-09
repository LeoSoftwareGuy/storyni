import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/places/place.dart';
import '../../../wrap_up/domain/wrap_up_limits.dart';
import 'create_memory_state.dart';

part 'create_memory_controller.g.dart';

/// What pressing the primary button did.
enum AdvanceOutcome {
  /// Moved on to the next step.
  advanced,

  /// A required step is missing something; the state carries the error.
  blocked,

  /// On the last step with nothing missing: create the memory.
  ready,
}

/// The create-memory journey's draft and step (spec § 1, § 8). Name and
/// dates are required; everything else may be skipped. A step's field
/// widgets are unmounted when it changes, so the draft lives here.
@riverpod
class CreateMemoryController extends _$CreateMemoryController {
  @override
  CreateMemoryState build() => const CreateMemoryState();

  void setName(String value) {
    state = state.copyWith(name: value, nameError: false);
  }

  /// Typing over a picked place's text drops the pick: free text never
  /// counts as a country (#487).
  void setDestination(String value) {
    final stale = state.place != null && value != state.placeText;
    state = state.copyWith(
      destination: value,
      place: stale ? () => null : null,
      placeText: stale ? () => null : null,
    );
  }

  /// A place picked from the suggestions, with the text it filled in.
  void setPlace(Place? place, String text) {
    state = state.copyWith(
      place: () => place,
      placeText: () => place == null ? null : text,
    );
  }

  void selectCover(String id) {
    state = state.copyWith(coverId: () => id, customCoverBytes: () => null);
  }

  void setCustomCover(Uint8List bytes) {
    state = state.copyWith(customCoverBytes: () => bytes);
  }

  /// A first tap leaves [end] null; a second, or a released drag, sets both.
  void setDates(DateTime? start, DateTime? end, {bool swapped = false}) {
    state = state.copyWith(
      start: () => start,
      end: () => end,
      datesProblem: () => null,
      datesSwapped: swapped,
    );
  }

  /// Adds or removes [vibe]; a fourth is ignored (#432).
  void toggleVibe(String vibe) {
    final vibes = {...state.vibes};
    if (!vibes.remove(vibe)) {
      if (vibes.length >= WrapUpLimits.maxVibes) return;
      vibes.add(vibe);
    }
    state = state.copyWith(vibes: vibes);
  }

  /// The primary button. A required step stays put, with its error shown,
  /// until it is filled in.
  AdvanceOutcome advance() {
    switch (state.step) {
      case CreateStep.name when state.name.trim().isEmpty:
        state = state.copyWith(nameError: true, shakes: state.shakes + 1);
        return AdvanceOutcome.blocked;
      case CreateStep.dates when !state.hasDates:
        state = state.copyWith(
          datesProblem: () => state.start == null
              ? DatesProblem.missing
              : DatesProblem.onlyStart,
          shakes: state.shakes + 1,
        );
        return AdvanceOutcome.blocked;
      default:
        break;
    }
    if (state.step == CreateStep.vibes) return AdvanceOutcome.ready;
    state = state.copyWith(
      step: CreateStep.values[state.step.index + 1],
      movedForward: true,
    );
    return AdvanceOutcome.advanced;
  }

  /// Back one step; a no-op on the first.
  void back() {
    if (state.step == CreateStep.cover) return;
    state = state.copyWith(
      step: CreateStep.values[state.step.index - 1],
      movedForward: false,
    );
  }
}
