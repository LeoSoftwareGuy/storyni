import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/router/app_router.dart';
import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../controllers/auth_controller.dart';
import '../controllers/auth_link_failure_controller.dart';
import '../controllers/auth_state.dart';

/// Shows a friendly snackbar when an email confirmation link (#157) or a
/// password reset link (#485) fails.
/// Sits in `MaterialApp.router`'s `builder` — above the router's Navigator
/// but inside the app's ScaffoldMessenger — so it catches the failure on
/// whichever screen is up, including the splash on a cold start.
class AuthLinkFailureListener extends ConsumerWidget {
  const AuthLinkFailureListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AuthLinkFailure?>(authLinkFailureControllerProvider, (
      _,
      failure,
    ) {
      if (failure == null) return;
      ref.read(authLinkFailureControllerProvider.notifier).clear();
      // A signed-in user tapping a stale link only needs the explanation;
      // the shortcut is for someone left on the guest screens — "Log in",
      // or "Send a new link" for a reset link (#485).
      final isSignedOut =
          ref.read(authControllerProvider).status == AuthStatus.unauthenticated;
      final isReset = failure is PasswordResetLinkFailure;
      showAppSnackbar(
        context,
        presentationFailureMessage(failure, context.l10n),
        kind: AppSnackbarKind.error,
        actionLabel: !isSignedOut
            ? null
            : isReset
            ? context.l10n.auth_sendNewLink
            : context.l10n.auth_logIn,
        onAction: isSignedOut
            ? () => ref
                  .read(routerProvider)
                  .goNamed(
                    isReset ? RouteNames.forgotPassword : RouteNames.login,
                  )
            : null,
      );
    });
    return child;
  }
}
