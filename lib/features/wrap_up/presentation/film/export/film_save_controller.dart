import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'film_export_quality.dart';
import 'film_export_spike.dart';
import 'film_frame_source.dart';
import 'film_save_files.dart';
import 'film_video_encoder.dart';

/// Where Save video is (#617, BALLOON-LOADING.md §3.4).
enum FilmSavePhase {
  /// Nothing under way; the sheet is closed.
  idle,

  /// Checking Photos access and free space.
  preparing,

  /// Frames going to the encoder: [FilmSaveController.progress].
  saving,

  /// The video is in Photos.
  saved,

  /// The app went to the background mid-save: the partial file is gone,
  /// and Continue starts again from 0 (no resume, Leo).
  paused,

  /// The export failed or stalled.
  failed,

  /// Not enough free space: [FilmSaveController.spaceMb] more is needed.
  noSpace,

  /// Photos access is off.
  noPermission,
}

/// Save video (#617, PR 3): renders the playing film to a temporary MP4
/// at [FilmExportQuality], adds it to Photos and deletes it when the sheet
/// closes. One save at a time; the player owns one controller.
///
/// - Photos access (add-only) is asked first, then free space is checked:
///   at least twice the video's estimated size, and never under 300 MB
///   (Leo).
/// - Going to the background cancels the export and deletes its file; the
///   sheet shows Paused, and Continue starts again from 0.
/// - Back from Settings with access on, a save waiting on it starts.
class FilmSaveController extends ChangeNotifier with WidgetsBindingObserver {
  FilmSaveController({
    FilmVideoEncoder encoder = const FilmVideoEncoder(),
    FilmSaveFiles? files,
    FilmExportSpike Function(FilmFrameSource source)? makeExport,
    Future<void> Function({required bool awake})? keepAwake,
    this.onSaved,
    this.onShared,
  }) : _encoder = encoder,
       _files = files ?? FilmSaveFiles(),
       _makeExport =
           makeExport ??
           ((source) => FilmExportSpike(source, encoder: encoder)),
       _keepAwake = keepAwake ?? _wakelock {
    WidgetsBinding.instance.addObserver(this);
  }

  /// The video reached Photos.
  final VoidCallback? onSaved;

  /// The video was sent somewhere from the share sheet.
  final VoidCallback? onShared;

  final FilmVideoEncoder _encoder;
  final FilmSaveFiles _files;
  final FilmExportSpike Function(FilmFrameSource source) _makeExport;
  final Future<void> Function({required bool awake}) _keepAwake;

  /// Free space a save needs, at least.
  static const minFreeBytes = 300 * 1024 * 1024;

  FilmSavePhase _phase = FilmSavePhase.idle;
  double _progress = 0;
  int _spaceMb = 0;
  FilmFrameSource? _source;
  String _title = '';
  FilmExportSpike? _export;
  String? _path;
  bool _disposed = false;

  /// The export under way or winding down after a cancel: a new one waits
  /// for it, so the encoder never runs two.
  Future<void>? _running;

  FilmSavePhase get phase => _phase;

  /// Frames encoded / frames in the film, 0–1.
  double get progress => _progress;

  /// How much space to free, MB, rounded up to 50 (the no-space state).
  int get spaceMb => _spaceMb;

  /// A save is under way: the sheet can't be swiped away, and the options
  /// row reads "Saving · 42%".
  bool get isBusy =>
      _phase == FilmSavePhase.preparing || _phase == FilmSavePhase.saving;

  /// The saved video, in this session only: kept for Share until the sheet
  /// closes.
  String? get savedPath => _phase == FilmSavePhase.saved ? _path : null;

  /// The share sheet is open: Share and Done wait for it.
  bool get isSharing => _sharing;
  bool _sharing = false;

