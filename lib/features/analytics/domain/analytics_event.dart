/// Every event the app may send to PostHog (#670), with the properties it
/// may carry. `AnalyticsFilter` drops anything else, so a new one starts here
/// and in `docs/analytics.md`.
enum AnalyticsEvent {
  appOpened('app_opened'),
  signupFinished('signup_finished', {AnalyticsProperty.method}),

  directorOnboardingShown('director_onboarding_shown'),
  directorTurnedOn('director_turned_on', {AnalyticsProperty.source}),
  directorNotNow('director_not_now'),
  directorTurnedOff('director_turned_off'),

  memoryCreated('memory_created', {AnalyticsProperty.memoryIndex}),
  photoAdded('photo_added'),
  noteAdded('note_added'),
  planItemAdded('plan_item_added'),
  checklistItemAdded('checklist_item_added'),
  expenseAdded('expense_added'),

  filmButtonTapped('film_button_tapped', {
    AnalyticsProperty.isReady,
    AnalyticsProperty.isFirstFilm,
  }),
  filmWatchedToEnd('film_watched_to_end', {
    AnalyticsProperty.filmTemplate,
    AnalyticsProperty.isFirstFilm,
  }),
  previewSeen('preview_seen', {AnalyticsProperty.filmTemplate}),
  refreshCapHit('refresh_cap_hit'),

  unlockSheetShown('unlock_sheet_shown', {AnalyticsProperty.source}),
  unlockSheetClosed('unlock_sheet_closed_without_purchase', {
    AnalyticsProperty.source,
    AnalyticsProperty.product,
  }),
  purchaseCompleted('purchase_completed', {
    AnalyticsProperty.source,
    AnalyticsProperty.product,
  }),

  videoSaved('video_saved', {AnalyticsProperty.filmTemplate}),
  videoShared('video_shared', {AnalyticsProperty.filmTemplate});

  const AnalyticsEvent(this.wireName, [this.properties = const {}]);

  final String wireName;
  final Set<AnalyticsProperty> properties;
}

/// What an event may say. Values are numbers, yes / no, or a name from the
/// code, never text the user wrote.
enum AnalyticsProperty {
  filmTemplate('film_template'),
  isFirstFilm('is_first_film'),
  isReady('is_ready'),
  memoryIndex('memory_index'),
  method('method'),
  product('product'),
  source('source');

  const AnalyticsProperty(this.wireName);

  final String wireName;
}
