import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_export_spike.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_frame_source.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_save_controller.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_save_files.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/save/film_menu_sheet.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/save/film_save_sheet.dart';

import '../../../../../helpers/localized_app.dart';

class _Encoder implements FilmVideoEncoder {
  FilmPhotoAccess access = FilmPhotoAccess.granted;
  int free = 10 << 30;

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    required int bitrate,
    required double length,
    FilmTrack? track,
  }) async => File(path).writeAsStringSync('partial');

  @override
  Future<void> addFrame(ByteData rgba) async {}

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
  Future<bool> saveToPhotos(String path) async => true;

  final shared = <String>[];

  @override
  Future<bool> share(String path) async {
    shared.add(path);
    return true;
  }

  @override
  Future<FilmPhotoAccess> photoAccess({bool request = false}) async => access;

  @override
  Future<void> openSettings() async {}

  @override
  Future<int> freeSpace() async => free;
}

FilmFrameSource _film() => FilmFrameSource(
  template: 'test',
  length: 0.1,
  paint: (canvas, t) {},
);

void main() {
  late Directory root;
  late _Encoder encoder;

  setUp(() {
    root = Directory.systemTemp.createTempSync('film_save_sheet');
    encoder = _Encoder();
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  FilmSaveController make() => FilmSaveController(
    encoder: encoder,
    files: FilmSaveFiles(Directory('${root.path}/film_save')),
    makeExport: (source) => FilmExportSpike(source, encoder: encoder),
    keepAwake: ({required awake}) async {},
  );

  Future<void> pumpSheet(
    WidgetTester tester,
    FilmSaveController save, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      localizedApp(
        locale: locale,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => FilmSaveSheet.show(context, save),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  String headline(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('film-save-headline'))).data!;

  testWidgets('no Photos access: the permission state, Open Settings · '
      'Cancel (#617)', (tester) async {
    encoder.access = FilmPhotoAccess.denied;
    final save = make();
    addTearDown(save.dispose);
    await tester.runAsync(() => save.save(_film(), title: 'Lapland'));
    await pumpSheet(tester, save);

    expect(headline(tester), 'Storyni can’t save to Photos');
    expect(find.byKey(const Key('film-save-open-settings')), findsOneWidget);
    expect(find.byKey(const Key('film-save-cancel')), findsOneWidget);
  });

  testWidgets('not enough space: the MB figure and Try again', (tester) async {
    encoder.free = 0;
    final save = make();
    addTearDown(save.dispose);
    await tester.runAsync(() => save.save(_film(), title: 'Lapland'));
    await pumpSheet(tester, save);

    expect(headline(tester), 'Not enough space on your phone');
    expect(find.text('Free up about 300 MB and try again.'), findsOneWidget);
    expect(find.byKey(const Key('film-save-try-again')), findsOneWidget);
  });

  testWidgets('failed: Couldn’t save the video · Try again · Cancel', (
    tester,
  ) async {
    final save = make();
    addTearDown(save.dispose);
    await tester.runAsync(() => save.save(null, title: 'Lapland'));
    await pumpSheet(tester, save);

    expect(headline(tester), 'Couldn’t save the video');
    expect(find.byKey(const Key('film-save-try-again')), findsOneWidget);

    // Cancel closes the sheet.
    await tester.tap(find.byKey(const Key('film-save-cancel')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('film-save-sheet')), findsNothing);
    expect(save.phase, FilmSavePhase.idle);
  });

  testWidgets('saved: the balloon lands, then Saved to Photos, Share · Done', (
    tester,
  ) async {
    final save = make();
    addTearDown(save.dispose);
    await pumpSheet(tester, save);
    await tester.runAsync(() => save.save(_film(), title: 'Lapland'));
    await tester.pump();
    expect(save.phase, FilmSavePhase.saved);
    // Landing: still the saving copy, at 100 %.
    expect(headline(tester), 'Saving your film');
    expect(find.text('100% · keep Storyni open'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(headline(tester), 'Saved to Photos');
    // Share is the primary button, Done the quiet one (§3.4, #617 PR 4).
    expect(
      find.descendant(
        of: find.byKey(const Key('film-save-share')),
        matching: find.text('Share'),
      ),
      findsOneWidget,
    );
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.byKey(const Key('film-save-share')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(encoder.shared, [save.savedPath]);
    // The sheet stays on Saved after sharing.
    expect(headline(tester), 'Saved to Photos');

    await tester.tap(find.byKey(const Key('film-save-done')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('film-save-sheet')), findsNothing);
  });

  testWidgets('Russian percent and copy fit', (tester) async {
    encoder.access = FilmPhotoAccess.denied;
    final save = make();
    addTearDown(save.dispose);
    await tester.runAsync(() => save.save(_film(), title: 'Лапландия'));
    await pumpSheet(tester, save, locale: const Locale('ru'));
    expect(headline(tester), 'Storyni не может сохранить в Фото');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the film options row reads Save video', (tester) async {
    final save = make();
    addTearDown(save.dispose);
    FilmMenuAction? picked;
    await tester.pumpWidget(
      localizedApp(
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  picked = await FilmMenuSheet.show(context, save),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Save video'), findsOneWidget);

    await tester.tap(find.byKey(const Key('film-menu-save-video')));
    await tester.pumpAndSettle();
    expect(picked, FilmMenuAction.saveVideo);
  });
}
