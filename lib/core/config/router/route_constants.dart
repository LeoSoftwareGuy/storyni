abstract class RoutePaths {
  static const splash = '/splash';
  static const guestLanding = '/guest';
  static const login = '/login';
  static const signup = '/signup';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const meetDirector = '/meet-director';
  static const analyticsConsent = '/analytics-consent';
  static const home = '/home';
  static const expenses = '/expenses';
  static const expensesCompare = '/expenses/compare';
  static const profile = '/profile';
  static const bonusTasks = '/bonus-tasks';
  static const bonusStarsByMemory = '/bonus-tasks/memories';
  static const createMemory = '/create-memory';
  static const keptMemory = '/memory/:tripId';
  static const tripPlan = '/memory/:tripId/plan';
  static const tripChecklist = '/memory/:tripId/checklist';
  static const tripJournal = '/memory/:tripId/journal';
  static const tripBonusTasks = '/memory/:tripId/bonus-tasks';
  static const tripWrapUp = '/memory/:tripId/wrap-up';

  /// Debug builds only (#328): the wrap-up director's Plan inspector.
  static const tripFilmPlan = '/memory/:tripId/film-plan';

  /// Debug builds only (#345): the Sky Story film preview.
  static const skyStoryPreview = '/debug/sky-story';

  /// Debug builds only (#346): the Golden Vows film preview.
  static const goldenVowsPreview = '/debug/golden-vows';

  /// Debug builds only (#363): the Neon Night film preview.
  static const neonNightPreview = '/debug/neon-night';

  /// Debug builds only (#476): the Last Round film preview.
  static const lastRoundPreview = '/debug/last-round';
  static const fieldNotesPreview = '/debug/field-notes';
  static const firstSnowPreview = '/debug/first-snow';
}

abstract class RouteNames {
  static const splash = 'splash';
  static const guestLanding = 'guestLanding';
  static const login = 'login';
  static const signup = 'signup';
  static const forgotPassword = 'forgotPassword';
  static const resetPassword = 'resetPassword';
  static const meetDirector = 'meetDirector';
  static const analyticsConsent = 'analyticsConsent';
  static const home = 'home';
  static const expenses = 'expenses';
  static const expensesCompare = 'expensesCompare';
  static const profile = 'profile';
  static const bonusTasks = 'bonusTasks';
  static const bonusStarsByMemory = 'bonusStarsByMemory';
  static const createMemory = 'createMemory';
  static const keptMemory = 'keptMemory';
  static const tripPlan = 'tripPlan';
  static const tripChecklist = 'tripChecklist';
  static const tripJournal = 'tripJournal';
  static const tripBonusTasks = 'tripBonusTasks';
  static const tripWrapUp = 'tripWrapUp';
  static const tripFilmPlan = 'tripFilmPlan';
  static const skyStoryPreview = 'skyStoryPreview';
  static const goldenVowsPreview = 'goldenVowsPreview';
  static const neonNightPreview = 'neonNightPreview';
  static const lastRoundPreview = 'lastRoundPreview';
  static const fieldNotesPreview = 'fieldNotesPreview';
  static const firstSnowPreview = 'firstSnowPreview';
}

/// Query parameters shared between routes.
abstract class RouteQuery {
  /// On [RouteNames.forgotPassword]: the email already typed on Log in.
  static const email = 'email';

  /// On [RouteNames.tripWrapUp]: `from=memory` when the film was opened
  /// from the Kept Memory page, so it ends on "Back to memory" (#279).
  static const from = 'from';
  static const fromMemory = 'memory';
}
