import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The photo view's note area (#577, spec §1 `PhotoNote`): empty, a dashed
/// card with a placeholder; filled, a card with the note's first lines and
/// an "✎ Edit" link. The whole card opens the editor.
class PhotoNoteCard extends StatelessWidget {
  const PhotoNoteCard({
    required this.note,
    required this.maxLines,
    required this.onTap,
    super.key,
  });

  /// The photo's note text; `null` or blank shows the empty card.
  final String? note;

  /// 3, or 2 on a small phone.
  final int maxLines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = note?.trim() ?? '';
    final isEmpty = text.isEmpty;
    final label = isEmpty ? l10n.photoView_notePlaceholder : text;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: isEmpty ? label : '${l10n.photoView_noteEdit}: $text',
      onTap: onTap,
      child: GestureDetector(
        key: const Key('photo-note-card'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: isEmpty
              ? CustomPaint(
                  painter: _DashedBorderPainter(
                    color: AppColors.tint(AppColors.textSecondary, .16),
                    radius: 16,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        key: const Key('photo-note-placeholder'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.serif(
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            text,
                            key: const Key('photo-note-text'),
                            maxLines: maxLines,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.serif(
                              fontSize: 16,
                              height: 1.5,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '✎ ${l10n.photoView_noteEdit}',
                          key: const Key('photo-note-edit'),
                          style: AppTypography.chipLabel.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A 1 px dashed rounded border.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 5), paint);
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
