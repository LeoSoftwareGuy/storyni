import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../film/export/film_export_quality.dart';
import '../film/export/film_export_spike.dart';
import '../film/export/film_frame_source.dart';
import '../film/export/film_video_encoder.dart';

/// The #617 spike's screen, in debug and PLAN_INSPECTOR builds only:
/// exports the film that's playing to an MP4 and shows what it measured,
/// to copy into the issue. It covers the film, so the film's own clock
/// stops while it exports. English only, like the Plan inspector.
class FilmExportSpikePage extends StatefulWidget {
  const FilmExportSpikePage({
    required this.source,
    required this.photoUrls,
    super.key,
  });

  final FilmFrameSource source;

  /// Every photo of the memory, for the photo sizes and download size.
  final List<String> photoUrls;

  static Future<void> open(
    BuildContext context, {
    required FilmFrameTap tap,
    required List<String> photoUrls,
  }) async {
    final source = tap.current;
    if (source == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The film isn\'t ready to export yet')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            FilmExportSpikePage(source: source, photoUrls: photoUrls),
      ),
    );
  }

  @override
  State<FilmExportSpikePage> createState() => _FilmExportSpikePageState();
}

class _FilmExportSpikePageState extends State<FilmExportSpikePage> {
  static const _bitrates = [6, 8, 12];
  static const _frameRates = [30, 60];
  static const _encoder = FilmVideoEncoder();

  // Save video's one quality; the others stay here to compare.
  int _mbps = FilmExportQuality.bitrate ~/ 1000000;
  int _fps = FilmExportQuality.fps;
  FilmExportSpike? _running;
  int _done = 0;
  int _total = 0;
  String? _report;
  String? _error;
  String? _path;
  FilmPhotoStats? _photos;
  String _device = '';

  @override
  void initState() {
    super.initState();
    unawaited(_measurePhotos());
  }

  @override
  void dispose() {
    _running?.cancel();
    unawaited(_keepAwake(false));
    super.dispose();
  }

  Future<void> _measurePhotos() async {
    final stats = await FilmPhotoStats.measure(widget.photoUrls);
    final state = await _encoder.deviceState();
    if (!mounted) return;
    setState(() {
      _photos = stats;
      _device = '${state.model} · ${Platform.operatingSystemVersion}';
    });
  }

  Future<void> _keepAwake(bool awake) async {
    try {
      await WakelockPlus.toggle(enable: awake);
    } catch (error) {
      debugPrint('Export spike: wakelock failed: $error');
    }
  }

  Future<void> _start() async {
    final spike = FilmExportSpike(
      widget.source,
      bitrate: _mbps * 1000000,
      fps: _fps,
    );
    // Each film and setting keeps its own file, so several exports can be
    // copied off the phone and compared.
    final path =
        '${Directory.systemTemp.path}/storyni_export_'
        '${widget.source.template}_${_fps}fps_${_mbps}mbps.mp4';
    setState(() {
      _running = spike;
      _report = null;
      _error = null;
      _path = null;
      _done = 0;
      _total = 0;
    });
    await _keepAwake(true);
    try {
      final result = await spike.run(
        path: path,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _done = done;
              _total = total;
            });
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _report = result?.text;
        _path = result == null ? null : path;
      });
    } catch (error, stack) {
      debugPrint('Export spike failed: $error\n$stack');
      unawaited(_encoder.cancel().catchError((Object _) {}));
      if (mounted) setState(() => _error = '$error');
    } finally {
      await _keepAwake(false);
      if (mounted) setState(() => _running = null);
    }
  }

  String get _fullReport => [
    'Storyni export spike (#617)',
    'Device: $_device',
    ?_report,
    ?_photos?.text,
  ].join('\n');

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _fullReport));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Report copied')));
  }

  Future<void> _save() async {
    final path = _path;
    if (path == null) return;
    final saved = await _encoder.saveToPhotos(path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? 'Saved to Photos' : 'No access to Photos'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final running = _running;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('Export test', style: AppTypography.screenTitle),
        actions: [
          IconButton(
            tooltip: 'Copy report',
            onPressed: running == null ? _copy : null,
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            '${widget.source.template} · '
            '${widget.source.length.toStringAsFixed(1)} s · 1080×1920 · '
            '$_fps fps · H.264 + AAC',
            style: AppTypography.bodyEmphasis,
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<int>(
            segments: [
              for (final b in _bitrates)
                ButtonSegment(value: b, label: Text('$b Mbps')),
            ],
            selected: {_mbps},
            onSelectionChanged: running == null
                ? (s) => setState(() => _mbps = s.first)
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<int>(
            segments: [
              for (final f in _frameRates)
                ButtonSegment(value: f, label: Text('$f fps')),
            ],
            selected: {_fps},
            onSelectionChanged: running == null
                ? (s) => setState(() => _fps = s.first)
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          if (running == null)
            FilledButton(onPressed: _start, child: const Text('Export'))
          else ...[
            LinearProgressIndicator(value: _total == 0 ? null : _done / _total),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _total == 0 ? 'Waiting for photos…' : 'Frame $_done of $_total',
              style: AppTypography.caption,
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: running.cancel,
              child: const Text('Cancel'),
            ),
          ],
          if (_path != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: _save,
              child: const Text('Save to Photos'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Failed: $_error',
              style: AppTypography.caption.copyWith(
                color: AppColors.dangerText,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SelectableText(_fullReport, style: AppTypography.mono),
        ],
      ),
    );
  }
}
