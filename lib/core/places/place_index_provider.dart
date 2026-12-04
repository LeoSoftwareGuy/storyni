import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'place_index.dart';

part 'place_index_provider.g.dart';

/// The bundled place list (`tool/build_places.dart`), ~0.8 MB gzipped.
const placesAsset = 'assets/places/places.tsv.gz';

/// The offline place list, loaded once — the first time a "Where" field
/// is focused, a photo with GPS is uploaded or the country backfill runs —
/// and decoded off the UI isolate. Never a network call.
@Riverpod(keepAlive: true)
Future<PlaceIndex> placeIndex(Ref ref) async {
  final data = await rootBundle.load(placesAsset);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  return Isolate.run(() => PlaceIndex.parse(utf8.decode(gzip.decode(bytes))));
}
