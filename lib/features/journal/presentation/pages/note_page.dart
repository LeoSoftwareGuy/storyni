import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../widgets/note_page/attached_polaroid.dart';
import '../../domain/note_text.dart';
import '../providers/dictation_providers.dart';
import '../widgets/note_page/dictation_language_sheet.dart';
import '../widgets/note_page/note_dictation_controller.dart';
import '../widgets/note_page/note_dock.dart';
import '../widgets/note_page/note_draft_controller.dart';
import '../widgets/note_page/note_page_chrome.dart';
import '../widgets/note_page/note_title_page.dart';
import '../widgets/note_page/note_writing_page.dart';
import '../widgets/note_page/page_turn_timeline.dart';

/// Pushes the full-screen note page. The book turn is animated inside the
/// page, not by the route transition (docs/design/JOURNAL_NOTE_PAGETURN_SPEC.md
/// §1). The day's entry is editable in full (#276): pops with the whole
/// trimmed text on Done — an empty string means "no note" (when there was
/// one, the user has already confirmed deleting it) — and `null` on Cancel.
class NotePageRoute extends PageRouteBuilder<String> {
  NotePageRoute({
    required String stamp,
    required String title,
    required String existingText,
    bool inKeptFilm = false,
    required int photoCount,
    bool isNew = false,
    PhotoEntity? photo,
    ValueNotifier<bool>? dictated,
    NotePhotoAttachment? onPhoto,
  }) : super(
         opaque: false,
         transitionDuration: Duration.zero,
         reverseTransitionDuration: Duration.zero,
         pageBuilder: (context, animation, secondaryAnimation) => NotePage(
           stamp: stamp,
           title: title,
           existingText: existingText,
           inKeptFilm: inKeptFilm,
           photoCount: photoCount,
           isNew: isNew,
           photo: photo,
           dictated: dictated,
           onPhoto: onPhoto,
         ),
       );
}

/// The sheet (#663): this far under the safe area and from the right edge,
/// where two page edges peek out, and above the keyboard or the screen's
/// bottom.
const _sheetTop = 9.0;
const _sheetRight = 10.0;
const _keyboardGap = 22.0;
const _bottomGap = 14.0;

enum _Phase { opening, open, closing }

class NotePage extends ConsumerStatefulWidget {
  const NotePage({
    required this.stamp,
    required this.title,
    required this.existingText,
    this.inKeptFilm = false,
    required this.photoCount,
    this.isNew = false,
    this.photo,
    this.dictated,
    this.onPhoto,
    super.key,
  });

  /// "Day 2 · 13 Aug" — uppercased by the pages.
  final String stamp;
  final String title;
  final String existingText;

  /// The memory's film is kept: deleting the note says so (#684).
  final bool inKeptFilm;
  final int photoCount;

  /// A new note (#579): no day / date / "New note" / time line, on the
  /// cover or the page; the keyboard comes up when the book has opened.
  final bool isNew;

  /// The day's first photo, shown in the title page's polaroid.
  final PhotoEntity? photo;

  /// Set to true on Done when any speech went into the text (#397's
  /// `dictated`); left as it was otherwise, so an edit keeps the flag.
  final ValueNotifier<bool>? dictated;

  /// Writing a note on this photo (#402): its polaroid sits at the top of
  /// the ruled page, and the title page shows it instead of [photo].
  final NotePhotoAttachment? onPhoto;

  @override
  ConsumerState<NotePage> createState() => _NotePageState();
}

