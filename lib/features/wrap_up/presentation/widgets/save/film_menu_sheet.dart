import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/balloon/inline_balloon.dart';
import '../../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../film/export/film_save_controller.dart';
import 'film_save_sheet.dart';

/// What the film options sheet was closed with.
enum FilmMenuAction { saveVideo }

/// The film options sheet (#617), from the player's ⋯: one row, **Save
/// video**, which reads "Saving · 42%" with the small balloon while a
/// video saves (BALLOON-LOADING.md §4). Share joins it in PR 4.
class FilmMenuSheet extends StatelessWidget {
  const FilmMenuSheet({required this.save, super.key});

  final FilmSaveController save;

  static Future<FilmMenuAction?> show(
    BuildContext context,
    FilmSaveController save,
  ) => showAppBottomSheet<FilmMenuAction>(
    context: context,
    builder: (_) => FilmMenuSheet(save: save),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.base,
        right: AppSpacing.base,
        bottom: AppSpacing.base + MediaQuery.paddingOf(context).bottom,
      ),
      child: ListenableBuilder(
        listenable: save,
        builder: (context, _) {
          final saving = save.isBusy;
          return Semantics(
            button: true,
            child: InkWell(
              key: const Key('film-menu-save-video'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(FilmMenuAction.saveVideo),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Center(
                        child: saving
                            ? const InlineBalloon()
                            : const Icon(
                                Icons.download_rounded,
                                color: AppColors.textPrimary,
                              ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        saving
                            ? context.l10n.filmSave_inlineSaving(
                                filmSavePercent(context, save.progress),
                              )
                            : context.l10n.filmSave_video,
                        style: AppTypography.filmOptionsRow,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
