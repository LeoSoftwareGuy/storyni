// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'password_recovery_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the user came in through a password reset link and still has to
/// set a new password (#485). The router holds a signed-in user on the Set
/// new password screen while this is `true`. `keepAlive` so a link handled
/// on a cold start — before the first frame — is still known.

@ProviderFor(PasswordRecoveryController)
final passwordRecoveryControllerProvider =
    PasswordRecoveryControllerProvider._();

/// Whether the user came in through a password reset link and still has to
/// set a new password (#485). The router holds a signed-in user on the Set
/// new password screen while this is `true`. `keepAlive` so a link handled
/// on a cold start — before the first frame — is still known.
final class PasswordRecoveryControllerProvider
    extends $NotifierProvider<PasswordRecoveryController, bool> {
  /// Whether the user came in through a password reset link and still has to
  /// set a new password (#485). The router holds a signed-in user on the Set
  /// new password screen while this is `true`. `keepAlive` so a link handled
  /// on a cold start — before the first frame — is still known.
  PasswordRecoveryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'passwordRecoveryControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordRecoveryControllerHash();

  @$internal
  @override
  PasswordRecoveryController create() => PasswordRecoveryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$passwordRecoveryControllerHash() =>
    r'0000000000000000000000000000000000000485';

/// Whether the user came in through a password reset link and still has to
/// set a new password (#485). The router holds a signed-in user on the Set
/// new password screen while this is `true`. `keepAlive` so a link handled
/// on a cold start — before the first frame — is still known.

abstract class _$PasswordRecoveryController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
