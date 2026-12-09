import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/places/place.dart';
import '../../../../core/places/place_index.dart';
import '../../../../core/places/place_index_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'create_memory_field.dart';

/// "Where did it happen?" with suggestions from the offline place list
/// (#487): cities and countries in English or Russian while typing.
/// Tapping one fills "Tallinn, Estonia" and reports the [Place]; typing
/// over it reports null again, as anything typed stays free text ("Home",
/// "Forest by the lake") that never counts as a country.
class PlaceSuggestField extends ConsumerStatefulWidget {
  const PlaceSuggestField({
    required this.label,
    required this.controller,
    required this.onPicked,
    this.hintText,
    this.trailing,
    this.textInputAction,
    this.showLabel = true,
    super.key,
  });

  final String label;

  /// See [CreateMemoryField.showLabel].
  final bool showLabel;
  final TextEditingController controller;

  /// The picked place, or null once the text is no longer it.
  final ValueChanged<Place?> onPicked;
  final String? hintText;
  final Widget? trailing;
  final TextInputAction? textInputAction;

  @override
  ConsumerState<PlaceSuggestField> createState() => _PlaceSuggestFieldState();
}

class _PlaceSuggestFieldState extends ConsumerState<PlaceSuggestField> {
  final _focusNode = FocusNode();

  /// The text a pick filled in; null while the text is typed.
  String? _pickedLabel;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rebuild);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode
      ..removeListener(_rebuild)
      ..dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onTextChanged() {
    final picked = _pickedLabel;
    if (picked != null && widget.controller.text != picked) {
      _pickedLabel = null;
      widget.onPicked(null);
    }
    _rebuild();
  }

  void _pick(PlaceIndex index, Place place, String languageCode) {
    final label = index.label(place, languageCode);
    _pickedLabel = label;
    widget.controller.value = TextEditingValue(
      text: label,
      selection: TextSelection.collapsed(offset: label.length),
    );
    widget.onPicked(place);
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final index = ref.watch(placeIndexProvider).value;
    final suggestions = index == null || !_focusNode.hasFocus
        ? const <Place>[]
        : _pickedLabel != null
        ? const <Place>[]
        : index.search(widget.controller.text, languageCode: languageCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CreateMemoryField(
          label: widget.label,
          controller: widget.controller,
          focusNode: _focusNode,
          hintText: widget.hintText,
          textInputAction: widget.textInputAction,
          trailing: widget.trailing,
          showLabel: widget.showLabel,
        ),
        if (index != null && suggestions.isNotEmpty)
          _SuggestionList(
            index: index,
            places: suggestions,
            languageCode: languageCode,
            onTap: (place) => _pick(index, place, languageCode),
          ),
      ],
    );
  }
}

class _SuggestionList extends StatelessWidget {
  const _SuggestionList({
    required this.index,
    required this.places,
    required this.languageCode,
    required this.onTap,
  });

  final PlaceIndex index;
  final List<Place> places;
  final String languageCode;
  final ValueChanged<Place> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('place-suggestions'),
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, place) in places.indexed)
            _SuggestionRow(
              key: Key('place-suggestion-$i'),
              place: place,
              country: place.isCity
                  ? index.country(place.countryCode)?.name(languageCode)
                  : null,
              languageCode: languageCode,
              onTap: () => onTap(place),
            ),
        ],
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.place,
    required this.country,
    required this.languageCode,
    required this.onTap,
    super.key,
  });

  final Place place;
  final String? country;
  final String languageCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        // ≥ 44 pt targets.
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                place.isCity ? Icons.place_outlined : Icons.public,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  place.name(languageCode),
                  style: AppTypography.bodyInput,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (country != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    country!,
                    style: AppTypography.chipLabel.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
