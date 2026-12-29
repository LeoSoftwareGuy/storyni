import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/photo/data/services/photo_compressor.dart';
import 'package:traviato/features/photo/data/services/small_photo_copies.dart';
import 'package:traviato/features/photo/data/services/small_photo_store.dart';

class _FakeStore implements SmallPhotoStore {
  _FakeStore({this.toDescribe = const [], Set<String>? files})
    : files = files ?? {};

  final List<String> toDescribe;
  final Set<String> files;
  final downloads = <String>[];
  final failing = <String>{};
  int _running = 0;
  int mostAtOnce = 0;
  bool offline = false;

  @override
  Future<List<String>> pathsToDescribe(String tripId) async =>
      offline ? throw Exception('offline') : toDescribe;

  @override
  Future<Set<String>> filesBeside(String storagePath) async => {...files};

  @override
  Future<Uint8List> download(String storagePath) async {
    downloads.add(storagePath);
    _running++;
    if (_running > mostAtOnce) mostAtOnce = _running;
    await Future<void>.delayed(Duration.zero);
    _running--;
    if (failing.contains(storagePath)) throw Exception('gone');
    return Uint8List(8);
  }

  @override
  Future<void> upload(String storagePath, Uint8List bytes) async {
    if (failing.contains(storagePath)) throw Exception('refused');
    files.add(storagePath);
  }
}

class _FakeCompressor extends PhotoCompressor {
  @override
  Future<Uint8List> smallCopy(Uint8List bytes) async => Uint8List(1);
}

SmallPhotoCopies _copies(_FakeStore store) =>
    SmallPhotoCopies(store: store, compressor: _FakeCompressor());

void main() {
  test('an uploaded photo gets its copy', () async {
    final store = _FakeStore();
    await _copies(store).make('u/t/a.jpg', Uint8List(8));
    expect(store.files, {'u/t/a.small.jpg'});
  });

  test('a failed copy never fails the photo', () async {
    final store = _FakeStore()..failing.add('u/t/a.small.jpg');
    await _copies(store).make('u/t/a.jpg', Uint8List(8));
    expect(store.files, isEmpty);
  });

  test('only missing copies are made, once', () async {
    final store = _FakeStore(
      toDescribe: ['u/t/a.jpg', 'u/t/b.jpg'],
      files: {'u/t/a.jpg', 'u/t/a.small.jpg', 'u/t/b.jpg'},
    );
    await _copies(store).makeMissing('t');
    expect(store.downloads, ['u/t/b.jpg']);
    expect(store.files, contains('u/t/b.small.jpg'));

    await _copies(store).makeMissing('t');
    expect(store.downloads, hasLength(1));
  });

  test('one bad photo leaves the others, four at once at most', () async {
    final paths = [for (var i = 0; i < 12; i++) 'u/t/$i.jpg'];
    final store = _FakeStore(toDescribe: paths)..failing.add(paths[2]);
    await _copies(store).makeMissing('t');
    expect(store.files, hasLength(11));
    expect(store.mostAtOnce, 4);
  });

  test('offline, the film still goes on', () async {
    await _copies(_FakeStore()..offline = true).makeMissing('t');
  });

  test('512 on the long side, never enlarged', () {
    expect(smallPhotoSize(2048, 1536), (width: 512, height: 384));
    expect(smallPhotoSize(1152, 2048), (width: 288, height: 512));
    expect(smallPhotoSize(300, 200), (width: 300, height: 200));
    expect(smallPhotoSize(4000, 2), (width: 512, height: 1));
  });
}
