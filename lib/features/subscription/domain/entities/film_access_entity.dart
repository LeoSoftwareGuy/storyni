import 'package:equatable/equatable.dart';

/// Whether a memory's film plays whole or as a preview (#600,
/// docs/pricing-model.md): full once it's unlocked (the first free film,
/// a Film pass, Pro, or a memory from before Film passes) or while Pro is
/// active; else a preview to the end of chapter 1. Plus what the end card
/// needs: how many passes the user has.
class FilmAccessEntity extends Equatable {
  const FilmAccessEntity({
    required this.isFull,
    this.passes = 0,
    this.isProActive = false,
  });

  final bool isFull;

  /// The Film pass balance (a refund may leave it below 0; shown as 0).
  final int passes;
  final bool isProActive;

  bool get hasPasses => passes > 0;

  @override
  List<Object?> get props => [isFull, passes, isProActive];
}
