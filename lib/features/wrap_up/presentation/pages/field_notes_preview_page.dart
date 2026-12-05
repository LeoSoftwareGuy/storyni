import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../film/field_notes/field_notes_canvas.dart';
import '../film/field_notes/fn_examples.dart';
import '../film/field_notes/fn_placeholder_photo.dart';
import '../film/field_notes/fn_track.dart';
import '../film/film_storyboard.dart';

/// Debug builds only (#494): plays the Field Notes film full screen on the
/// design's example memories — the server's own cut of each
/// (`fn_examples.json`) — with placeholder photos. The example button
/// cycles them (the fishing weekend at camp, the 4-day hike, the Georgian
/// road trip in Russian, one day, a quiet 15 photos). It starts still when
/// the phone reduces motion; "Still"/"Full" overrides that. It plays with
/// its music, on the track's clock (99 bpm). The list button
/// copies the example's storyboard. Reached from the Plan inspector; never
/// routed in release.
class FieldNotesPreviewPage extends StatefulWidget {
  const FieldNotesPreviewPage({super.key});

  @override
  State<FieldNotesPreviewPage> createState() => _FieldNotesPreviewPageState();
}

class _FieldNotesPreviewPageState extends State<FieldNotesPreviewPage> {
  /// The debug toggle; null follows the phone.
  bool? _reducedOverride;
  int _example = 1;

  String get _name => FnExamples.names[_example];

  Future<void> _copyStoryboard() async {
    final messenger = ScaffoldMessenger.of(context);
    final story = FnExamples.byName(_name);
    await Clipboard.setData(
      ClipboardData(
        text: FilmStoryboard.fieldNotes(
          story,
          memory: story.title,
          beat: FnTrack.beat,
        ),
      ),
    );
    messenger.showSnackBar(const SnackBar(content: Text('Storyboard copied')));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = _reducedOverride ?? MediaQuery.disableAnimationsOf(context);
    final story = FnExamples.byName(_name);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: FieldNotesCanvas(
              key: ValueKey(_name),
              story: story,
              photo: FnPlaceholderPhoto.forPhotos(
                story.finalePhotos,
                orientationOf: FnExamples.orientationOf,
              ),
              reduced: reduced,
              beat: FnTrack.beat,
              music: FnTrack.player,
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                const BackButton(color: Colors.white),
                const Spacer(),
                IconButton(
                  key: const Key('field-notes-storyboard'),
                  color: Colors.white,
                  tooltip: 'Copy storyboard',
                  onPressed: _copyStoryboard,
                  icon: const Icon(Icons.view_list_outlined),
                ),
                TextButton(
                  key: const Key('field-notes-reduced'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(() => _reducedOverride = !reduced),
                  child: Text(reduced ? 'Still' : 'Full'),
                ),
                TextButton(
                  key: const Key('field-notes-example'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(
                    () => _example = (_example + 1) % FnExamples.names.length,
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
