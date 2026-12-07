import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../film/film_storyboard.dart';
import '../film/first_snow/first_snow_canvas.dart';
import '../film/first_snow/fs_examples.dart';
import '../film/first_snow/fs_placeholder_photo.dart';

/// Debug builds only (#508): plays the First Snow film full screen on the
/// spec's example memories — the server's own cut of each
/// (`fs_examples.json`) — with placeholder photos. The example button
/// cycles them (a birthday at home, a ski week, a Norway road trip, 15
/// photos over 5 days). It starts still when the phone reduces motion;
/// "Still"/"Full" overrides that. Silent, on each example's clock. The
/// list button copies the example's storyboard. Reached from the Plan
/// inspector; never routed in release.
class FirstSnowPreviewPage extends StatefulWidget {
  const FirstSnowPreviewPage({super.key});

  @override
  State<FirstSnowPreviewPage> createState() => _FirstSnowPreviewPageState();
}

class _FirstSnowPreviewPageState extends State<FirstSnowPreviewPage> {
  /// The debug toggle; null follows the phone.
  bool? _reducedOverride;
  int _example = 1;

  String get _name => FsExamples.names[_example];

  Future<void> _copyStoryboard() async {
    final messenger = ScaffoldMessenger.of(context);
    final story = FsExamples.byName(_name);
    await Clipboard.setData(
      ClipboardData(
        text: FilmStoryboard.firstSnow(story, memory: story.title),
      ),
    );
    messenger.showSnackBar(const SnackBar(content: Text('Storyboard copied')));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _reducedOverride ?? MediaQuery.disableAnimationsOf(context);
    final story = FsExamples.byName(_name);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: FirstSnowCanvas(
              key: ValueKey(_name),
              story: story,
              photo: FsPlaceholderPhoto.forPhotos(story.finalePhotos),
              reduced: reduced,
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                const BackButton(color: Colors.white),
                const Spacer(),
                IconButton(
                  key: const Key('first-snow-storyboard'),
                  color: Colors.white,
                  tooltip: 'Copy storyboard',
                  onPressed: _copyStoryboard,
                  icon: const Icon(Icons.view_list_outlined),
                ),
                TextButton(
                  key: const Key('first-snow-reduced'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(() => _reducedOverride = !reduced),
                  child: Text(reduced ? 'Still' : 'Full'),
                ),
                TextButton(
                  key: const Key('first-snow-example'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(
                    () => _example = (_example + 1) % FsExamples.names.length,
                  ),
                  child: Text(_name),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
