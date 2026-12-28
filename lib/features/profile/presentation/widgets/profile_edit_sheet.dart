import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../trip/presentation/widgets/create_memory_field.dart';
import '../controllers/profile_controller.dart';
import '../mutations/profile_mutations.dart';
import 'avatar_upload_tile.dart';

/// Username + bio + avatar (`docs/design/README.md` § 11's "Edit" entry
/// point). No editing UI beyond these three fields — matches the sheet's
/// scope in issue #96.
class ProfileEditSheet extends ConsumerStatefulWidget {
  const ProfileEditSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showAppBottomSheet<void>(
      context: context,
      builder: (context) => const ProfileEditSheet(),
    );
  }

  @override
  ConsumerState<ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends ConsumerState<ProfileEditSheet> {
  late final TextEditingController _username;
  late final TextEditingController _bio;
  final _bioFocus = FocusNode();
  final _bioKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileControllerProvider).value?.profile;
    _username = TextEditingController(text: profile?.username ?? '');
    _bio = TextEditingController(text: profile?.bio ?? '');
    _bioFocus.addListener(_keepBioVisible);
  }

  @override
  void dispose() {
    _username.dispose();
    _bio.dispose();
    _bioFocus.dispose();
    super.dispose();
  }

  /// Scrolls the bio field above the keyboard once the sheet has laid out
  /// for it (#574); runs on focus and again whenever the keyboard resizes.
  void _keepBioVisible() {
    if (!_bioFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _bioKey.currentContext;
      if (!mounted || context == null || !_bioFocus.hasFocus) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 150),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _dismissKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _saveUsername() async {
    _dismissKeyboard();
    final value = _username.text.trim();
    if (value.isEmpty) return;
    try {
      await runUpdateProfile(ref: ref, username: value);
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  Future<void> _saveBio() async {
    _dismissKeyboard();
    try {
      await runUpdateProfile(ref: ref, bio: _bio.text.trim());
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  Future<void> _uploadAvatar(Uint8List bytes) async {
    try {
      await runUploadAvatar(ref: ref, bytes: bytes);
    } catch (_) {
      // Surfaced via the mutation error listener below.
    }
  }

  @override
  Widget build(BuildContext context) {
    for (final mutation in [updateProfileMutation, uploadAvatarMutation]) {
      ref.listen<MutationState<dynamic>>(mutation, (previous, next) {
        if (next is MutationError) {
          showErrorSnackbar(
            context,
            message: presentationFailureMessage(next.error, context.l10n),
          );
        }
      });
    }

    final profile = ref.watch(profileControllerProvider).value?.profile;
    _keepBioVisible();

    // The sheet lifts its fields above the keyboard and scrolls the focused
    // one into view (#574); a tap outside a field, Done, or Save closes it.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _dismissKeyboard,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.profile_editTitle,
                      style: AppTypography.screenTitle.copyWith(fontSize: 21),
                    ),
                  ),
                  GlassTextButton(
                    label: context.l10n.common_done,
                    isPrimary: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: AvatarUploadTile(
                  avatarUrl: profile?.avatarUrl,
                  username: profile?.username,
                  onPicked: _uploadAvatar,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              CreateMemoryField(
                label: context.l10n.profile_nameLabel,
                controller: _username,
                trailing: TextButton(
                  onPressed: _saveUsername,
                  child: Text(context.l10n.common_save),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              CreateMemoryField(
                key: _bioKey,
                focusNode: _bioFocus,
                label: context.l10n.profile_bioLabel,
                controller: _bio,
                maxLines: 3,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                hintText: context.l10n.profile_bioHint,
                trailing: TextButton(
                  onPressed: _saveBio,
                  child: Text(context.l10n.common_save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
