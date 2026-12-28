import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../mutations/auth_mutations.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_title.dart';
import '../widgets/confirm_email_card.dart';
import '../widgets/password_strength_meter.dart';
import '../widgets/social_sign_in_buttons.dart';

enum AuthMode { login, signup }

/// Single auth screen with a segmented Create account / Log in toggle,
/// replacing the old separate LoginPage/RegisterPage.
/// `docs/design/README.md` § 2.
class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({required this.initialMode, super.key});

  final AuthMode initialMode;

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  var _autovalidate = AutovalidateMode.disabled;
  late var _mode = widget.initialMode;

  /// Set after a signup that still needs email confirmation (#162); while
  /// set, the "Check your inbox" card replaces the toggle, form and social
  /// buttons.
  String? _pendingConfirmationEmail;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  bool get _isSignup => _mode == AuthMode.signup;

  String? _validateName(String? value) {
    if ((value ?? '').trim().isEmpty) return context.l10n.auth_nameRequired;
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return context.l10n.auth_emailRequired;
    if (!email.contains('@')) return context.l10n.auth_emailInvalid;
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return _isSignup
          ? context.l10n.auth_passwordRequiredSignup
          : context.l10n.auth_passwordRequiredLogin;
    }
    if (password.length < 6) return context.l10n.auth_passwordTooShort;
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (!_isSignup) return null;
    if (value != _password.text) return context.l10n.auth_passwordsMismatch;
    return null;
  }

  Future<void> _submit() async {
    setState(() => _autovalidate = AutovalidateMode.always);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // The mutation's own error state (via ref.listen in build) already
    // surfaces a failure as a snackbar — this just stops the mutation's
    // rethrow from also reaching the zone as an unhandled Future error
    // (guidelines doc 06, #155). Same pattern as ProfilePage._logout.
    try {
      if (_isSignup) {
        final email = _email.text.trim();
        final result = await runSignup(
          ref: ref,
          email: email,
          password: _password.text,
          username: _name.text.trim(),
        );
        // With a session the router takes over; without one nothing else
        // would change on screen, so show the confirmation state (#162).
        if (mounted && result.needsEmailConfirmation) {
          setState(() => _pendingConfirmationEmail = email);
        }
      } else {
        await runLogin(
          ref: ref,
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } catch (_) {
      return;
    }
  }

  void _backToLogin() {
    // The email field keeps its text, so log-in arrives prefilled.
    _password.clear();
    _confirmPassword.clear();
    setState(() {
      _pendingConfirmationEmail = null;
      _mode = AuthMode.login;
      _autovalidate = AutovalidateMode.disabled;
    });
  }

  void _openForgotPassword() {
    final email = _email.text.trim();
    context.pushNamed(
      RouteNames.forgotPassword,
      queryParameters: {if (email.isNotEmpty) RouteQuery.email: email},
    );
  }

  void _useDifferentEmail() => setState(() => _pendingConfirmationEmail = null);

  @override
  Widget build(BuildContext context) {
    final pendingEmail = _pendingConfirmationEmail;
    final mutation = _isSignup ? signupMutation : loginMutation;
    ref.listen<MutationState<void>>(mutation, (previous, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });
    final isLoading = ref.watch(mutation) is MutationPending;

    return Scaffold(
      body: GlassPinnedTopBar(
        bar: GlassTopBar(
          left: GlassIconButton.back(
            semanticLabel: context.l10n.common_back,
            onPressed: () => context.goNamed(RouteNames.guestLanding),
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            GlassTopBar.heightOf(context) + AppSpacing.xl,
            AppSpacing.lg,
            MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthTitle(
                lead: context.l10n.auth_titleLead,
                emphasis: context.l10n.auth_titleEmphasis,
              ),
              const SizedBox(height: AppSpacing.xl),
              if (pendingEmail != null)
                ConfirmEmailCard(
                  email: pendingEmail,
                  onBackToLogin: _backToLogin,
                  onUseDifferentEmail: _useDifferentEmail,
                )
              else ...[
                _ModeToggle(
                  mode: _mode,
                  onChanged: (mode) => setState(() => _mode = mode),
                ),
                const SizedBox(height: AppSpacing.lg),
                Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: Column(
                    children: [
                      if (_isSignup) ...[
                        AuthTextField(
                          label: context.l10n.auth_nameLabel,
                          controller: _name,
                          hintText: context.l10n.auth_nameHint,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: _validateName,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AuthTextField(
                        label: context.l10n.auth_emailLabel,
                        controller: _email,
                        hintText: context.l10n.auth_emailHint,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AuthTextField(
                        label: context.l10n.auth_passwordLabel,
                        controller: _password,
                        obscureText: true,
                        showObscureToggle: true,
                        textInputAction: _isSignup
                            ? TextInputAction.next
                            : TextInputAction.done,
                        validator: _validatePassword,
                      ),
                      if (!_isSignup)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            key: const Key('forgot-password-link'),
                            onPressed: _openForgotPassword,
                            child: Text(context.l10n.auth_forgotPassword),
                          ),
                        ),
                      if (_isSignup)
                        ListenableBuilder(
                          listenable: _password,
                          builder: (context, _) =>
                              PasswordStrengthMeter(password: _password.text),
                        ),
                      if (_isSignup) ...[
                        const SizedBox(height: AppSpacing.md),
                        AuthTextField(
                          label: context.l10n.auth_confirmPasswordLabel,
                          controller: _confirmPassword,
                          obscureText: true,
                          showObscureToggle: true,
                          textInputAction: TextInputAction.done,
                          validator: _validateConfirmPassword,
                        ),
                      ],
                      // In log-in mode the Forgot password link above
                      // already spaces the button.
                      SizedBox(
                        height: _isSignup ? AppSpacing.lg : AppSpacing.xs,
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isSignup
                                      ? context.l10n.auth_createMyAccount
                                      : context.l10n.auth_logIn,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SocialSignInButtons(),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final AuthMode mode;
  final ValueChanged<AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeSegment(
              label: context.l10n.auth_createAccount,
              selected: mode == AuthMode.signup,
              onTap: () => onChanged(AuthMode.signup),
            ),
          ),
          Expanded(
            child: _ModeSegment(
              label: context.l10n.auth_logIn,
              selected: mode == AuthMode.login,
              onTap: () => onChanged(AuthMode.login),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _segmentRadius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: _segmentRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: _segmentRadius,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.buttonLabel.copyWith(
            fontSize: 13,
            color: selected ? AppColors.background : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
