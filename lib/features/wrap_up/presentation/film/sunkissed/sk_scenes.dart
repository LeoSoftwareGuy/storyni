import 'sk_scene.dart';
import 'sk_scene_day.dart';
import 'sk_scene_finale.dart';
import 'sk_scene_hero.dart';
import 'sk_scene_montage.dart';
import 'sk_scene_night.dart';
import 'sk_scene_note.dart';
import 'sk_scene_open.dart';
import 'sk_scene_pair.dart';
import 'sk_scene_quest.dart';
import 'sk_scene_rack.dart';
import 'sk_scene_water.dart';
import 'sk_story.dart';

/// The scene types drawn so far (#551): scenes 1–7. The rest arrive in the
/// next PR.
abstract final class SkScenes {
  static const _defs = <SkSceneType, SkSceneDef>{
    SkSceneType.opening: SkOpeningScene(),
    SkSceneType.quest: SkQuestScene(),
    SkSceneType.day: SkDayScene(),
    SkSceneType.route: SkRouteScene(),
    SkSceneType.hero: SkHeroScene(),
    SkSceneType.pair: SkPairScene(),
    SkSceneType.rack: SkRackScene(),
    SkSceneType.montage: SkMontageScene(),
    SkSceneType.note: SkNoteScene(),
    SkSceneType.water: SkWaterScene(),
    SkSceneType.night: SkNightScene(),
    SkSceneType.finale: SkFinaleScene(),
    SkSceneType.ending: SkEndingScene(),
  };

  /// The definition of [type], or null while it isn't ported.
  static SkSceneDef? of(SkSceneType type) => _defs[type];

  static bool has(SkSceneType type) => _defs.containsKey(type);
}