  /// Share (#617 PR 4): the system share sheet with the saved video. The
  /// sheet stays on Saved afterwards, shared or not; the file goes on
  /// Done, as before.
  Future<void> share() async {
    final path = savedPath;
    if (path == null || _sharing) return;
    _sharing = true;
    if (!_disposed) notifyListeners();
    try {
      if (await _encoder.share(path)) onShared?.call();
    } catch (error) {
      // The sheet couldn't open: the video is still in Photos.
      developer.log('share failed: $error', name: 'FilmSave');
    } finally {
      _sharing = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// The video's size, bytes: the bitrate over the film's length plus
  /// its music.
  static int estimateBytes(double seconds) =>
      (seconds *
              (FilmExportQuality.bitrate + FilmVideoEncoder.audioBitrate) /
              8)
          .ceil();

  /// The free space a save of [seconds] needs: twice the estimate, at least
  /// [minFreeBytes] (Leo, #617).
  static int requiredBytes(double seconds) =>
      math.max(2 * estimateBytes(seconds), minFreeBytes);

  /// Saves [source] as `Storyni – <title>.mp4`. A save already under way
  /// carries on.
  Future<void> save(FilmFrameSource? source, {required String title}) async {
    if (isBusy) return;
    _source = source;
    _title = title;
    await _begin();
  }

  /// Try again, Continue: the same film again, from 0.
  Future<void> retry() async {
    if (isBusy) return;
    await _begin();
  }

  /// Cancel: stops the export, deletes its file; nothing is saved.
  Future<void> cancel() async {
    _export?.cancel();
    _export = null;
    await _deleteFile();
    _set(FilmSavePhase.idle);
  }

  /// The sheet closed (Done, or after Cancel): the video is already in
  /// Photos, so its temporary file goes.
  Future<void> close() async {
    if (isBusy || _sharing) return;
    await _deleteFile();
    _set(FilmSavePhase.idle);
  }

  /// Open Settings, for Photos access.
  Future<void> openSettings() => _encoder.openSettings();

  Future<void> _begin() async {
    final source = _source;
    _progress = 0;
    if (source == null) {
      _set(FilmSavePhase.failed);
      return;
    }
    _set(FilmSavePhase.preparing);
    try {
      final access = await _encoder.photoAccess(request: true);
      if (access != FilmPhotoAccess.granted) {
        _set(FilmSavePhase.noPermission);
        return;
      }
      final free = await _encoder.freeSpace();
      final need = requiredBytes(source.length);
      if (free < need) {
        const mb = 1024 * 1024;
        _spaceMb = (((need - free) / mb) / 50).ceil() * 50;
        _set(FilmSavePhase.noSpace);
        return;
      }
    } catch (error) {
      debugPrint('Save video: checks failed: $error');
      _set(FilmSavePhase.failed);
      return;
    }
    await _running;
    if (_phase != FilmSavePhase.preparing) return;
    final run = _running = _run(source);
    await run;
    if (identical(_running, run)) _running = null;
  }

  Future<void> _run(FilmFrameSource source) async {
    final export = _makeExport(source);
    _export = export;
    _set(FilmSavePhase.saving);
    await _keepAwake(awake: true);
    try {
      final path = _path = await _files.newPath(_title);
      final result = await export.run(
        path: path,
        onProgress: (done, total) {
          if (!identical(_export, export) || total <= 0) return;
          _progress = done / total;
          _notify();
        },
      );
      // Cancelled, or sent to the background: the file is deleted and the
      // phase already set.
      if (result == null || !identical(_export, export)) {
        await _deleteFile();
        return;
      }
      _progress = 1;
      if (!await _encoder.saveToPhotos(path)) {
        // Access was turned off while it rendered.
        await _deleteFile();
        _set(FilmSavePhase.noPermission);
        return;
      }
      _set(FilmSavePhase.saved);
      onSaved?.call();
    } catch (error, stack) {
      debugPrint('Save video failed: $error\n$stack');
      if (identical(_export, export)) {
        await _deleteFile();
        _set(FilmSavePhase.failed);
      }
    } finally {
      if (identical(_export, export)) _export = null;
      await _keepAwake(awake: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        // No resume (Leo): the export stops and starts again from 0.
        if (_phase == FilmSavePhase.saving) {
          _export?.cancel();
          _export = null;
          _set(FilmSavePhase.paused);
        }
      case AppLifecycleState.resumed:
        // Back from Settings: start once Photos access is on.
        if (_phase == FilmSavePhase.noPermission) unawaited(_recheckAccess());
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _recheckAccess() async {
    try {
      final access = await _encoder.photoAccess();
      if (access == FilmPhotoAccess.granted &&
          _phase == FilmSavePhase.noPermission) {
        await _begin();
      }
    } catch (error) {
      debugPrint('Save video: access check failed: $error');
    }
  }

  Future<void> _deleteFile() async {
    final path = _path;
    _path = null;
    if (path != null) await _files.delete(path);
  }

  void _set(FilmSavePhase phase) {
    _phase = phase;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  static Future<void> _wakelock({required bool awake}) async {
    try {
      await WakelockPlus.toggle(enable: awake);
    } catch (error) {
      debugPrint('Save video: wakelock failed: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _export?.cancel();
    _export = null;
    final path = _path;
    _path = null;
    if (path != null) _files.deleteSync(path);
    super.dispose();
  }
}
