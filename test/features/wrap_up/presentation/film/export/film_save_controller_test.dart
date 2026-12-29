import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_save_controller.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_save_files.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';

class _Encoder implements FilmVideoEncoder {
  FilmPhotoAccess access = FilmPhotoAccess.granted;
  FilmPhotoAccess afterRequest = FilmPhotoAccess.granted;
  int free = 10 << 30;
  bool savesToPhotos = true;
  int frames = 0;
  int starts = 0;
  final saved = <String>[];
  String? startedPath;

  /// Frame at which addFrame waits on [hold].
  int? holdAt;
  Completer<void>? hold;

  /// Frame at which the encoder stalls.
  int? stallAt;

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int bitrate,
    required double length,
    FilmTrack? track,
  }) async {
    starts++;
    frames = 0;
    startedPath = path;
    File(path).writeAsStringSync('partial');
  }

  @override
  Future<void> addFrame(ByteData rgba) async {
    if (frames == stallAt) {
      throw const FilmExportStall('video encoder', 'took no frame for 30 s');
    }
    if (frames == holdAt) await hold!.future;
    frames++;
  }

  @override
  Future<int> finish() async => 1000;

  @override
  Future<void> cancel() async {}

  @override
  Future<FilmDeviceState> deviceState() async => const FilmDeviceState(
    thermal: 0,
    lowPower: false,
    memoryMb: 100,
    model: 'iPhone18,2',
  );

  @override
  Future<bool> saveToPhotos(String path) async {
    saved.add(path);
    return savesToPhotos;
  }

  @override
  Future<FilmPhotoAccess> photoAccess({bool request = false}) async {
    if (request && access == FilmPhotoAccess.undetermined) {
      access = afterRequest;
    }
    return access;
  }

  bool settingsOpened = false;

  @override
  Future<void> openSettings() async => settingsOpened = true;

  @override
  Future<int> freeSpace() async => free;

  final shared = <String>[];

  /// Holds the share sheet open until completed.
  Completer<bool>? shareSheet;

  @override
  Future<bool> share(String path) async {
    shared.add(path);
    // The file must still be there while the share sheet has it.
    expect(File(path).existsSync(), isTrue);
    return shareSheet?.future ?? Future.value(true);
  }
}

/// Notes how a save's folder is deleted.
class _RecordingFiles extends FilmSaveFiles {
  _RecordingFiles(super.root);

  final calls = <String>[];

  @override
  Future<void> delete(String path) {
    calls.add('delete');
    return super.delete(path);
  }

  @override
  void deleteSync(String path) {
    calls.add('deleteSync');
    super.deleteSync(path);
  }
}

/// A 0.2 s film: 12 frames at 60 fps.
FilmFrameSource _film() => FilmFrameSource(
  template: 'test',
  length: 0.2,
  paint: (canvas, t) => canvas.drawRect(
    const Rect.fromLTWH(0, 0, 10, 10),
    Paint()..color = const Color(0xFFFF0000),
  ),
);

