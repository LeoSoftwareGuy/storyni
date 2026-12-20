import 'package:equatable/equatable.dart';

import 'film_option_entity.dart';

/// A purchase the store took that our server hasn't credited yet: Ask to
/// Buy waiting for approval, or charged with the webhook still on its way.
/// The app keeps looking (`FilmPurchaseRepository.checkCredit`) while the
/// user is on that preview, and finishes the unlock when it lands (#603).
class FilmCreditWait extends Equatable {
  const FilmCreditWait({
    required this.kind,
    this.tripId,
    this.passesBefore = 0,
  });

  final FilmOptionKind kind;

  /// The film it was bought for, from a preview.
  final String? tripId;

  /// The balance before the purchase: from Profile, the passes have landed
  /// once the balance reaches this plus the pack's.
  final int passesBefore;

  @override
  List<Object?> get props => [kind, tripId, passesBefore];
}

/// How a purchase from the options sheet ended (#600, FILM_PASSES.md §6).
sealed class FilmPurchaseResult extends Equatable {
  const FilmPurchaseResult();

  @override
  List<Object?> get props => const [];
}

/// The store sheet was dismissed: nothing changes, no message.
class FilmPurchaseCancelled extends FilmPurchaseResult {
  const FilmPurchaseCancelled();
}

/// Ask to Buy: waiting for approval. The pass (or Pro) arrives with the
/// transaction, through the webhook.
class FilmPurchasePending extends FilmPurchaseResult {
  const FilmPurchasePending({this.wait});

  final FilmCreditWait? wait;

  @override
  List<Object?> get props => [wait];
}

/// Bought. [filmUnlocked]: the film it was bought for is now full (a pass
/// spent on it, or Pro). [confirmed] false: the store charged it but our
/// server hasn't credited it yet; the webhook will, and the passes show on
/// the next open.
class FilmPurchaseDone extends FilmPurchaseResult {
  const FilmPurchaseDone({
    required this.isPro,
    required this.passes,
    this.filmUnlocked = false,
    this.confirmed = true,
    this.wait,
  });

  final bool isPro;
  final int passes;
  final bool filmUnlocked;
  final bool confirmed;

  /// Set when not [confirmed]: what to keep looking for.
  final FilmCreditWait? wait;

  @override
  List<Object?> get props => [isPro, passes, filmUnlocked, confirmed, wait];
}

/// What Restore found (FILM_PASSES.md §6): Pro, or passes the server
/// hadn't credited yet. Nothing found shows "No purchases found".
class FilmRestoreResult extends Equatable {
  const FilmRestoreResult({
    required this.found,
    required this.isPro,
    required this.passes,
    this.filmUnlocked = false,
  });

  final bool found;
  final bool isPro;
  final int passes;
  final bool filmUnlocked;

  @override
  List<Object?> get props => [found, isPro, passes, filmUnlocked];
}
