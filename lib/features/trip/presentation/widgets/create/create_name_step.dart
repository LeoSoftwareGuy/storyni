import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../controllers/create_memory_controller.dart';
import '../create_memory_field.dart';
import 'create_step_header.dart';
import '../../../../../core/widgets/shake_on_change.dart';

/// Step 2 — Name (required).
class CreateNameStep extends ConsumerStatefulWidget {
  const CreateNameStep({super.key});

  @override
  ConsumerState<CreateNameStep> createState() => _CreateNameStepState();
}

class _CreateNameStepState extends ConsumerState<CreateNameStep> {
  late final _text = TextEditingController(
    text: ref.read(createMemoryControllerProvider).name,
  );
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      // A controller also notifies on focus and selection changes; only the
      // text counts (a failed Next focuses the field — that mustn't clear
      // its error).
      final controller = ref.read(createMemoryControllerProvider.notifier);
      if (_text.text != ref.read(createMemoryControllerProvider).name) {
        controller.setName(_text.text);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(createMemoryControllerProvider);
    ref.listen(createMemoryControllerProvider.select((s) => s.shakes), (_, _) {
      if (ref.read(createMemoryControllerProvider).nameError) {
        _focus.requestFocus();
      }
    });
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        22,
        AppSpacing.xs + 2,
        22,
        AppSpacing.base,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CreateStepHeader(
            eyebrow: l10n.createMemory_eyebrowName,
            title: TextSpan(
              children: [
                TextSpan(text: '${l10n.trip_createTitleLead} '),
                TextSpan(
                  text: l10n.trip_createTitleEmphasis,
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),
          ShakeOnChange(
            trigger: draft.shakes,
            child: CreateMemoryField(
              label: l10n.trip_nameLabel,
              controller: _text,
              focusNode: _focus,
              hintText: l10n.trip_nameHint,
              hasError: draft.nameError,
              valueStyle: AppTypography.screenTitle.copyWith(fontSize: 19),
              textInputAction: TextInputAction.next,
            ),
          ),
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: SizedBox(
                height: 16,
                child: draft.nameError
                    ? Text(
                        l10n.createMemory_nameError,
                        style: AppTypography.caption.copyWith(
                          letterSpacing: 0,
                          color: AppColors.accentCoral,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
