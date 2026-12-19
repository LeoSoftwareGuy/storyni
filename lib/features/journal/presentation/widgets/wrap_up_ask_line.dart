import '../../../../core/l10n/context_l10n.dart';
import '../controllers/journal_state.dart';

/// The explainer's `{ask}` line — "Add 2 more photos to unlock it." — in
/// the UI language, or `null` while the wrap-up isn't locked. With photos
/// set to "Don't show" it says so, as they don't count (#596): "Add 3 more
/// photos for the film (5 set to Don't show)."
String? wrapUpAskLine(AppLocalizations l10n, JournalState state) {
  final missing = state.wrapUpMissing;
  if (missing == null) return null;
  final hidden = missing.hiddenPhotos;
  if (missing.missingPhotos > 0 && hidden > 0) {
    return missing.needsNote
        ? l10n.journal_wrapUpAskPhotosAndNoteHidden(
            missing.missingPhotos,
            hidden,
          )
        : l10n.journal_wrapUpAskPhotosHidden(missing.missingPhotos, hidden);
  }
  if (missing.missingPhotos > 0 && missing.needsNote) {
    return l10n.journal_wrapUpAskPhotosAndNote(missing.missingPhotos);
  }
  if (missing.missingPhotos > 0) {
    return l10n.journal_wrapUpAskPhotos(missing.missingPhotos);
  }
  return l10n.journal_wrapUpAskNote;
}