class _NotePageState extends ConsumerState<NotePage>
    with TickerProviderStateMixin {
  late final _backdrop = AnimationController(
    vsync: this,
    duration: AppMotion.noteBackdropFadeDuration,
  )..forward();
  late final _backdropOpacity = CurvedAnimation(
    parent: _backdrop,
    curve: Curves.easeOut,
  );
  late final _turn = AnimationController(vsync: this);
  final _text = NoteDraftController();
  final _focus = FocusNode();
  late final _dictation = NoteDictationController(
    service: ref.read(dictationServiceProvider),
    draft: _text,
    resolveLocale: _resolveDictationLocale,
  );

  /// After the mic permission step: re-check what the recogniser supports
  /// (it may only be known now) and hand back the locale to listen in.
  Future<({bool isAvailable, String? localeId})>
  _resolveDictationLocale() async {
    ref.invalidate(dictationSupportedLocalesProvider);
    await ref.read(dictationSupportedLocalesProvider.future);
    final status = ref.read(dictationLanguageStatusProvider);
    return (isAvailable: status.isAvailable, localeId: status.localeId);
  }

  var _phase = _Phase.opening;
  var _reducedMotion = false;
  var _started = false;
  var _draftWords = 0;
  var _isEmpty = true;
  Timer? _startTimer;

  @override
  void initState() {
    super.initState();
    _text.text = widget.existingText.trim();
    _draftWords = countNoteWords(_text.text);
    _isEmpty = _text.text.trim().isEmpty;
    _text.addListener(_onTextChanged);
  }

  bool get _hasChanges => _text.text.trim() != widget.existingText.trim();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion) {
      _turn.duration = AppMotion.pageTurnReducedMotionFade;
      _turn.forward().whenComplete(_onOpened);
    } else {
      _turn.duration = AppMotion.pageTurnOpenDuration;
      // Lets the closed page paint its first frame before it starts to lift.
      _startTimer = Timer(AppMotion.pageTurnStartDelay, () {
        if (mounted) _turn.forward().whenComplete(_onOpened);
      });
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _backdropOpacity.dispose();
    _backdrop.dispose();
    _turn.dispose();
    _dictation.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final words = countNoteWords(_text.text);
    final isEmpty = _text.text.trim().isEmpty;
    if (words == _draftWords && isEmpty == _isEmpty) return;
    setState(() {
      _draftWords = words;
      _isEmpty = isEmpty;
    });
  }

  void _onOpened() {
    if (!mounted || _phase != _Phase.opening) return;
    setState(() => _phase = _Phase.open);
    if (widget.isNew) _focus.requestFocus();
  }

  Future<void> _close(String? result) async {
    if (_phase != _Phase.open) return;
    _focus.unfocus();
    setState(() => _phase = _Phase.closing);
    _turn.duration = _reducedMotion
        ? AppMotion.pageTurnReducedMotionFade
        : AppMotion.pageTurnCloseDuration;
    if (result != null && _dictation.hasDictated) widget.dictated?.value = true;
    await _turn.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) Navigator.of(context).pop(result);
  }

  /// With no saved note and nothing written there's nothing to do, so Done
  /// is disabled (#663); not while listening, as words may be on their way.
  bool get _canFinish =>
      !_isEmpty ||
      widget.existingText.trim().isNotEmpty ||
      _dictation.isListening;

  /// Closing the book stops the recording first (§3), so whatever was
  /// heard is in the draft before it's read.
  ///
  /// Clearing a saved entry and tapping Done asks before deleting it (#276);
  /// Keep leaves the page open.
  Future<void> _done() async {
    if (_phase != _Phase.open) return;
    await _dictation.stop();
    if (!mounted) return;
    final text = _text.text.trim();
    if (text.isEmpty && widget.existingText.trim().isNotEmpty) {
      final delete = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.note_deleteTitle),
          content: Text(
            [
              context.l10n.note_deleteBody,
              if (widget.inKeptFilm) context.l10n.timeline_deleteUpdatesFilm,
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              key: const Key('note-page-keep-note'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.note_keepNote),
            ),
            TextButton(
              key: const Key('note-page-delete-note'),
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentCoral,
              ),
              child: Text(context.l10n.common_delete),
            ),
          ],
        ),
      );
      if (delete != true || !mounted) return;
    }
    await _close(text);
  }

  Future<void> _cancel() async {
    if (_phase != _Phase.open) return;
    await _dictation.stop();
    if (!mounted) return;
    if (_hasChanges) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.note_discardTitle),
          actions: [
            TextButton(
              key: const Key('note-page-keep-writing'),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.note_keepWriting),
            ),
            TextButton(
              key: const Key('note-page-discard'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(context.l10n.note_discard),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    // Don't hold the book open on the platform recogniser.
    unawaited(_dictation.cancel());
    await _close(null);
  }

  /// **Aa**: stop listening if needed, then type at the end of the draft.
  void _focusAtEnd() {
    unawaited(_dictation.stop());
    _focus.requestFocus();
    _text.selection = TextSelection.collapsed(offset: _text.text.length);
  }

  /// Mic: from typing, dismiss the keyboard first; otherwise toggle.
  void _onMicTap() {
    if (!_dictation.isListening) _focus.unfocus();
    unawaited(_dictation.toggle());
  }

  void _onFieldTap() {
    if (_dictation.isListening) unawaited(_dictation.stop());
  }

  PageTurnFrame get _frame {
    final t = _turn.value;
    return switch (_phase) {
      _Phase.opening => PageTurnTimeline.open(t),
      _Phase.open => PageTurnTimeline.open(1),
      _Phase.closing => PageTurnTimeline.close(t),
    };
  }

  /// Reduced motion: the writing page crossfades in and the whole page
  /// fades out — no rotation.
  double get _reducedOpacity => switch (_phase) {
    _Phase.opening => _turn.value,
    _Phase.open => 1,
    _Phase.closing => 1 - _turn.value,
  };

  String get _meta {
    final words = countNoteWords(widget.existingText);
    final photos = widget.photoCount;
    final l10n = context.l10n;
    return '${l10n.journal_wordCount(words)} · '
        '${l10n.common_photoCount(photos)}';
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;

    final dictationLanguage = ref.watch(dictationLanguageStatusProvider);
    final writingPage = IgnorePointer(
      ignoring: _phase != _Phase.open,
      child: ListenableBuilder(
        listenable: _dictation,
        builder: (context, _) => NoteWritingPage(
          stamp: widget.isNew ? null : widget.stamp,
          title: widget.title,
          controller: _text,
          focusNode: _focus,
          draftWordCount: _draftWords,
          // Clear the home indicator when the keyboard is down; ride right
          // on top of the keyboard when it's up.
          dockBottomPadding: keyboard > 0
              ? NoteDock.bottomPaddingOf(context)
              : math.max(
                  NoteDock.bottomPaddingOf(context),
                  media.viewPadding.bottom,
                ),
          onCancel: _cancel,
          onDone: _canFinish ? _done : null,
          onAaTap: _focusAtEnd,
          dictation: _dictation,
          onMicTap: _onMicTap,
          onFieldTap: _onFieldTap,
          languageCode: dictationLanguage.language.code!,
          isLanguageAvailable: dictationLanguage.isAvailable,
          onLanguageTap: () => DictationLanguageSheet.show(context),
          onPhoto: widget.onPhoto,
        ),
      ),
    );

    // Built once per page build, not per animation frame.
    final titlePage = RepaintBoundary(
      child: NoteTitlePage(
        stamp: widget.isNew ? null : widget.stamp,
        title: widget.title,
        meta: _meta,
        photo: widget.onPhoto?.photo ?? widget.photo,
      ),
    );

    return PopScope(
      canPop: false,
      // Android back / swipe-back behave as Cancel.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Material(
        type: MaterialType.transparency,
        child: Builder(
          builder: (context) {
            final top = media.viewPadding.top + _sheetTop;
            final bottom =
                (keyboard > 0 ? _keyboardGap : _bottomGap) + keyboard;

            Widget page(Widget child) => Positioned(
              top: top,
              bottom: bottom,
              left: 0,
              right: _sheetRight,
              child: child,
            );

            return AnimatedBuilder(
              animation: _turn,
              builder: (context, _) {
                final frame = _reducedMotion ? null : _frame;
                final stack = Stack(
                  children: [
                    Positioned.fill(
                      child: FadeTransition(
                        opacity: _backdropOpacity,
                        child: const ColoredBox(
                          color: AppColors.filmBackground,
                        ),
                      ),
                    ),
                    _PageEdge(
                      top: top + 4,
                      bottom: bottom,
                      right: _sheetRight - 8,
                      color: AppColors.paperEdgeBack,
                    ),
                    _PageEdge(
                      top: top + 1,
                      bottom: bottom + 1,
                      right: _sheetRight - 5,
                      color: AppColors.paperEdge,
                    ),
                    page(
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          writingPage,
                          if (frame != null)
                            NotePageShade.writing(opacity: frame.writingShade),
                        ],
                      ),
                    ),
                    if (frame != null && _phase != _Phase.open)
                      page(_TurningPage(frame: frame, titlePage: titlePage)),
                  ],
                );
                final opacity = frame?.opacity ?? _reducedOpacity;
                return opacity >= 1
                    ? stack
                    : Opacity(opacity: opacity, child: stack);
              },
            );
          },
        ),
      ),
    );
  }
}

