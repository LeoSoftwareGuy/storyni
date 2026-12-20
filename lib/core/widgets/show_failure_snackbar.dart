import 'package:flutter/material.dart';

import '../errors/failure_message.dart';
import '../l10n/context_l10n.dart';
import 'app_snackbar.dart';

/// Shows a `MutationError`/`AsyncError` as a one-shot error snackbar. There
/// is no plan-limit upsell any more: the journal is free and unlimited
/// (#600), and the film's unlock lives in the film player.
void showFailureSnackbar(BuildContext context, Object error) {
  showAppSnackbar(
    context,
    presentationFailureMessage(error, context.l10n),
    kind: AppSnackbarKind.error,
  );
}