void main() {
  late Directory root;
  late _Encoder encoder;
  late FilmSaveController save;
  late List<String> tracked;

  setUp(() {
    root = Directory.systemTemp.createTempSync('film_save_test');
    encoder = _Encoder();
    tracked = [];
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  FilmSaveController make() => FilmSaveController(
    encoder: encoder,
    files: FilmSaveFiles(Directory('${root.path}/film_save')),
    makeExport: (source) => FilmExportSpike(source, encoder: encoder),
    keepAwake: ({required awake}) async {},
    onSaved: () => tracked.add('saved'),
    onShared: () => tracked.add('shared'),
  );

  bool leftovers() {
    final dir = Directory('${root.path}/film_save');
    return dir.existsSync() && dir.listSync().isNotEmpty;
  }

  testWidgets('saves the film to Photos, then deletes the file on close', (
    tester,
  ) async {
    await tester.runAsync(() async {
      save = make();
      addTearDown(save.dispose);
      final progress = <double>[];
      save.addListener(() => progress.add(save.progress));

      await save.save(_film(), title: 'Lapland: trip / 2026');

      expect(save.phase, FilmSavePhase.saved);
      expect(save.progress, 1);
      expect(encoder.frames, 12);
      expect(encoder.saved, hasLength(1));
      expect(
        encoder.saved.single,
        endsWith('/Storyni – Lapland trip 2026.mp4'),
      );
      // Progress only goes up, frame by frame.
      for (var i = 1; i < progress.length; i++) {
        expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
      }
      // Kept for Share in this session until the sheet closes.
      expect(save.savedPath, encoder.saved.single);
      expect(leftovers(), isTrue);

      await save.close();
      expect(save.phase, FilmSavePhase.idle);
      expect(leftovers(), isFalse);
    });
  });

  testWidgets('Share: the saved file, kept until Done (#617 PR 4)', (
    tester,
  ) async {
    await tester.runAsync(() async {
      save = make();
      addTearDown(save.dispose);
      await save.save(_film(), title: 'Lapland');
      final path = save.savedPath!;

      encoder.shareSheet = Completer<bool>();
      final sharing = save.share();
      expect(save.isSharing, isTrue);
      // A second tap while the sheet is open does nothing.
      await save.share();
      // Done waits for the share sheet: the file stays.
      await save.close();
      expect(save.phase, FilmSavePhase.saved);
      expect(File(path).existsSync(), isTrue);

      expect(tracked, ['saved']);
      encoder.shareSheet!.complete(true);
      await sharing;
      expect(save.isSharing, isFalse);
      expect(encoder.shared, [path]);
      expect(tracked, ['saved', 'shared']);
      // Still Saved: share again, or Done.
      expect(save.phase, FilmSavePhase.saved);
      // A share sheet closed without sending isn't a share.
      encoder.shareSheet = Completer<bool>()..complete(false);
      await save.share();
      expect(encoder.shared, [path, path]);
      expect(tracked, ['saved', 'shared']);

      await save.close();
      expect(save.phase, FilmSavePhase.idle);
      expect(leftovers(), isFalse);
      // Nothing to share once closed.
      await save.share();
      expect(encoder.shared, hasLength(2));
    });
  });

  testWidgets('asks for Photos access first; no access, no export', (
    tester,
  ) async {
    await tester.runAsync(() async {
      encoder
        ..access = FilmPhotoAccess.undetermined
        ..afterRequest = FilmPhotoAccess.denied;
      save = make();
      addTearDown(save.dispose);

      await save.save(_film(), title: 'Lapland');
      expect(save.phase, FilmSavePhase.noPermission);
      expect(encoder.starts, 0);

      await save.openSettings();
      expect(encoder.settingsOpened, isTrue);

      // Back from Settings with access on: it starts by itself.
      encoder.access = FilmPhotoAccess.granted;
      save.didChangeAppLifecycleState(AppLifecycleState.resumed);
      for (var i = 0; i < 200 && save.phase != FilmSavePhase.saved; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(save.phase, FilmSavePhase.saved);
    });
  });

  test('needs twice the video in free space, and at least 300 MB', () {
    // 75 s at 12 Mbps + 128 kbps music ≈ 113.7 MB.
    expect(FilmSaveController.estimateBytes(75), 113700000);
    // Twice that is 227 MB: under the 300 MB floor.
    expect(FilmSaveController.requiredBytes(75), 300 * 1024 * 1024);
    expect(FilmSaveController.requiredBytes(5), 300 * 1024 * 1024);
    expect(FilmSaveController.requiredBytes(200), 2 * 303200000);
  });

  testWidgets('not enough space: says how much to free, writes nothing', (
    tester,
  ) async {
    await tester.runAsync(() async {
      encoder.free = 100 * 1024 * 1024;
      save = make();
      addTearDown(save.dispose);

      await save.save(_film(), title: 'Lapland');
      expect(save.phase, FilmSavePhase.noSpace);
      // 300 MB needed, 100 free: 200, rounded up to 50.
      expect(save.spaceMb, 200);
      expect(encoder.starts, 0);
      expect(leftovers(), isFalse);

      // Space freed: Try again saves.
      encoder.free = 10 << 30;
      await save.retry();
      expect(save.phase, FilmSavePhase.saved);
    });
  });

  testWidgets('dispose deletes a saved video before it returns (#654)', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final files = _RecordingFiles(Directory('${root.path}/film_save'));
      save = FilmSaveController(
        encoder: encoder,
        files: files,
        makeExport: (source) => FilmExportSpike(source, encoder: encoder),
        keepAwake: ({required awake}) async {},
      );
      await save.save(_film(), title: 'Lapland');
      expect(leftovers(), isTrue);

      // Gone at once, with nothing left deleting in the background: the
      // group's tearDown deletes the same folder right after (#654).
      save.dispose();
      expect(files.calls, ['deleteSync']);
      expect(leftovers(), isFalse);
    });
  });

  testWidgets('to the background mid-save: paused, the file deleted, and '
      'Continue starts again from 0', (tester) async {
    await tester.runAsync(() async {
      encoder
        ..holdAt = 5
        ..hold = Completer<void>();
      save = make();
      addTearDown(save.dispose);

      final saving = save.save(_film(), title: 'Lapland');
      for (var i = 0; i < 200 && encoder.frames < 5; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(save.phase, FilmSavePhase.saving);
      expect(save.progress, greaterThan(0));

      save.didChangeAppLifecycleState(AppLifecycleState.hidden);
      expect(save.phase, FilmSavePhase.paused);
      encoder.hold!.complete();
      await saving;
      expect(save.phase, FilmSavePhase.paused);
      expect(encoder.saved, isEmpty);
      expect(leftovers(), isFalse);

      encoder.holdAt = null;
      await save.retry();
      expect(encoder.starts, 2);
      expect(encoder.frames, 12);
      expect(save.phase, FilmSavePhase.saved);
    });
  });

  testWidgets('a stalled export fails cleanly', (tester) async {
    await tester.runAsync(() async {
      encoder.stallAt = 3;
      save = make();
      addTearDown(save.dispose);

      await save.save(_film(), title: 'Lapland');
      expect(save.phase, FilmSavePhase.failed);
      expect(encoder.saved, isEmpty);
      expect(leftovers(), isFalse);
    });
  });

  testWidgets('Cancel stops the export and deletes its file', (tester) async {
    await tester.runAsync(() async {
      encoder
        ..holdAt = 4
        ..hold = Completer<void>();
      save = make();
      addTearDown(save.dispose);

      final saving = save.save(_film(), title: 'Lapland');
      for (var i = 0; i < 200 && encoder.frames < 4; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await save.cancel();
      expect(save.phase, FilmSavePhase.idle);
      encoder.hold!.complete();
      await saving;
      expect(save.phase, FilmSavePhase.idle);
      expect(encoder.saved, isEmpty);
      expect(leftovers(), isFalse);
    });
  });

  testWidgets('a film with no frames to offer fails', (tester) async {
    await tester.runAsync(() async {
      save = make();
      addTearDown(save.dispose);
      await save.save(null, title: 'Lapland');
      expect(save.phase, FilmSavePhase.failed);
    });
  });

  group('FilmSaveFiles', () {
    test('names the file after the memory, safe for a file system', () {
      expect(
        FilmSaveFiles.fileName('Lapland Trip'),
        'Storyni – Lapland Trip.mp4',
      );
      expect(FilmSaveFiles.fileName('a/b:c'), 'Storyni – a b c.mp4');
      expect(FilmSaveFiles.fileName('  '), 'Storyni.mp4');
      expect(
        FilmSaveFiles.fileName('Лапландия: зима/2026'),
        'Storyni – Лапландия зима 2026.mp4',
      );
      expect(
        FilmSaveFiles.fileName('a*b?c"d<e>f|g\\h\nj'),
        'Storyni – a b c d e f g h j.mp4',
      );
      expect(
        FilmSaveFiles.fileName('x' * 120),
        'Storyni – ${'x' * 80}.mp4',
      );
    });

    test('a Cyrillic name makes a real file', () async {
      final files = FilmSaveFiles(Directory('${root.path}/film_save'));
      final path = await files.newPath('Лапландия: зима');
      File(path).writeAsStringSync('video');
      expect(path, endsWith('/Storyni – Лапландия зима.mp4'));
      expect(File(path).existsSync(), isTrue);
      await files.delete(path);
      expect(File(path).existsSync(), isFalse);
    });

    test('the next launch sweeps saves left behind', () async {
      final files = FilmSaveFiles(Directory('${root.path}/film_save'));
      final path = await files.newPath('Lapland');
      File(path).writeAsStringSync('cut short');
      expect(File(path).existsSync(), isTrue);

      await files.cleanUp();
      expect(Directory('${root.path}/film_save').existsSync(), isFalse);
    });
  });
}
