import 'dart:convert';
import 'dart:io';

import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_sunkissed.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';

/// The server's own cut of the design's reference films (5, 12, 18 and 30
/// photos): `supabase/functions/generate_wrap_up/sk_examples.json`, which a
/// Deno test keeps equal to the planner's output.
class SkExample {
  SkExample(this.name, this.content, this.photoIds);

  final String name;
  final Map<String, dynamic> content;
  final List<String> photoIds;

  WrapUpSunkissed get film => parseWrapUpSunkissed({'sunkissed': content})!;

  SkPlan get plan => skPlanFromWrapUp(film, available: photoIds.toSet());

  static List<SkExample> all() {
    final json =
        jsonDecode(
              File(
                'supabase/functions/generate_wrap_up/sk_examples.json',
              ).readAsStringSync(),
            )
            as List;
    return [
      for (final e in json.cast<Map<String, dynamic>>())
        SkExample(
          e['name'] as String,
          e['content'] as Map<String, dynamic>,
          [
            for (final p in (e['photos'] as List).cast<Map<String, dynamic>>())
              p['id'] as String,
          ],
        ),
    ];
  }

  static SkExample named(String name) =>
      all().firstWhere((e) => e.name == name);
}
