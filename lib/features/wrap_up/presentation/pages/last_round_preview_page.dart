import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/presentation/controllers/reduce_flashing_controller.dart';
import '../film/film_storyboard.dart';
import '../film/last_round/last_round_canvas.dart';
import '../film/last_round/last_round_fit.dart';
import '../film/last_round/last_round_story.dart';
import '../film/last_round/lr_placeholder_photo.dart';
import '../film/last_round/lr_track.dart';

/// Debug builds only (#476): plays the Last Round film full screen on the
/// reference night (the design video's), with placeholder photos, held to
/// its limit ([LrFit]). EN/RU switches the film's language and the
/// fixture's words. It starts reduced when the phone reduces motion or
/// You → Settings → Reduce flashing is on; "Reduced"/"Full" overrides
/// that. The film has no music yet: it plays silent on the track's clock.
/// The list button copies the fixture's storyboard. Reached from the Plan
/// inspector; never routed in release.
class LastRoundPreviewPage extends ConsumerStatefulWidget {
  const LastRoundPreviewPage({super.key});

  @override
  ConsumerState<LastRoundPreviewPage> createState() =>
      _LastRoundPreviewPageState();
}

class _LastRoundPreviewPageState extends ConsumerState<LastRoundPreviewPage> {
  /// The debug toggle; null follows the setting.
  bool? _reducedOverride;
  bool _russian = false;

  LastRoundStory get _story => LrFit.toLimit(
    _russian ? LastRoundFixtures.referenceRu : LastRoundFixtures.reference,
  );

  Future<void> _copyStoryboard() async {
    final messenger = ScaffoldMessenger.of(context);
    final story = _story;
    await Clipboard.setData(
      ClipboardData(
        text: FilmStoryboard.lastRound(story, memory: story.title),
      ),
    );
    messenger.showSnackBar(const SnackBar(content: Text('Storyboard copied')));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _reducedOverride ?? watchReduceFlashing(context, ref);
    final locale = Locale(_russian ? 'ru' : 'en');
    final story = _story;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Localizations.override(
              context: context,
              locale: locale,
              child: LastRoundCanvas(
                key: ValueKey(locale),
                story: story,
                photo: LrPlaceholderPhoto.forIds(
                  LastRoundFixtures.photoIds(story),
                ),
                reduced: reduced,
                beat: LastRoundTrack.beat,
              ),
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                const BackButton(color: Colors.white),
                const Spacer(),
                IconButton(
                  key: const Key('last-round-storyboard'),
                  color: Colors.white,
                  tooltip: 'Copy storyboard',
                  onPressed: _copyStoryboard,
                  icon: const Icon(Icons.view_list_outlined),
                ),
                TextButton(
                  key: const Key('last-round-reduced'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(() => _reducedOverride = !reduced),
                  child: Text(reduced ? 'Reduced' : 'Full'),
                ),
                TextButton(
                  key: const Key('last-round-language'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(() => _russian = !_russian),
                  child: Text(_russian ? 'RU' : 'EN'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
