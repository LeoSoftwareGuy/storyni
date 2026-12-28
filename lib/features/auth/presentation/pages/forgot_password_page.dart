import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../mutations/auth_mutations.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_title.dart';
import '../widgets/reset_link_sent_card.dart';

/// "Forgot password?" from Log in (#485): asks for the email, sends a reset
/// link, then shows "Check your email". The message is the same whether or
/// not an account exists, so the screen never reveals one.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({this.initialEmail, super.key});

  /// The email already typed on Log in, if any.
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  var _autovalidate = AutovalidateMode.disabled;

  /// Set once a link was sent; the "Check your email" card replaces the form.
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return context.l10n.auth_emailRequired;
    if (!email.contains('@')) return context.l10n.auth_emailInvalid;
    return null;
  }

  Future<void> _submit() async {
    setState(() => _autovalidate = AutovalidateMode.always);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _email.text.trim();
    // The mutation's error state (ref.listen in build) shows the snackbar;
    // this catch only keeps the rethrow from reaching the zone (#155).
    try {
      await runSendPasswordReset(ref: ref, email: email);
    } catch (_) {
      return;
    }
    if (mounted) setState(() => _sentTo = email);
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(RouteNames.login);
    }
  }

  void _useDifferentEmail() => setState(() {
    _sentTo = null;
    _autovalidate = AutovalidateMode.disabled;
  });

  @override
  Widget build(BuildContext context) {
    ref.listen<MutationState<void>>(sendPasswordResetMutation, (_, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });
    final isSending = ref.watch(sendPasswordResetMutation) is MutationPending;
    final l10n = context.l10n;
    final sentTo = _sentTo;

    return Scaffold(
      body: GlassPinnedTopBar(
        bar: GlassTopBar(
          left: GlassIconButton.back(
            semanticLabel: context.l10n.common_back,
            onPressed: _backToLogin,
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
                lead: l10n.auth_forgotTitleLead,
                emphasis: l10n.auth_forgotTitleEmphasis,
              ),
              const SizedBox(height: AppSpacing.xl),
              if (sentTo != null)
                ResetLinkSentCard(
                  email: sentTo,
                  onBackToLogin: _backToLogin,
                  onUseDifferentEmail: _useDifferentEmail,
                )
              else ...[
                Text(
                  l10n.auth_forgotIntro,
                  style: AppTypography.chipLabel.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: AuthTextField(
                    label: l10n.auth_emailLabel,
                    controller: _email,
                    hintText: l10n.auth_emailHint,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: _validateEmail,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSending ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.auth_sendResetLink),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
