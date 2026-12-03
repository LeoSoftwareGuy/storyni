import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../providers/auth_providers.dart';

part 'password_recovery_controller.g.dart';

/// Whether the user came in through a password reset link and still has to
/// set a new password (#485). The router holds a signed-in user on the Set
/// new password screen while this is `true`. `keepAlive` so a link handled
/// on a cold start — before the first frame — is still known.
@Riverpod(keepAlive: true)
class PasswordRecoveryController extends _$PasswordRecoveryController {
  @override
  bool build() {
    final sub = ref
        .watch(authRepositoryProvider)
        .onPasswordRecovery
        .listen((isRecovering) => state = isRecovering);
    ref.onDispose(sub.cancel);
    return false;
  }
}
