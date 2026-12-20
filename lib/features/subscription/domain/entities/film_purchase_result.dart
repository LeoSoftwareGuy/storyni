import 'package:equatable/equatable.dart';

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
  const FilmPurchasePending();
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
  });

  final bool isPro;
  final int passes;
  final bool filmUnlocked;
  final bool confirmed;

  @override
  List<Object?> get props => [isPro, passes, filmUnlocked, confirmed];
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
