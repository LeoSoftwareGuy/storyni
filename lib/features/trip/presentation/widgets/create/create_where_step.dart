import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../controllers/create_memory_controller.dart';
import '../place_suggest_field.dart';
import 'create_step_header.dart';

/// Step 3 — Where (optional), with the offline place suggestions (#487).
class CreateWhereStep extends ConsumerStatefulWidget {
  const CreateWhereStep({super.key});

  @override
  ConsumerState<CreateWhereStep> createState() => _CreateWhereStepState();
}

class _CreateWhereStepState extends ConsumerState<CreateWhereStep> {
  late final _text = TextEditingController(
    text: ref.read(createMemoryControllerProvider).destination,
  );

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      final controller = ref.read(createMemoryControllerProvider.notifier);
      if (_text.text != ref.read(createMemoryControllerProvider).destination) {
        controller.setDestination(_text.text);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
            eyebrow: l10n.createMemory_eyebrowWhere,
            title: TextSpan(text: l10n.createMemory_whereTitle),
            subtitle: l10n.createMemory_whereSub,
          ),
          PlaceSuggestField(
            label: l10n.trip_whereLabel,
            controller: _text,
            hintText: l10n.trip_whereHint,
            textInputAction: TextInputAction.done,
            onPicked: (place) => ref
                .read(createMemoryControllerProvider.notifier)
                .setPlace(place, _text.text),
            trailing: const Icon(
              Icons.my_location,
              color: AppColors.primary,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }
}
