import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../mutations/auth_mutations.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_title.dart';
import '../widgets/password_strength_meter.dart';

/// Where a password reset link lands (#485). The link has already signed
/// the user in; the router keeps them here until the new password is saved,
/// then moves them on to Home. No back link — there is nowhere to go back to.
class SetNewPasswordPage extends ConsumerStatefulWidget {
  const SetNewPasswordPage({super.key});

  @override
  ConsumerState<SetNewPasswordPage> createState() => _SetNewPasswordPageState();
}

class _SetNewPasswordPageState extends ConsumerState<SetNewPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return context.l10n.auth_passwordRequiredSignup;
    if (password.length < 6) return context.l10n.auth_passwordTooShort;
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value != _password.text) return context.l10n.auth_passwordsMismatch;
    return null;
  }

  Future<void> _submit() async {
    setState(() => _autovalidate = AutovalidateMode.always);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    try {
      await runUpdatePassword(ref: ref, password: _password.text);
    } catch (_) {
      // The mutation's error state (ref.listen in build) shows the snackbar.
      return;
    }
    // Saving ends the recovery and the router swaps this page for Home; the
    // app-wide messenger keeps the confirmation up across that.
    if (mounted) showAppSnackbar(context, context.l10n.auth_passwordUpdated);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MutationState<void>>(updatePasswordMutation, (_, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });
    final isSaving = ref.watch(updatePasswordMutation) is MutationPending;
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidate,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.xxl),
                AuthTitle(
                  lead: l10n.auth_newPasswordTitleLead,
                  emphasis: l10n.auth_newPasswordTitleEmphasis,
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  l10n.auth_newPasswordIntro,
                  style: AppTypography.chipLabel.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AuthTextField(
                  label: l10n.auth_newPasswordLabel,
                  controller: _password,
                  obscureText: true,
                  showObscureToggle: true,
                  textInputAction: TextInputAction.next,
                  validator: _validatePassword,
                ),
                ListenableBuilder(
                  listenable: _password,
                  builder: (context, _) =>
                      PasswordStrengthMeter(password: _password.text),
                ),
                const SizedBox(height: AppSpacing.md),
                AuthTextField(
                  label: l10n.auth_confirmPasswordLabel,
                  controller: _confirmPassword,
                  obscureText: true,
                  showObscureToggle: true,
                  textInputAction: TextInputAction.done,
                  validator: _validateConfirmPassword,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.auth_saveNewPassword),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