class _PageEdge extends StatelessWidget {
  const _PageEdge({
    required this.top,
    required this.bottom,
    required this.right,
    required this.color,
  });

  final double top;
  final double bottom;
  final double right;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: 0,
      right: right,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: notePageRadius),
      ),
    );
  }
}

/// The two-sided card hinged on the spine: the title page until 90°, then
/// the plain back, flipped so it isn't mirrored.
class _TurningPage extends StatelessWidget {
  const _TurningPage({required this.frame, required this.titlePage});

  final PageTurnFrame frame;
  final Widget titlePage;

  @override
  Widget build(BuildContext context) {
    final front = frame.showsFront;
    return Transform(
      key: const Key('note-page-turning'),
      alignment: Alignment.centerLeft,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 1 / 1600)
        ..rotateY(frame.angle),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: front
              ? notePageRadius
              : const BorderRadius.horizontal(left: Radius.circular(28)),
          boxShadow: const [
            BoxShadow(
              color: AppColors.paperDropShadow,
              offset: Offset(6, 0),
              blurRadius: 18,
            ),
          ],
        ),
        child: front
            ? Stack(
                fit: StackFit.expand,
                children: [
                  titlePage,
                  NotePageShade.front(opacity: frame.frontShade),
                ],
              )
            : Transform.flip(flipX: true, child: const NotePageBack()),
      ),
    );
  }
}
