/// Centralized Supabase identifiers — table, view, bucket, RPC and error-code
/// names. Never hard-code these strings in feature code (guidelines doc 04).
///
/// Stub: entries are filled in as the corresponding migrations land (see
/// data-model.md). Tables/views referenced here may not exist in the database
/// yet; a name appearing in this file is not a guarantee the object is migrated.
library;

abstract class Tables {
  static const profiles = 'profiles';
  static const trips = 'trips';
  static const quests = 'quests';
  static const journalNotes = 'journal_notes';
  static const photos = 'photos';
  static const checklistItems = 'checklist_items';
  static const checklistSuggestions = 'checklist_suggestions';
  static const bonusTaskTemplates = 'bonus_task_templates';
  static const bonusTaskAssignments = 'bonus_task_assignments';
  static const pointsLedger = 'points_ledger';
  static const expenses = 'expenses';
  static const memories = 'memories';
  static const wrapUps = 'wrap_ups';
  static const photoAnalysis = 'photo_analysis';
  static const achievementTemplates = 'achievement_templates';
  static const userAchievements = 'user_achievements';
  static const entitlements = 'entitlements';
  static const clientEvents = 'client_events';
  static const filmUnlocks = 'film_unlocks';

  /// Whether the account lets the AI make its films (#672).
  static const storyniDirector = 'storyni_director';
}

abstract class Views {
  static const tripCardView = 'trip_card_view';
  static const expenseSummaryView = 'expense_summary_view';
  static const profileStatsView = 'profile_stats_view';
  static const starBreakdownView = 'star_breakdown_view';
}

abstract class Storage {
  static const tripPhotos = 'trip-photos';
  static const avatars = 'avatars';
}

abstract class DBFunctions {
  static const awardPoints = 'award_points';
  static const setTripDates = 'set_trip_dates';
  static const checkAchievements = 'check_achievements';
  static const deletePhoto = 'delete_photo';
  static const setJournalNoteTime = 'set_journal_note_time';
  static const setPhotoTime = 'set_photo_time';

  /// Film passes (#600): the player calls [startFilm] when a film starts
  /// playing (grants the first free film, records Pro), [unlockFilm] to
  /// spend a pass; [filmAccess] reads whether a film is full or a preview.
  static const startFilm = 'start_film';
  static const unlockFilm = 'unlock_film';
  static const filmAccess = 'film_access';

  /// The account's passes, Pro and first free film (#600).
  static const filmPlan = 'film_plan';

  /// Saves the account's Storyni Director answer (#672).
  static const setStoryniDirector = 'set_storyni_director';
}

/// Deno edge functions, invoked via `SupabaseClient.functions.invoke` rather
/// than `.rpc` (Postgres RPCs above).
abstract class EdgeFunctions {
  static const generateWrapUp = 'generate_wrap_up';
  static const syncEntitlement = 'sync_entitlement';
  static const deleteAccount = 'delete_account';

  /// `generate_wrap_up`'s 403 code: the Storyni Director is off and the
  /// memory has no film yet (#672).
  static const storyniDirectorOff = 'storyni_director_off';
}

/// Postgres / PostgREST error codes surfaced via `PostgrestException.code`.
abstract class PostgresErrors {
  static const insufficientPrivilege = '42501';
  static const moreThanOneOrNoItemsReturned = 'PGRST116';

  /// The 2,000-photos-a-memory technical ceiling (#139). The free plan's
  /// caps (TRV01 memories, TRV02 photos) are gone (#600).
  static const photoCeiling = 'TRV03';

  /// Quest insert on a memory created after its trip had ended (#164).
  static const questPlanningClosed = 'TRV04';

  /// Film passes (#600): no pass left and no Pro (unlock_film); the
  /// memory has no film yet (start_film, unlock_film); Keep forever on a
  /// preview (wrap_ups' keep gate).
  static const noFilmPass = 'TRV05';
  static const filmNotReady = 'TRV06';
  static const filmLocked = 'TRV07';
}

abstract class Roles {
  static const user = 'user';
  static const admin = 'admin';
}
