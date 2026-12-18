import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// The mark on a timeline tile of a photo set to "Don't show" (#577, spec
/// §3): a 26 px circle, `#07091A` at .72, with a 14 px eye-slash. A photo in
/// the film has no badge at all.
class ExcludedPhotoMarker extends StatelessWidget {
  const ExcludedPhotoMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('journal-photo-excluded-marker'),
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.tint(const Color(0xFF07091A), .72),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.visibility_off_outlined,
        size: 14,
        color: AppColors.textSecondary,
      ),
    );
  }
}

/// The tile's picture for a photo left out of the film: opacity .55 and
/// saturation .55 (spec §3).
class ExcludedPhotoFilter extends StatelessWidget {
  const ExcludedPhotoFilter({required this.child, super.key});

  final Widget child;

  // Saturation matrix for s = .55 (Rec. 709 luma weights).
  static const _s = .55;
  static const _matrix = <double>[
    .2126 + .7874 * _s, .7152 * (1 - _s), .0722 * (1 - _s), 0, 0, //
    .2126 * (1 - _s), .7152 + .2848 * _s, .0722 * (1 - _s), 0, 0, //
    .2126 * (1 - _s), .7152 * (1 - _s), .0722 + .9278 * _s, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: .55,
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix(_matrix),
        child: child,
      ),
    );
  }
}
