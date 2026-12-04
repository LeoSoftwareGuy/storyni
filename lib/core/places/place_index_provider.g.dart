// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_index_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The offline place list, loaded once — the first time a "Where" field
/// is focused, a photo with GPS is uploaded or the country backfill runs —
/// and decoded off the UI isolate. Never a network call.

@ProviderFor(placeIndex)
final placeIndexProvider = PlaceIndexProvider._();

/// The offline place list, loaded once — the first time a "Where" field
/// is focused, a photo with GPS is uploaded or the country backfill runs —
/// and decoded off the UI isolate. Never a network call.

final class PlaceIndexProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlaceIndex>,
          PlaceIndex,
          FutureOr<PlaceIndex>
        >
    with $FutureModifier<PlaceIndex>, $FutureProvider<PlaceIndex> {
  /// The offline place list, loaded once — the first time a "Where" field
  /// is focused, a photo with GPS is uploaded or the country backfill runs —
  /// and decoded off the UI isolate. Never a network call.
  PlaceIndexProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeIndexProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeIndexHash();

  @$internal
  @override
  $FutureProviderElement<PlaceIndex> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<PlaceIndex> create(Ref ref) {
    return placeIndex(ref);
  }
}

String _$placeIndexHash() => r'cfb7aed2c11592804a8c28ead7cfe24d28df4ddf';
