// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_done => 'Done';

  @override
  String get common_retry => 'Retry';

  @override
  String get common_upgrade => 'Upgrade';

  @override
  String get nav_home => 'Home';

  @override
  String get nav_expenses => 'Expenses';

  @override
  String get datePicker_defaultLabel => 'Pick a date';

  @override
  String placeholder_onItsWay(String title) {
    return '$title is on its way.';
  }

  @override
  String get error_network => 'Please check your connection.';

  @override
  String get error_permission => 'You do not have permission.';

  @override
  String get error_notFound => 'The requested data was not found.';

  @override
  String get error_unknown => 'An unknown error occurred. Try again later.';

  @override
  String get error_questPlanningClosed =>
      'This memory was logged after the trip ended, so there\'s nothing to plan.';

  @override
  String get error_authLink =>
      'That link has expired or was already used. If you\'ve already confirmed your email, just log in.';

  @override
  String get error_passwordResetLink =>
      'That reset link has expired or was already used. Send yourself a new one.';

  @override
  String get error_rateLimitedEmail =>
      'We\'ve sent too many emails for now. Please try again in a little while.';

  @override
  String get error_rateLimited =>
      'Too many attempts. Please wait a bit and try again.';

  @override
  String error_rateLimitedSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Too many attempts. Please wait $count seconds and try again.',
      one: 'Too many attempts. Please wait 1 second and try again.',
    );
    return '$_temp0';
  }

  @override
  String get common_back => 'Back';

  @override
  String common_dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String common_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get auth_logIn => 'Log in';

  @override
  String get auth_createAccount => 'Create account';

  @override
  String get auth_createMyAccount => 'Create my account';

  @override
  String get auth_titleLead => 'Begin your';

  @override
  String get auth_titleEmphasis => 'collection.';

  @override
  String get auth_nameLabel => 'Name';

  @override
  String get auth_nameHint => 'Ada Wong';

  @override
  String get auth_emailLabel => 'Email';

  @override
  String get auth_emailHint => 'ada@example.com';

  @override
  String get auth_passwordLabel => 'Password';

  @override
  String get auth_confirmPasswordLabel => 'Confirm password';

  @override
  String get auth_nameRequired => 'Enter your name.';

  @override
  String get auth_emailRequired => 'Enter your email.';

  @override
  String get auth_emailInvalid => 'Enter a valid email.';

  @override
  String get auth_passwordRequiredSignup => 'Enter a password.';

  @override
  String get auth_passwordRequiredLogin => 'Enter your password.';

  @override
  String get auth_passwordTooShort => 'At least 6 characters.';

  @override
  String get auth_passwordsMismatch => 'Passwords do not match.';

  @override
  String get auth_showPassword => 'Show';

  @override
  String get auth_hidePassword => 'Hide';

  @override
  String get auth_strengthWeak => 'Weak';

  @override
  String get auth_strengthGood => 'Good';

  @override
  String get auth_strengthStrong => 'Strong';

  @override
  String get auth_or => 'or';

  @override
  String get auth_signInWithApple => 'Sign in with Apple';

  @override
  String get auth_continueWithGoogle => 'Continue with Google';

  @override
  String get auth_checkInbox => 'Check your inbox';

  @override
  String auth_confirmationSent(String email) {
    return 'We sent a confirmation link to $email. Open it on this phone and you\'ll be signed straight in, or confirm anywhere and log in here.';
  }

  @override
  String get auth_backToLogin => 'Back to log in';

  @override
  String auth_resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get auth_resendEmail => 'Resend email';

  @override
  String get auth_sentAgain => 'Sent again ✓';

  @override
  String get auth_useDifferentEmail => 'Use a different email';

  @override
  String get auth_forgotPassword => 'Forgot password?';

  @override
  String get auth_forgotTitleLead => 'Reset your';

  @override
  String get auth_forgotTitleEmphasis => 'password.';

  @override
  String get auth_forgotIntro =>
      'Enter the email you signed up with and we\'ll send you a link to choose a new password.';

  @override
  String get auth_sendResetLink => 'Send reset link';

  @override
  String get auth_checkEmail => 'Check your email';

  @override
  String auth_resetLinkSent(String email) {
    return 'If there\'s a Storyni account for $email, we\'ve sent it a link to choose a new password. Open it on this phone.';
  }

  @override
  String get auth_sendNewLink => 'Send a new link';

  @override
  String get auth_newPasswordTitleLead => 'Choose a new';

  @override
  String get auth_newPasswordTitleEmphasis => 'password.';

  @override
  String get auth_newPasswordIntro => 'You\'ll use it to log in from now on.';

  @override
  String get auth_newPasswordLabel => 'New password';

  @override
  String get auth_saveNewPassword => 'Save password';

  @override
  String get auth_passwordUpdated => 'Password updated.';

  @override
  String get guest_eyebrow => 'Your memory companion';

  @override
  String get guest_headlineLead => 'Every memory,';

  @override
  String get guest_headlineEmphasis => 'beautifully captured.';

  @override
  String get guest_body =>
      'From big celebrations to spontaneous little adventures, some moments are just too good to forget. Plan them, live them, and let us turn the best bits into stories you\'ll want to revisit again and again.';

  @override
  String get guest_occasionWeddings => 'Weddings';

  @override
  String get guest_occasionTrips => 'Trips';

  @override
  String get guest_occasionBirthdays => 'Birthdays';

  @override
  String get guest_occasionMilestones => 'Milestones';

  @override
  String get guest_cta => 'Start capturing your moments';

  @override
  String get guest_howTitle => 'Make plans. Make memories. Make them last.';

  @override
  String get guest_stepBeforeEyebrow => 'The before';

  @override
  String get guest_stepBeforeTitle =>
      'Plan the fun. We\'ll handle the details.';

  @override
  String get guest_stepBeforeBody =>
      'Big weekend? Little adventure? Just a Tuesday worth remembering? Map out your plans, make your lists, and keep everything in one happy place.';

  @override
  String get guest_stepDuringEyebrow => 'The during';

  @override
  String get guest_stepDuringTitle => 'Live it up. Jot it down.';

  @override
  String get guest_stepDuringBody =>
      'Snap photos, drop little notes, and take on surprise challenges along the way. The best memories aren\'t always the ones you planned.';

  @override
  String get guest_stepAfterEyebrow => 'The after';

  @override
  String get guest_stepAfterTitle => 'Good times deserve a replay.';

  @override
  String get guest_stepAfterBody =>
      'When the adventure ends, watch your moments come together in a personal highlight film. Relive the magic and keep the memories.';

  @override
  String get guest_sampleMemoriesEyebrow => 'A few memories, kept';

  @override
  String get guest_sampleTokyo => 'Family trip to Tokyo';

  @override
  String get guest_sampleSolo => 'A solo getaway';

  @override
  String get guest_sampleAnniversary => 'Our anniversary';

  @override
  String get guest_sampleGraduation => 'Graduation';

  @override
  String get guest_sampleFood => 'A food lover\'s weekend';

  @override
  String get guest_sampleBucketList => 'A bucket-list moment';

  @override
  String get common_today => 'Today';

  @override
  String common_dayOf(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String common_starCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get home_greetingNoName => 'Hello!';

  @override
  String home_greeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get home_happeningNow => 'Happening now';

  @override
  String get home_comingUp => 'Coming up';

  @override
  String get home_keptForever => 'Kept forever';

  @override
  String get home_readyToKeep => 'Ready to keep';

  @override
  String get home_emptyTitle => 'No memories yet';

  @override
  String get home_emptyBody =>
      'Start your first memory and watch it become a journal you keep forever.';

  @override
  String get home_emptyCta => 'Create your first memory';

  @override
  String get home_keptForeverEmpty =>
      'No memories logged yet — they show up here once a trip wraps.';

  @override
  String home_statMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'memories',
      one: 'memory',
    );
    return '$_temp0';
  }

  @override
  String home_statPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'places',
      one: 'place',
    );
    return '$_temp0';
  }

  @override
  String home_statDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String get home_countdownToday => 'today';

  @override
  String home_countdownInDays(int days) {
    return 'in ${days}d';
  }

  @override
  String get home_datesTbd => 'Dates TBD';

  @override
  String home_questsPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quests planned',
      one: '1 quest planned',
    );
    return '$_temp0';
  }

  @override
  String get home_nothingPlanned => 'Nothing planned yet';

  @override
  String get home_planArrow => 'Plan →';

  @override
  String get home_actionPlan => 'Plan';

  @override
  String get home_actionExpenses => 'Expenses';

  @override
  String get home_actionJournal => 'Journal';

  @override
  String get home_coverOpenPlan => 'Open plan';

  @override
  String get home_coverOpenJournal => 'Open journal';

  @override
  String get home_checklist => 'Checklist';

  @override
  String home_packedProgress(int packed, int total) {
    return '$packed of $total packed →';
  }

  @override
  String get vibe_romantic => 'Romantic';

  @override
  String get vibe_adventure => 'Adventure';

  @override
  String get vibe_cultural => 'Cultural';

  @override
  String get vibe_chill => 'Chill';

  @override
  String get vibe_foodie => 'Foodie';

  @override
  String get vibe_roadTrip => 'Road trip';

  @override
  String get vibe_hikingCamping => 'Hiking & camping';

  @override
  String get vibe_wellness => 'Wellness';

  @override
  String get vibe_wildlife => 'Wildlife';

  @override
  String get vibe_nightlife => 'Nightlife';

  @override
  String get vibe_photography => 'Photography';

  @override
  String get trip_newMemory => 'New memory';

  @override
  String get trip_createTitleLead => 'What deserves';

  @override
  String get trip_createTitleEmphasis => 'a memory?';

  @override
  String get trip_nameLabel => 'Name it';

  @override
  String get trip_nameHint => 'e.g. Summer in Tokyo';

  @override
  String get trip_nameRequired => 'Give this memory a name.';

  @override
  String get trip_whereLabel => 'Where';

  @override
  String get trip_whereHint => 'Where?';

  @override
  String get trip_startsLabel => 'Starts';

  @override
  String get trip_endsLabel => 'Ends';

  @override
  String get trip_endBeforeStart => 'End date can\'t be before the start date.';

  @override
  String get trip_datesRequired => 'Add a start and end date.';

  @override
  String get trip_datesHint =>
      'Not sure yet? Pick your best guess you can change it later.';

  @override
  String get trip_vibeLabel => 'The vibe';

  @override
  String trip_vibesLimit(int count) {
    return 'Pick up to $count';
  }

  @override
  String trip_vibesChosen(int count) {
    return '$count chosen';
  }

  @override
  String get trip_createCta => 'Create memory';

  @override
  String trip_rewardNudge(String stars) {
    return 'Creating this earns $stars. Log a note each day and you\'ll unlock Storyteller.';
  }

  @override
  String get trip_coverChoose => 'Choose a cover';

  @override
  String get trip_coverUploadTitle => 'Upload a cover photo';

  @override
  String get trip_takePhoto => 'Take a photo';

  @override
  String get trip_chooseFromGallery => 'Choose from gallery';

  @override
  String get trip_deleteTitle => 'Delete this memory';

  @override
  String get trip_deleteConfirm => 'Yes! Delete it forever';

  @override
  String trip_noteDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days of notes',
      one: '1 day of notes',
    );
    return '$_temp0';
  }

  @override
  String trip_deleteConsequence(String photos, String notes) {
    return 'This removes $photos and $notes. Your earned stars are lost. It can\'t be undone.';
  }

  @override
  String get common_edit => 'Edit';

  @override
  String get common_delete => 'Delete';

  @override
  String get common_save => 'Save';

  @override
  String get toast_questDone => '+1 ✦ · quest done';

  @override
  String get toast_packed => '✦ Packed — nice';

  @override
  String get plan_eyebrow => 'The plan';

  @override
  String plan_daysTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days total',
      one: '1 day total',
    );
    return '$_temp0';
  }

  @override
  String get plan_noDates =>
      'Add dates to this memory to start planning your days.';

  @override
  String plan_dayN(int day) {
    return 'Day $day';
  }

  @override
  String plan_doneCount(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get plan_addQuest => '+ Add a quest';

  @override
  String plan_addQuestToDay(int day) {
    return '+ Add a quest to Day $day';
  }

  @override
  String get plan_addTitle => 'Add plan';

  @override
  String get plan_editTitle => 'Edit plan';

  @override
  String get plan_nameLabel => 'Name this plan';

  @override
  String get plan_nameHint => 'e.g. Pack the car';

  @override
  String get plan_nameRequired => 'Give this plan a name.';

  @override
  String get plan_timeLabel => 'Time (optional)';

  @override
  String get plan_noTime => 'No time set';

  @override
  String get plan_detailLabel => 'Detail (optional)';

  @override
  String get plan_detailHint => 'e.g. Cooler, blankets, hiking boots';

  @override
  String get manage_title => 'Edit this memory';

  @override
  String get manage_nameLabel => 'Name';

  @override
  String get manage_rename => 'Rename';

  @override
  String get manage_saveDates => 'Save dates';

  @override
  String get manage_deleteAndSave => 'Delete and save';

  @override
  String manage_datesConsequence(String range, String items) {
    return 'Outside $range: $items. They\'ll be deleted. This can\'t be undone.';
  }

  @override
  String manage_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String manage_questCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quests',
      one: '1 quest',
    );
    return '$_temp0';
  }

  @override
  String manage_bonusTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bonus tasks',
      one: '1 bonus task',
    );
    return '$_temp0';
  }

  @override
  String get manage_cover => 'Cover';

  @override
  String get manage_saveVibes => 'Save vibes';

  @override
  String manage_filmStyleChange(String from, String to) {
    return 'Film style: $from → $to';
  }

  @override
  String get manage_keptLocked =>
      'The film style is part of the kept film, so the vibes and dates stay as they are.';

  @override
  String manage_datesBlocked(String items, String days) {
    return '$items would fall outside these dates ($days). Pick dates that include them.';
  }

  @override
  String manage_and(String first, String second) {
    return '$first and $second';
  }

  @override
  String get checklist_title => 'Pack for the trip';

  @override
  String get checklist_emptyCategory => 'No items in this category yet.';

  @override
  String get checklist_addHint => 'Add something of your own...';

  @override
  String get checklist_essential => 'Essential';

  @override
  String checklist_packedOf(int checked, int total) {
    return '$checked of $total packed';
  }

  @override
  String get checklist_catTravelEssentials => 'Travel essentials';

  @override
  String get checklist_catClothingShoes => 'Clothing & shoes';

  @override
  String get checklist_catGadgetsTech => 'Gadgets & tech';

  @override
  String get checklist_catToiletriesHealth => 'Toiletries & health';

  @override
  String get checklist_catNiceToHaves => 'Nice-to-haves';

  @override
  String get journal_eyebrow => 'Journal';

  @override
  String get journal_editMemory => 'Edit memory';

  @override
  String journal_dayTitle(int day, String name) {
    return 'Day $day — $name';
  }

  @override
  String journal_noteStamp(int day, String date) {
    return 'Day $day · $date';
  }

  @override
  String get journal_noDates =>
      'Add dates to this memory to start your journal.';

  @override
  String get journal_dayNotYet => 'This day hasn\'t happened yet';

  @override
  String get journal_toDo => 'To Do';

  @override
  String get journal_todayToDo => 'Today\'s to do';

  @override
  String get journal_viewWrapUp => 'View wrap-up';

  @override
  String journal_wrapUpExplainer(String ask) {
    return 'Your film needs a little more to work with. $ask';
  }

  @override
  String journal_wrapUpAskPhotosAndNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count more photos and one note to unlock it.',
      one: 'Add 1 more photo and one note to unlock it.',
    );
    return '$_temp0';
  }

  @override
  String journal_wrapUpAskPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count more photos to unlock it.',
      one: 'Add 1 more photo to unlock it.',
    );
    return '$_temp0';
  }

  @override
  String get journal_wrapUpAskNote => 'Write one note to unlock it.';

  @override
  String journal_wrapUpAskPhotosHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Add $count more photos for the film ($hidden set to Don\'t show).',
      one: 'Add 1 more photo for the film ($hidden set to Don\'t show).',
    );
    return '$_temp0';
  }

  @override
  String journal_wrapUpAskPhotosAndNoteHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Add $count more photos and one note for the film ($hidden set to Don\'t show).',
      one:
          'Add 1 more photo and one note for the film ($hidden set to Don\'t show).',
    );
    return '$_temp0';
  }

  @override
  String journal_filmStyle(String style) {
    return 'Film style: $style';
  }

  @override
  String get film_styleNeonNight => 'Neon Night';

  @override
  String get film_styleGoldenVows => 'Golden Vows';

  @override
  String get film_styleSkyStory => 'Sky Story';

  @override
  String get film_styleFieldNotes => 'Field Notes';

  @override
  String get film_styleFirstSnow => 'First Snow';

  @override
  String get film_styleSunkissed => 'Sunkissed';

  @override
  String journal_wrapUpReqPhotos(int count) {
    return '$count photos in this memory';
  }

  @override
  String get journal_wrapUpReqNote => 'At least one note written';

  @override
  String journal_wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String get toast_noteSaved => '+1 ✦ · note saved';

  @override
  String get note_discardTitle => 'Discard your changes?';

  @override
  String get note_deleteTitle => 'Delete this note?';

  @override
  String get note_deleteBody =>
      'The note for this day will be removed. Its ✦1 star stays. This can\'t be undone.';

  @override
  String get note_keepNote => 'Keep note';

  @override
  String get note_keepWriting => 'Keep writing';

  @override
  String get note_discard => 'Discard';

  @override
  String get note_bodyHint => 'Keep going: type, or tap the mic and just talk.';

  @override
  String get note_micOff =>
      'Microphone is off. Turn it on in Settings, or just type.';

  @override
  String get note_voiceUnavailable =>
      'Voice isn\'t available right now only typing works.';

  @override
  String get note_typeSemantics => 'Type';

  @override
  String get note_dictateSemantics => 'Dictate';

  @override
  String get note_stopDictationSemantics => 'Stop dictation';

  @override
  String get dictation_tapToTalk => 'Tap to talk';

  @override
  String get dictation_tapToStop => 'Tap to stop';

  @override
  String get photo_addTitle => 'Add a photo';

  @override
  String get photo_detailsTitle => 'Add photo';

  @override
  String get photo_captionLabel => 'Caption (optional)';

  @override
  String get photo_captionHint => 'e.g. Sunset at the harbor';

  @override
  String get photo_placeLabel => 'Place (optional)';

  @override
  String get photo_placeHint => 'e.g. Old Town';

  @override
  String get toast_photoLogged => '+2 ✦ · photo logged';

  @override
  String toast_photosLogged(int points, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos logged',
      one: '1 photo logged',
    );
    return '+$points ✦ · $_temp0';
  }

  @override
  String get photo_uploadingTitle => 'Uploading photos';

  @override
  String photo_uploadingProgress(int current, int total) {
    return 'Uploading $current of $total…';
  }

  @override
  String get photo_uploadComplete => 'Upload complete';

  @override
  String photo_uploadSummary(int success, int failed) {
    return '$success uploaded, $failed failed.';
  }

  @override
  String photo_retryFailed(int count) {
    return 'Retry failed ($count)';
  }

  @override
  String get photo_locationTitle => 'Tag this photo with its location?';

  @override
  String photo_locationBody(String appName) {
    return '$appName can save where a photo was taken so it shows up in your journal and wrap-up. You can still add photos without this.';
  }

  @override
  String get photo_notNow => 'Not now';

  @override
  String get photo_allow => 'Allow';

  @override
  String get photo_deleteSemantics => 'Delete photo';

  @override
  String get expense_eyebrow => 'Expenses';

  @override
  String get expense_compareLink => 'Compare';

  @override
  String get expense_searchHint => 'Search memories';

  @override
  String get expense_sortLatest => 'Latest first';

  @override
  String get expense_sortBiggest => 'Biggest spender';

  @override
  String get expense_memoriesHeader => 'Memories';

  @override
  String expense_visibleOf(int visible, int total) {
    return '$visible of $total';
  }

  @override
  String get expense_noSearchMatch => 'No memories match your search.';

  @override
  String get expense_loadThreeMore => 'Load 3 more';

  @override
  String expense_loadMoreRemaining(int count) {
    return 'Load more ($count more)';
  }

  @override
  String get expense_addExpense => 'Add expense';

  @override
  String get expense_addShort => 'Expense';

  @override
  String get expense_emptyTitle => 'No expenses yet';

  @override
  String get expense_emptyBody =>
      'Add a memory first, then start tracking what you spend on it.';

  @override
  String get expense_byCategory => 'By category';

  @override
  String get expense_allExpenses => 'All expenses';

  @override
  String expense_itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String expense_durationShort(int days) {
    return '${days}d';
  }

  @override
  String get expense_totalSpent => 'Total spent';

  @override
  String get expense_perDayAvg => 'Per day avg';

  @override
  String get expense_biggestCategory => 'Biggest category';

  @override
  String get expense_pickMemoryTitle => 'Pick a memory above';

  @override
  String get expense_pickMemoryBody =>
      'You\'ll see the total, where it went, and every expense as you logged it.';

  @override
  String get expense_memoryLabel => 'Memory';

  @override
  String get expense_memoryRequired => 'Pick which memory this belongs to.';

  @override
  String get expense_descriptionLabel => 'Description';

  @override
  String get expense_descriptionHint => 'Sunset dinner';

  @override
  String get expense_descriptionRequired => 'What was it?';

  @override
  String get expense_amountLabel => 'Amount';

  @override
  String get expense_amountInvalid => 'Enter an amount greater than 0.';

  @override
  String get expense_categoryHeader => 'Category';

  @override
  String get expense_spentOn => 'Spent on';

  @override
  String expense_todayDate(String date) {
    return 'Today · $date';
  }

  @override
  String get expense_saveExpense => 'Save expense';

  @override
  String get expense_catFood => 'Food';

  @override
  String get expense_catDrinks => 'Drinks';

  @override
  String get expense_catTransport => 'Transport';

  @override
  String get expense_catAccommodation => 'Accommodation';

  @override
  String get expense_catActivities => 'Activities';

  @override
  String get expense_catShopping => 'Shopping';

  @override
  String get expense_catOther => 'Other';

  @override
  String get expense_editExpense => 'Edit expense';

  @override
  String get expense_amountError => 'Enter an amount above € 0';

  @override
  String get expense_descriptionPlaceholder => 'What was it? (optional)';

  @override
  String get expense_descriptionSemantic => 'Description, optional';

  @override
  String get expense_dayGroup => 'Day';

  @override
  String get expense_keypadGroup => 'Amount keypad';

  @override
  String get expense_keyDecimal => 'Decimal point';

  @override
  String get expense_keyDelete => 'Delete digit. Hold to clear';

  @override
  String get expense_clearAmount => 'Clear amount';

  @override
  String expense_memoryChipLabel(String name) {
    return 'Memory: $name. Change memory';
  }

  @override
  String get expense_switcherTitle => 'Add to which memory?';

  @override
  String get expense_nowBadge => 'Now';

  @override
  String get expense_saveAndAddAnother => 'Save & add another';

  @override
  String get expense_saveChanges => 'Save changes';

  @override
  String get expense_deleteExpenseSemantic => 'Delete expense';

  @override
  String expense_deleteConfirm(String name, String amount) {
    return 'Delete $name · $amount?';
  }

  @override
  String get expense_keep => 'Keep';

  @override
  String get expense_discardTitle => 'Discard this expense?';

  @override
  String get expense_discardKeep => 'Keep editing';

  @override
  String get expense_discardConfirm => 'Discard';

  @override
  String expense_addedToast(String memory, String total) {
    return '✓ Added to $memory · total $total';
  }

  @override
  String get expense_changesSavedToast => '✓ Changes saved';

  @override
  String expense_deletedToast(String name) {
    return '$name deleted';
  }

  @override
  String get expense_undo => 'Undo';

  @override
  String get expense_noAmount => 'No amount';

  @override
  String expense_savedAnnounce(String amount, String memory) {
    return 'Saved. $amount added to $memory';
  }

  @override
  String expense_rowSemantic(String name, String amount) {
    return 'Edit $name, $amount';
  }

  @override
  String get compare_eyebrow => 'Compare';

  @override
  String get compare_titleLead => 'Which trip cost';

  @override
  String get compare_titleEmphasis => 'what, really?';

  @override
  String get compare_hintPickTwo =>
      'Pick two memories to put their spending side by side.';

  @override
  String get compare_hintPickSecond => 'Now pick a second one.';

  @override
  String compare_hintReady(String a, String b) {
    return '$a vs $b — tap either to swap it out.';
  }

  @override
  String get compare_needTwo =>
      'Create at least two memories to compare their spending.';

  @override
  String get compare_doneComparing => 'Done comparing';

  @override
  String get compare_pickTwo => 'Pick two';

  @override
  String get compare_tableHeader => 'Financial comparison';

  @override
  String get compare_total => 'Total';

  @override
  String get compare_perDay => 'Per day';

  @override
  String compare_verdictSame(String a, String b) {
    return '$a and $b cost about the same overall.';
  }

  @override
  String compare_verdictSameButPerDay(
    String a,
    String b,
    String higher,
    String perDay,
    String cheaper,
  ) {
    return '$a and $b cost about the same overall, but $higher ran $perDay/day higher. $cheaper was the cheaper trip per day.';
  }

  @override
  String compare_verdictMore(String bigger, String total, String smaller) {
    return '$bigger cost $total more overall than $smaller.';
  }

  @override
  String compare_verdictMoreAndPerDay(
    String bigger,
    String total,
    String perDay,
    String cheaper,
  ) {
    return '$bigger cost $total more overall and ran $perDay/day higher too. $cheaper was the cheaper trip per day.';
  }

  @override
  String compare_verdictMoreButPerDay(
    String bigger,
    String total,
    String higher,
    String perDay,
    String cheaper,
  ) {
    return '$bigger cost $total more overall, but $higher ran $perDay/day higher. $cheaper was the cheaper trip per day.';
  }

  @override
  String get bonus_eyebrow => 'Bonus tasks';

  @override
  String get bonus_nextMemory => 'Next memory';

  @override
  String get bonus_upcomingLead => 'Your next tray opens';

  @override
  String bonus_upcomingEmphasis(String weekday, String date) {
    String _temp0 = intl.Intl.selectLogic(
      weekday,
      {
        'mon': 'Monday',
        'tue': 'Tuesday',
        'wed': 'Wednesday',
        'thu': 'Thursday',
        'fri': 'Friday',
        'sat': 'Saturday',
        'other': 'Sunday',
      },
    );
    return '$_temp0, $date';
  }

  @override
  String bonus_upcomingBody(int days, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'That\'s in $days days, when $title begins.',
      one: 'That\'s in 1 day, when $title begins.',
    );
    return '$_temp0 Nothing to do before then.';
  }

  @override
  String bonus_upcomingBodyTomorrow(String title) {
    return 'That\'s tomorrow, when $title begins. Nothing to do before then.';
  }

  @override
  String get bonus_trayPreview => 'What a tray looks like';

  @override
  String get bonus_trayCaption =>
      'Two small dares a day. Do one, both, or neither. They\'re never homework.';

  @override
  String get bonus_nothingEyebrow => 'Nothing on the way';

  @override
  String get bonus_nothingLead => 'Bonus tasks start';

  @override
  String get bonus_nothingEmphasisNext => 'with your next memory';

  @override
  String get bonus_nothingEmphasisFirst => 'with your first memory';

  @override
  String get bonus_nothingBody =>
      'Add one, even a rough one. Dares show up on its first day.';

  @override
  String get bonus_brandNewBody =>
      'A wedding, a weekend away, a birthday dinner. Anything you\'d want to keep.';

  @override
  String get bonus_createMemory => 'Create a memory';

  @override
  String get stars_yourStars => 'Your stars';

  @override
  String stars_acrossMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'across $count memories',
      one: 'across 1 memory',
    );
    return '$_temp0';
  }

  @override
  String get stars_photos => 'Photos';

  @override
  String get stars_notes => 'Notes';

  @override
  String get stars_quests => 'Quests';

  @override
  String get stars_bonusTasks => 'Bonus tasks';

  @override
  String stars_bonusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dares',
      one: '1 dare',
    );
    return '$_temp0';
  }

  @override
  String get stars_byMemory => 'By memory';

  @override
  String get stars_allMemories => 'All memories ›';

  @override
  String get stars_allMemoriesTitle => 'All memories';

  @override
  String get stars_earlierMemories => 'Earlier memories';

  @override
  String get stars_statusKept => 'Kept';

  @override
  String get stars_statusNow => 'Now';

  @override
  String get stars_statusUpcoming => 'Upcoming';

  @override
  String get stars_howCollect => 'How stars collect';

  @override
  String get stars_guideIntro =>
      'Every star you earn shows up here, sorted by where it came from.';

  @override
  String get stars_guidePhoto => 'A photo';

  @override
  String get stars_guideNote => 'A note';

  @override
  String get stars_guideQuest => 'A quest done';

  @override
  String get stars_guideBonus => 'A bonus task';

  @override
  String get stars_footer =>
      'Stars keep count of what you\'ve captured. They aren\'t points to spend, just a record of the memories you made.';

  @override
  String toast_dareDone(int points) {
    return '+$points ✦ · dare done';
  }

  @override
  String get bonus_streakSaverHeader => 'No rush · waits for you';

  @override
  String get bonus_completed => 'Completed';

  @override
  String bonus_completedDay(int day) {
    return 'Completed · Day $day';
  }

  @override
  String get bonus_openCamera => 'Open camera';

  @override
  String get bonus_maybeLater => 'Maybe later';

  @override
  String get bonus_stretchUnlocked => 'Unlocked · optional';

  @override
  String bonus_bothDone(int stars) {
    return 'Both done · ✦$stars today';
  }

  @override
  String get bonus_newOnesTomorrow => 'New ones tomorrow.';

  @override
  String get notif_promptTitle => 'Remind you while a memory is happening?';

  @override
  String notif_promptBody(String appName) {
    return '$appName can nudge you in the morning and in the evening while a memory is happening, so no day slips by unlogged but never after 9 pm. Turn it off any time in Settings.';
  }

  @override
  String notif_dayMorningTitle(int day, String name) {
    return 'Day $day of $name ✦';
  }

  @override
  String get notif_dayMorningBody =>
      'Two little dares are waiting. One photo is enough to keep today.';

  @override
  String notif_lastDayMorningTitle(String name) {
    return 'Last day of $name ✦';
  }

  @override
  String get notif_lastDayMorningBody =>
      'Make it count since today\'s dares are the last ones.';

  @override
  String get notif_eveningTitle => 'Still time for a dare';

  @override
  String get notif_eveningBody => 'Today\'s bonus tasks are waiting.';

  @override
  String get notif_nothingLoggedTitle => 'Nothing from today yet';

  @override
  String notif_nothingLoggedBody(String name) {
    return 'One photo or a line about $name — it takes ten seconds.';
  }

  @override
  String get notif_lastDayEveningTitle => 'Bonus tasks end tonight';

  @override
  String notif_lastDayEveningBody(String name) {
    return 'Log the last day of $name before it\'s gone.';
  }

  @override
  String notif_afterEndTitle(String name) {
    return '$name has ended';
  }

  @override
  String get notif_afterEndBody => 'Add your last notes and keep it forever.';

  @override
  String get notif_arrivalTitle => 'Your memory starts today ✦';

  @override
  String get notif_arrivalBody =>
      'Log the first moment and see what\'s waiting.';

  @override
  String get notif_channelName => 'Memory reminders';

  @override
  String get notif_channelDescription =>
      'Morning and evening nudges while a memory is happening.';

  @override
  String get profile_eyebrow => 'Profile';

  @override
  String get profile_defaultName => 'Your name';

  @override
  String profile_joined(String date) {
    return 'Joined $date';
  }

  @override
  String get profile_logOut => 'Log out';

  @override
  String get profile_achievements => 'Achievements';

  @override
  String profile_achievementProgressMemories(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current OF $target MEMORIES',
      one: '$current OF $target MEMORY',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressCountries(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current OF $target COUNTRIES',
      one: '$current OF $target COUNTRY',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressDays(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current OF $target DAYS',
      one: '$current OF $target DAY',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressStars(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current OF $target STARS',
      one: '$current OF $target STAR',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressPhotos(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current OF $target PHOTOS',
      one: '$current OF $target PHOTO',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementsEarned(int earned, int total) {
    return '$earned/$total earned';
  }

  @override
  String get profile_updatePhoto => 'Update your photo';

  @override
  String get profile_editTitle => 'Edit your profile';

  @override
  String get profile_nameLabel => 'Name';

  @override
  String get profile_bioLabel => 'Bio';

  @override
  String get profile_bioHint => 'A line about your travels';

  @override
  String profile_statMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'memories',
      one: 'memory',
    );
    return '$_temp0';
  }

  @override
  String profile_statCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'countries',
      one: 'country',
    );
    return '$_temp0';
  }

  @override
  String profile_statDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String profile_statStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'stars',
      one: 'star',
    );
    return '$_temp0';
  }

  @override
  String get wrapUp_openJournal => 'Open journal';

  @override
  String get wrapUp_keepForever => 'Keep forever';

  @override
  String get wrapUp_draftHint =>
      'This film updates as you add photos and notes. Keep it when it looks right.';

  @override
  String get wrapUp_refreshCappedHint =>
      'Your newest photos and notes will be fully worked into your film tomorrow.';

  @override
  String get wrapUp_keepConfirmTitle => 'Keep this film forever?';

  @override
  String get wrapUp_keepConfirmBody =>
      'Keeping makes this film final. You can still fix its title and remove photos later.';

  @override
  String get wrapUp_keepConfirm => 'Keep';

  @override
  String get wrapUp_notYet => 'Not yet';

  @override
  String get wrapUp_mute => 'Mute music';

  @override
  String get wrapUp_unmute => 'Play music';

  @override
  String get wrapUp_openMemory => 'Open memory';

  @override
  String get wrapUp_backToMemory => 'Back to memory';

  @override
  String keptMemory_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get keptMemory_playFilm => 'Play the film';

  @override
  String get keptMemory_slideshow => 'Slideshow';

  @override
  String get keptMemory_pause => 'Pause';

  @override
  String keptMemory_day(int day) {
    return 'Day $day';
  }

  @override
  String get keptMemory_plan => 'The plan';

  @override
  String keptMemory_planDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String keptMemory_planDay(int day) {
    return 'D$day';
  }

  @override
  String keptMemory_since(String date) {
    return 'Kept forever · since $date';
  }

  @override
  String get keptMemory_more => 'More';

  @override
  String keptMemory_viewerPosition(int day, int position, int total) {
    return 'Day $day · $position / $total';
  }

  @override
  String keptMemory_bonusTag(String prompt, int stars) {
    return 'Dare · $prompt · ✦$stars';
  }

  @override
  String wrapUp_photographs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photographs',
      one: 'photograph',
    );
    return '$_temp0';
  }

  @override
  String wrapUp_bonusTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bonus tasks',
      one: 'bonus task',
    );
    return '$_temp0';
  }

  @override
  String wrapUp_stars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'stars',
      one: 'star',
    );
    return '$_temp0';
  }

  @override
  String get wrapUp_footnoteClosing =>
      'None of which is the reason you\'ll remember it.';

  @override
  String get filmBuild_headline => 'Making your film';

  @override
  String get filmBuild_linePhotos => 'Gathering your photos';

  @override
  String get filmBuild_lineNotes => 'Reading your notes';

  @override
  String get filmBuild_lineMoments => 'Choosing the best moments';

  @override
  String get filmBuild_lineScenes => 'Setting the scenes';

  @override
  String get filmBuild_lineMusic => 'Adding the music';

  @override
  String get filmBuild_lineAlmost => 'Almost ready';

  @override
  String get filmBuild_lineLong => 'Taking a little longer than usual';

  @override
  String get filmBuild_failHeadline => 'We couldn’t make your film';

  @override
  String get filmBuild_failLine => 'Check your connection and try again.';

  @override
  String get filmBuild_tryAgain => 'Try again';

  @override
  String get filmBuild_close => 'Close';

  @override
  String get settings_header => 'Settings';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_memoryReminders => 'Memory reminders';

  @override
  String get settings_memoryRemindersSubtitle =>
      'Morning and evening while a memory is happening';

  @override
  String get settings_reduceFlashing => 'Reduce flashing';

  @override
  String get settings_reduceFlashingSubtitle => 'Softer flashes in party films';

  @override
  String get settings_reduceFlashingByPhone =>
      'On while your phone reduces motion';

  @override
  String get language_systemDefault => 'System default';

  @override
  String get language_sheetSubtitle => 'Changes apply right away.';

  @override
  String get language_footer =>
      'Only the app\'s labels change. Your notes, titles and captions stay exactly as you wrote them.';

  @override
  String language_toast(String name) {
    return 'Language: $name';
  }

  @override
  String get language_selfName => 'English';

  @override
  String language_name(String lang) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    return '$_temp0';
  }

  @override
  String language_systemFollows(String platform, String lang) {
    String _temp0 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'Follows your iPhone',
        'android': 'Follows your Android',
        'other': 'Follows your device',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    return '$_temp0 — $_temp1 right now';
  }

  @override
  String get dictation_title => 'Speak in…';

  @override
  String dictation_sheetSubtitle(String lang) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    return 'Only changes dictation. The app stays in $_temp0.';
  }

  @override
  String dictation_unavailableRow(String lang, String platform) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'iPhone',
        'android': 'phone',
        'other': 'device',
      },
    );
    String _temp2 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    return '$_temp0 · not available for speech on this $_temp1. You can still type in $_temp2.';
  }

  @override
  String get dictation_remember => 'We\'ll remember this for your next note.';

  @override
  String get dictation_notAvailable => 'Not available';

  @override
  String dictation_unavailableWarning(String lang, String platform) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'English',
        'ru': 'Russian',
        'et': 'Estonian',
        'other': 'English',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'iPhone',
        'android': 'phone',
        'other': 'device',
      },
    );
    return '$_temp0 speech recognition isn\'t available on this $_temp1.';
  }

  @override
  String get dictation_chooseAnother => 'Choose another language';

  @override
  String dictation_languageSemantics(String name) {
    return 'Dictation language: $name';
  }

  @override
  String get note_bodyHintUnavailable =>
      'Keep typing — or pick another language and speak.';

  @override
  String note_listeningIn(String code, String time) {
    return 'Listening · $code · $time';
  }

  @override
  String note_wordCountShort(int count) {
    return '$count W';
  }

  @override
  String get content_bonus_worst_photo_of_day_title =>
      'The worst photo of the day';

  @override
  String get content_bonus_worst_photo_of_day_detail =>
      'Not your best angle. Not your best moment. That\'s the point.';

  @override
  String get content_bonus_something_free_title => 'Find something free';

  @override
  String get content_bonus_something_free_detail =>
      'A view, a smile, a street performance: snap whatever cost you nothing today.';

  @override
  String get content_bonus_local_snack_title =>
      'Try a snack you can\'t get at home';

  @override
  String get content_bonus_local_snack_detail =>
      'Bonus points if you can\'t pronounce it.';

  @override
  String get content_bonus_menu_mystery_title =>
      'Order something you can\'t translate';

  @override
  String get content_bonus_menu_mystery_detail =>
      'Point at the menu and commit.';

  @override
  String get content_bonus_stranger_kindness_title =>
      'Capture a small kindness from a stranger';

  @override
  String get content_bonus_stranger_kindness_detail =>
      'A wave, a smile, directions when you were lost.';

  @override
  String get content_bonus_overheard_title =>
      'Photograph what you\'re listening to';

  @override
  String get content_bonus_overheard_detail =>
      'Street music, a language you don\'t speak, the sound of somewhere new.';

  @override
  String get content_bonus_souvenir_hunt_title =>
      'Photograph the tackiest souvenir you can find';

  @override
  String get content_bonus_souvenir_hunt_detail =>
      'You don\'t have to buy it. Just admire it.';

  @override
  String get content_bonus_sky_moment_title => 'Catch the sky doing something';

  @override
  String get content_bonus_sky_moment_detail =>
      'Sunset, storm clouds, an unreasonable number of stars.';

  @override
  String get content_bonus_local_transport_title =>
      'Document how you got around today';

  @override
  String get content_bonus_local_transport_detail =>
      'Bus, bike, boat, blistered feet — all valid.';

  @override
  String get content_bonus_unexpected_detour_title =>
      'Snap a detour you didn\'t plan';

  @override
  String get content_bonus_unexpected_detour_detail =>
      'The wrong turn that turned out fine.';

  @override
  String get content_bonus_color_hunt_title =>
      'Find the most colorful thing around you';

  @override
  String get content_bonus_color_hunt_detail =>
      'A wall, a market stall, someone\'s questionable fashion choice.';

  @override
  String get content_bonus_closeup_texture_title => 'Get up close on a texture';

  @override
  String get content_bonus_closeup_texture_detail =>
      'Cobblestones, tree bark, the weird pattern on your hotel bedspread.';

  @override
  String get content_bonus_reflection_shot_title => 'Catch a reflection';

  @override
  String get content_bonus_reflection_shot_detail =>
      'Water, glass, a suspiciously shiny spoon.';

  @override
  String get content_bonus_halfway_selfie_title =>
      'Take a halfway-there selfie';

  @override
  String get content_bonus_halfway_selfie_detail =>
      'Tired eyes optional. Big smile mandatory.';

  @override
  String get content_bonus_local_hangout_title =>
      'Photograph where the locals actually hang out';

  @override
  String get content_bonus_local_hangout_detail =>
      'Not the postcard spot but the real one.';

  @override
  String get content_bonus_comfort_food_title =>
      'Snap the meal that felt like home';

  @override
  String get content_bonus_comfort_food_detail =>
      'Even a thousand miles from it.';

  @override
  String get content_bonus_new_skill_title =>
      'Try something you\'ve never done before';

  @override
  String get content_bonus_new_skill_detail =>
      'A dance move, a dish, a language you\'re butchering on purpose.';

  @override
  String get content_bonus_market_haul_title =>
      'Document a market or shop visit';

  @override
  String get content_bonus_market_haul_detail =>
      'What did you almost buy and talk yourself out of?';

  @override
  String get content_bonus_quiet_moment_title =>
      'Capture a quiet moment mid-trip';

  @override
  String get content_bonus_quiet_moment_detail =>
      'Not everything has to be a highlight reel.';

  @override
  String get content_bonus_view_from_bed_title =>
      'Photograph the view from where you\'re staying';

  @override
  String get content_bonus_view_from_bed_detail =>
      'Balcony, window, or just a very honest ceiling.';

  @override
  String get content_bonus_unplanned_friend_title =>
      'Snap someone you met along the way';

  @override
  String get content_bonus_unplanned_friend_detail =>
      'A new friend, a fellow traveler, a very opinionated local cat.';

  @override
  String get content_bonus_touchdown_title => 'Mark the moment you arrived';

  @override
  String get content_bonus_touchdown_detail =>
      'Airport sign, train platform, that first breath of new air.';

  @override
  String get content_bonus_first_impression_title =>
      'Snap your very first impression';

  @override
  String get content_bonus_first_impression_detail =>
      'The view, the smell, the chaos just capture it before it becomes normal.';

  @override
  String get content_bonus_unpacking_ritual_title =>
      'Photograph your unpacking ritual';

  @override
  String get content_bonus_unpacking_ritual_detail =>
      'However messy. However fast.';

  @override
  String get content_bonus_last_look_title =>
      'Take one last look before you go';

  @override
  String get content_bonus_last_look_detail =>
      'The view, the room, the spot you\'ll miss most.';

  @override
  String get content_bonus_farewell_meal_title =>
      'Capture your final meal here';

  @override
  String get content_bonus_farewell_meal_detail =>
      'Make it count or make it whatever\'s left in the fridge.';

  @override
  String get content_bonus_souvenir_final_title =>
      'Photograph what you\'re bringing home';

  @override
  String get content_bonus_souvenir_final_detail => 'Physical or otherwise.';

  @override
  String get content_bonus_snap_anything_title => 'Snap anything at all';

  @override
  String get content_bonus_snap_anything_detail =>
      'Seriously. Anything. This one\'s just to get you started.';

  @override
  String get content_bonus_snap_suitecase_title => 'Snap your packing process';

  @override
  String get content_bonus_snap_suitecase_detail =>
      'Document the chaos of getting ready for your trip.';

  @override
  String get content_bonus_stranger_portrait_title =>
      'Ask a stranger if you can take their photo';

  @override
  String get content_bonus_stranger_portrait_detail =>
      'Bonus vulnerability points. They\'ll probably say yes.';

  @override
  String get content_bonus_no_phone_hour_title =>
      'Go an hour without checking your phone, then tell us what you noticed';

  @override
  String get content_bonus_no_phone_hour_detail =>
      'Write it, don\'t just remember it.';

  @override
  String get content_bonus_try_the_dare_title =>
      'Do the thing you keep talking yourself out of';

  @override
  String get content_bonus_try_the_dare_detail => 'You know the one.';

  @override
  String get content_bonus_milestone_week_one_title =>
      'One week in. How has this trip changed you already?';

  @override
  String get content_bonus_milestone_week_one_detail =>
      'A photo and a moment of honesty.';

  @override
  String get content_bonus_milestone_two_weeks_title =>
      'Two weeks deep. What do you know now that you didn\'t at the start?';

  @override
  String get content_bonus_milestone_two_weeks_detail =>
      'Capture the moment it clicked.';

  @override
  String get content_bonus_milestone_three_weeks_title =>
      'Three weeks out. What will you miss most when this ends?';

  @override
  String get content_bonus_milestone_three_weeks_detail =>
      'Say it before you have to.';

  @override
  String get content_bonus_streak_saver_checkin_title => 'Just check in';

  @override
  String get content_bonus_streak_saver_checkin_detail =>
      'No pressure, no theme just one photo of wherever you are right now.';

  @override
  String get content_achievement_first_adventure_title => 'First Adventure';

  @override
  String get content_achievement_first_adventure_description =>
      'Log your first memory.';

  @override
  String get content_achievement_globetrotter_title => 'World Wanderer';

  @override
  String get content_achievement_globetrotter_description =>
      'Visit 10 countries.';

  @override
  String get content_achievement_century_title => '100 Days Deep';

  @override
  String get content_achievement_century_description =>
      'Capture 100 days of travel.';

  @override
  String get content_achievement_star_collector_title => 'Star Collector';

  @override
  String get content_achievement_star_collector_description =>
      'Earn 250 stars.';

  @override
  String get content_achievement_shutterbug_title => 'Say Cheese';

  @override
  String get content_achievement_shutterbug_description =>
      'Add 50 photos to your memories.';

  @override
  String get content_achievement_storyteller_title => 'Storyteller';

  @override
  String get content_achievement_storyteller_description =>
      'Write notes on 20 days.';

  @override
  String get content_achievement_jetsetter_title => 'Wanderlust Certified';

  @override
  String get content_achievement_jetsetter_description => 'Log 5 memories.';

  @override
  String get content_achievement_legend_title => 'Legend';

  @override
  String get content_achievement_legend_description => 'Earn 1000 stars.';

  @override
  String get content_checklist_passport => 'Passport';

  @override
  String get content_checklist_visa_documents => 'Visa documents';

  @override
  String get content_checklist_travel_insurance => 'Travel insurance';

  @override
  String get content_checklist_boarding_passes_tickets =>
      'Boarding passes / tickets';

  @override
  String get content_checklist_id_card => 'ID card';

  @override
  String get content_checklist_local_currency_cash => 'Local currency cash';

  @override
  String get content_checklist_credit_debit_cards => 'Credit / debit cards';

  @override
  String get content_checklist_phone_charger => 'Phone charger';

  @override
  String get content_checklist_underwear => 'Underwear';

  @override
  String get content_checklist_comfortable_walking_shoes =>
      'Comfortable walking shoes';

  @override
  String get content_checklist_t_shirts => 'T-shirts';

  @override
  String get content_checklist_jacket => 'Jacket';

  @override
  String get content_checklist_swimsuit => 'Swimsuit';

  @override
  String get content_checklist_sleepwear => 'Sleepwear';

  @override
  String get content_checklist_sunglasses => 'Sunglasses';

  @override
  String get content_checklist_toothbrush_toothpaste =>
      'Toothbrush & toothpaste';

  @override
  String get content_checklist_prescription_medications =>
      'Prescription medications';

  @override
  String get content_checklist_first_aid_kit => 'First aid kit';

  @override
  String get content_checklist_sunscreen => 'Sunscreen';

  @override
  String get content_checklist_deodorant => 'Deodorant';

  @override
  String get content_checklist_hand_sanitizer => 'Hand sanitizer';

  @override
  String get content_checklist_shampoo_conditioner => 'Shampoo & conditioner';

  @override
  String get content_checklist_contact_lenses_or_glasses =>
      'Contact lenses or glasses';

  @override
  String get content_checklist_phone => 'Phone';

  @override
  String get content_checklist_charging_cables => 'Charging cables';

  @override
  String get content_checklist_power_adapter => 'Power adapter';

  @override
  String get content_checklist_portable_battery_pack => 'Portable battery pack';

  @override
  String get content_checklist_headphones => 'Headphones';

  @override
  String get content_checklist_camera => 'Camera';

  @override
  String get content_checklist_sim_card_or_esim => 'SIM card or eSIM';

  @override
  String get content_checklist_travel_pillow => 'Travel pillow';

  @override
  String get content_checklist_reusable_water_bottle => 'Reusable water bottle';

  @override
  String get content_checklist_snacks => 'Snacks';

  @override
  String get content_checklist_packing_cubes => 'Packing cubes';

  @override
  String get content_checklist_earplugs_eye_mask => 'Earplugs & eye mask';

  @override
  String get content_checklist_travel_journal => 'Travel journal';

  @override
  String get content_checklist_umbrella => 'Umbrella';

  @override
  String get film_inTheFilm => 'In the film';

  @override
  String get film_choiceShow => 'Show in the film';

  @override
  String get film_choiceHide => 'Don\'t show';

  @override
  String get film_choiceHiddenHint =>
      'This photo stays in your journal, just not in the film.';

  @override
  String get photoView_close => 'Close photo';

  @override
  String get photoView_previous => 'Previous photo';

  @override
  String get photoView_next => 'Next photo';

  @override
  String photoView_position(int index, int total) {
    return 'Photo $index of $total';
  }

  @override
  String photoView_timeLabel(String time, String period) {
    return 'Photo time, $time, $period. Change time';
  }

  @override
  String get photoView_filmGroup => 'Wrap-up film';

  @override
  String get photoView_notePlaceholder => 'Add a note about this moment…';

  @override
  String get photoView_noteEdit => 'Edit';

  @override
  String get photoView_noteTitle => 'Note';

  @override
  String photoView_noteTooLong(int count, int max) {
    return 'Too long · $count / $max';
  }

  @override
  String get photoView_noteSaveFailed => 'Couldn\'t save';

  @override
  String photoView_deleteBody(int day) {
    return 'It\'s removed from Day $day and from the film. You can\'t undo this.';
  }

  @override
  String photoView_deleteBodyWithNote(int day) {
    return 'It\'s removed from Day $day and from the film, with its note. You can\'t undo this.';
  }

  @override
  String get photoView_keepIt => 'Keep it';

  @override
  String get film_outOfDate => 'Photos changed · Rebuild film';

  @override
  String get skyStory_eyebrowStory => 'A memory story';

  @override
  String skyStory_day(int day) {
    return 'Day $day';
  }

  @override
  String get skyStory_partMorning => 'morning';

  @override
  String get skyStory_partAfternoon => 'afternoon';

  @override
  String get skyStory_partEvening => 'evening';

  @override
  String get goldenVows_packedHeading => 'Before the big day';

  @override
  String goldenVows_packedCount(int packed, int total) {
    return 'What we packed · $packed of $total';
  }

  @override
  String get goldenVows_plannedHeading => 'What we planned';

  @override
  String get goldenVows_heartTitle => 'Every moment';

  @override
  String goldenVows_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moments',
      one: '1 moment',
    );
    return '$_temp0';
  }

  @override
  String goldenVows_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: 'One day',
    );
    return '$_temp0';
  }

  @override
  String get goldenVows_endLine => 'Forever starts here';

  @override
  String skyStory_days(int first, int last) {
    return 'Days $first–$last';
  }

  @override
  String skyStory_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String skyStory_photosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$_temp0';
  }

  @override
  String skyStory_morning(String weekday) {
    return '$weekday morning';
  }

  @override
  String skyStory_afternoon(String weekday) {
    return '$weekday afternoon';
  }

  @override
  String skyStory_evening(String weekday) {
    return '$weekday evening';
  }

  @override
  String skyStory_night(String weekday) {
    return '$weekday night';
  }

  @override
  String skyStory_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moments',
      one: '1 moment',
    );
    return '$_temp0';
  }

  @override
  String get skyStory_tagline => 'Every memory, beautifully captured';

  @override
  String get neonNight_planTitle => 'Tonight\'s plan';

  @override
  String get neonNight_burst => 'Burst';

  @override
  String neonNight_noteTag(String number) {
    return 'Note $number';
  }

  @override
  String get neonNight_headline => 'What a night';

  @override
  String neonNight_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moments',
      one: '$count moment',
    );
    return '$_temp0';
  }

  @override
  String neonNight_photos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String neonNight_notes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '$count note',
    );
    return '$_temp0';
  }

  @override
  String neonNight_ticks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ticks',
      one: '$count tick',
    );
    return '$_temp0';
  }

  @override
  String neonNight_planMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
    );
    return '$_temp0';
  }

  @override
  String timeline_afterMidnight(String date) {
    return 'After midnight · $date';
  }

  @override
  String get timeline_later => 'Later';

  @override
  String get timeline_earlierNote => 'Earlier note';

  @override
  String get timeline_justNow => 'Just now';

  @override
  String timeline_writtenOn(String date) {
    return 'Written $date';
  }

  @override
  String timeline_lastEdited(String time, String words) {
    return 'Last edited $time · $words';
  }

  @override
  String get timeline_more => 'more';

  @override
  String get timeline_less => 'less';

  @override
  String timeline_onPhoto(String time) {
    return 'On photo · $time';
  }

  @override
  String timeline_photoNotInFilm(String label) {
    return '$label, not in the film';
  }

  @override
  String get timeline_photoGeneric => 'Photo';

  @override
  String get timeline_filmEntry => 'Film';

  @override
  String get timeline_filmWatchAgain => 'Watch again';

  @override
  String timeline_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String timeline_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get timeline_capturePhoto => 'Photo';

  @override
  String get timeline_captureNote => 'Note';

  @override
  String get timeline_addPhotoSemantics => 'Add a photo';

  @override
  String get timeline_addNoteSemantics => 'Add a note';

  @override
  String get timeline_editNote => 'Edit note';

  @override
  String get timeline_deleteNote => 'Delete note';

  @override
  String timeline_deleteTitle(String time) {
    return 'Delete the $time note?';
  }

  @override
  String get timeline_deleteBody =>
      'It\'s removed from this day and won\'t appear in your film. Photos stay. This can\'t be undone.';

  @override
  String get timeline_deleteUpdatesFilm =>
      'If it\'s in your film, the film will be updated without it.';

  @override
  String get timeline_keep => 'Keep';

  @override
  String get timeline_noteUpdated => 'Note updated';

  @override
  String get timeline_noteDeleted => 'Note deleted';

  @override
  String get timeline_noteSavedNoStar => 'Note saved';

  @override
  String timeline_emptyTitle(String weekday) {
    return 'Nothing written for $weekday yet';
  }

  @override
  String get timeline_emptyWrite => '✎ Write the first note';

  @override
  String get timeline_emptyOrPhoto => 'or add a photo';

  @override
  String get timeline_emptyLine => 'The first line goes here…';

  @override
  String note_stampNew(String time) {
    return 'New note · $time';
  }

  @override
  String note_stampEdit(String time) {
    return 'Edit note · $time';
  }

  @override
  String get photoNote_add => '✎ Add a note to this photo';

  @override
  String photoNote_listLabel(int count) {
    return 'Notes on this photo · $count';
  }

  @override
  String note_stampPhoto(String time) {
    return 'Photo note · $time';
  }

  @override
  String note_onThisPhoto(String time) {
    return 'On this photo · $time';
  }

  @override
  String get note_photoHint => 'What was happening here? Type, or tap the mic.';

  @override
  String get nav_createMemory => 'Create a memory';

  @override
  String get timeline_deletePhoto => 'Delete photo';

  @override
  String get timeline_deletePhotoTitle => 'Delete this photo?';

  @override
  String get timeline_photoDeleted => 'Photo deleted';

  @override
  String photo_movePromptTitle(String date) {
    return 'This photo was taken on $date';
  }

  @override
  String photo_movePromptBody(String date) {
    return 'Add it to $date instead?';
  }

  @override
  String photo_moveBatchTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos were taken on other days',
      one: '1 photo was taken on another day',
    );
    return '$_temp0';
  }

  @override
  String get photo_moveBatchBody =>
      'Add them to the days they were taken instead?';

  @override
  String get photo_moveAction => 'Move';

  @override
  String get photo_keepHere => 'Keep here';

  @override
  String get photo_addedLater => 'added later';

  @override
  String get timeline_addedLater => 'added later';

  @override
  String get timeline_editTime => 'Edit time';

  @override
  String get lastRound_specialsTitle => 'Tonight\'s specials';

  @override
  String lastRound_specialsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
    );
    return '$_temp0';
  }

  @override
  String lastRound_round(String number) {
    String _temp0 = intl.Intl.selectLogic(
      number,
      {
        '1': 'Round one',
        '2': 'Round two',
        '3': 'Round three',
        '4': 'Round four',
        '5': 'Round five',
        'other': 'Round $number',
      },
    );
    return '$_temp0';
  }

  @override
  String lastRound_chapterTag(String number, String count) {
    return 'Ch $number/$count';
  }

  @override
  String get lastRound_wallOfShame => 'The wall of shame';

  @override
  String get lastRound_lastOrders => 'Last orders';

  @override
  String lastRound_prints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prints',
      one: '$count print',
    );
    return '$_temp0';
  }

  @override
  String lastRound_noteTag(String number) {
    return 'Note $number';
  }

  @override
  String get lastRound_headline => 'One more round';

  @override
  String get lastRound_receiptPlaces => 'Places';

  @override
  String get lastRound_receiptPhotos => 'Photos';

  @override
  String get lastRound_receiptNotes => 'Notes';

  @override
  String get lastRound_receiptHours => 'Hours out';

  @override
  String get lastRound_receiptTotal => 'Total: one great night';

  @override
  String get fieldNotes_plan => 'The plan';

  @override
  String fieldNotes_day(int day) {
    return 'Day $day';
  }

  @override
  String fieldNotes_days(int first, int last) {
    return 'Days $first–$last';
  }

  @override
  String get fieldNotes_roll => 'Roll 01';

  @override
  String fieldNotes_noteDay(int day) {
    return 'day $day';
  }

  @override
  String fieldNotes_countDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '$count note',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '$count place',
    );
    return '$_temp0';
  }

  @override
  String get fieldNotes_stampRing => 'Storyni · Field notes · ';

  @override
  String fieldNotes_signature(String name, String month) {
    return 'Storyni · $name · $month';
  }

  @override
  String fieldNotes_signatureNoName(String month) {
    return 'Storyni · $month';
  }

  @override
  String createMemory_stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get createMemory_coverTitle => 'Pick a cover';

  @override
  String get createMemory_nameError =>
      'Give it a name — a working title is fine.';

  @override
  String get createMemory_whereTitle => 'Where is it?';

  @override
  String get createMemory_datesTitle => 'When is it?';

  @override
  String get createMemory_vibesTitle => 'What\'s the vibe?';

  @override
  String get createMemory_next => 'Next →';

  @override
  String get createMemory_skip => 'Skip this step';

  @override
  String get createMemory_datesLabel => 'Dates';

  @override
  String createMemory_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get createMemory_datesEmpty => 'Pick the days';

  @override
  String get createMemory_hintEmpty =>
      'Press and drag across the days — or tap the first and the last.';

  @override
  String createMemory_hintFirstDay(String date) {
    return 'Now tap the last day — or $date again for one day';
  }

  @override
  String get createMemory_hintSwapped => '↺ Swapped so it reads forward';

  @override
  String get createMemory_errorDatesEmpty => 'Pick the days it happened.';

  @override
  String createMemory_errorDatesOnlyStart(String date) {
    return 'Tap the last day — or $date again for a one-day memory.';
  }

  @override
  String get createMemory_quickToday => 'Today';

  @override
  String get createMemory_quickWeekend => 'This weekend';

  @override
  String get createMemory_quickWeek => '1 week';

  @override
  String get createMemory_quickTwoWeeks => '2 weeks';

  @override
  String get createMemory_quickMonth => '1 month';

  @override
  String get createMemory_dayToday => ', today';

  @override
  String get createMemory_dayRangeStart => ', range start';

  @override
  String get createMemory_dayRangeEnd => ', range end';

  @override
  String get createMemory_dayInRange => ', in range';

  @override
  String get createMemory_daySelectedOne => ', selected, one day';

  @override
  String get createMemory_dayFirstPicked => ', first day picked';

  @override
  String get createMemory_actionStartEarlier => 'Move start one day earlier';

  @override
  String get createMemory_actionStartLater => 'Move start one day later';

  @override
  String get createMemory_actionEndEarlier => 'Move end one day earlier';

  @override
  String get createMemory_actionEndLater => 'Move end one day later';

  @override
  String createMemory_announceFirstDay(String date) {
    return 'First day $date. Now pick the last day.';
  }

  @override
  String createMemory_announceRange(String range, String days) {
    return 'Dates $range, $days';
  }

  @override
  String createMemory_announceStep(int step, int total, String name) {
    return 'Step $step of $total, $name';
  }

  @override
  String createMemory_announceOptional(String step) {
    return '$step, optional';
  }

  @override
  String get createMemory_stepCover => 'Cover';

  @override
  String get createMemory_stepName => 'Name';

  @override
  String get createMemory_stepWhere => 'Where';

  @override
  String get createMemory_stepDates => 'Dates';

  @override
  String get createMemory_stepVibes => 'Vibes';

  @override
  String get createMemory_toastCreated => '✦ +10 stars · memory created';

  @override
  String get editDates_title => 'Edit dates';

  @override
  String get editDates_change => 'Change dates';

  @override
  String get timePicker_titleQuest => 'Quest time';

  @override
  String get timePicker_titleNote => 'Note time';

  @override
  String get timePicker_titlePhoto => 'Photo time';

  @override
  String get timePicker_periodDawn => 'Dawn';

  @override
  String get timePicker_periodMorning => 'Morning';

  @override
  String get timePicker_periodMidday => 'Midday';

  @override
  String get timePicker_periodAfternoon => 'Afternoon';

  @override
  String get timePicker_periodGoldenHour => 'Golden hour';

  @override
  String get timePicker_periodNight => 'Night';

  @override
  String get timePicker_untimed => 'Untimed';

  @override
  String get timePicker_typeHour => 'Type the hour';

  @override
  String get timePicker_typeMinutes => 'Type the minutes';

  @override
  String get timePicker_errorHours24 => 'Hours go up to 23';

  @override
  String get timePicker_errorHours12 => 'Hours go from 1 to 12';

  @override
  String get timePicker_errorMinutes => 'Minutes go up to 59';

  @override
  String timePicker_hoursLabel(String value) {
    return 'Hours, $value. Double-tap to type.';
  }

  @override
  String timePicker_minutesLabel(String value) {
    return 'Minutes, $value. Double-tap to type.';
  }

  @override
  String get timePicker_hoursNotSet => 'Hours, not set. Double-tap to type.';

  @override
  String get timePicker_minutesNotSet =>
      'Minutes, not set. Double-tap to type.';

  @override
  String get timePicker_hoursField => 'Hours';

  @override
  String get timePicker_minutesField => 'Minutes';

  @override
  String get timePicker_padBackspace => 'Delete a digit';

  @override
  String get timePicker_padDone => 'Close the number pad';

  @override
  String get timePicker_earlier => 'One minute earlier';

  @override
  String get timePicker_later => 'One minute later';

  @override
  String get timePicker_meridiemGroup => 'AM or PM';

  @override
  String get timePicker_dialLabel => 'Time of day';

  @override
  String get timePicker_dialNoTime => 'No time set';

  @override
  String timePicker_dialValue(String time, String period) {
    return '$time, $period';
  }

  @override
  String get timePicker_untimedHint => 'Drag here or pick a time to set one';

  @override
  String get timePicker_quickGroup => 'Quick picks';

  @override
  String get timePicker_quickNow => 'Now';

  @override
  String get timePicker_quickMorning => 'Morning';

  @override
  String get timePicker_quickNoon => 'Noon';

  @override
  String get timePicker_quickEvening => 'Evening';

  @override
  String get timePicker_quickNight => 'Night';

  @override
  String get timePicker_noTime => 'No time';

  @override
  String get timePicker_noTimeSub => 'The quest sits in the day without a time';

  @override
  String get timePicker_announceNoTime => 'No time. This item stays untimed.';

  @override
  String timePicker_announceTime(String time) {
    return '$time';
  }

  @override
  String get error_noFilmPass => 'You have no Film passes left.';

  @override
  String get error_filmNotReady =>
      'This memory\'s film isn\'t ready yet. Add a few more photos first.';

  @override
  String get error_filmLocked => 'Unlock this film before keeping it forever.';

  @override
  String get filmPreview_headline => 'Watch the whole film';

  @override
  String filmPreview_days(int from, int to) {
    return 'Days $from–$to';
  }

  @override
  String filmPreview_day(int day) {
    return 'Day $day';
  }

  @override
  String filmPreview_moreSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more seconds',
      one: '$count more second',
    );
    return '$_temp0';
  }

  @override
  String filmPreview_moreMinutes(int minutes, int seconds) {
    return '$minutes min $seconds s more';
  }

  @override
  String filmPreview_dataLine(String days, String time) {
    return '$days · $time';
  }

  @override
  String get filmPreview_usePass => 'Use 1 Film pass';

  @override
  String get filmPreview_unlock => 'Unlock your full film';

  @override
  String get filmPreview_notNow => 'Not now';

  @override
  String get filmPreview_unlocked => '✓ Your full film is unlocked';

  @override
  String get filmPreview_offline =>
      'You\'re offline. Connect to unlock your film.';

  @override
  String get filmOptions_title => 'Unlock your film';

  @override
  String get filmOptions_titleProfile => 'Unlock your films';

  @override
  String filmOptions_chapters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters',
      one: '$count chapter',
    );
    return '$_temp0';
  }

  @override
  String get filmOptions_passTitle => 'Film pass';

  @override
  String get filmOptions_passLine => 'One film, forever.';

  @override
  String get filmOptions_threeTitle => '3 Film passes';

  @override
  String get filmOptions_threeLine => 'Your next three films.';

  @override
  String filmOptions_threeBadge(int percent) {
    return 'Save $percent%';
  }

  @override
  String get filmOptions_proTitle => 'Pro';

  @override
  String get filmOptions_proLine => 'Every film.';

  @override
  String get filmOptions_proBadge => 'Best value';

  @override
  String get filmOptions_perYear => 'per year';

  @override
  String filmOptions_buyPass(String price) {
    return 'Unlock for $price';
  }

  @override
  String filmOptions_buyThree(String price) {
    return 'Get 3 passes · $price';
  }

  @override
  String filmOptions_buyPro(String price) {
    return 'Go Pro · $price/yr';
  }

  @override
  String get filmOptions_threeNote => '1 used now · 2 saved';

  @override
  String get filmOptions_proNote => 'Renews yearly. Cancel anytime.';

  @override
  String get filmOptions_restore => 'Restore purchases';

  @override
  String get filmOptions_terms => 'Terms';

  @override
  String get filmOptions_privacy => 'Privacy';

  @override
  String get filmOptions_loading => 'Opening the App Store…';

  @override
  String get filmOptions_unlockedTitle => 'Your full film is unlocked';

  @override
  String get filmOptions_unlockedLine => 'Picking up at chapter 2…';

  @override
  String get filmOptions_proDoneTitle => 'You\'re Pro';

  @override
  String get filmOptions_proDoneLine => 'Every film, unlocked.';

  @override
  String get filmOptions_passesAdded => 'Passes added';

  @override
  String get filmOptions_failedTitle => 'Couldn\'t reach the App Store';

  @override
  String get filmOptions_failedLine => 'Nothing was charged.';

  @override
  String get filmOptions_tryAgain => 'Try again';

  @override
  String get filmOptions_pendingTitle => 'Waiting for approval';

  @override
  String get filmOptions_pendingLine =>
      'Your film unlocks once it\'s approved.';

  @override
  String get filmOptions_confirmingTitle => 'Almost there';

  @override
  String get filmOptions_confirmingLine =>
      'Your purchase is being confirmed. It shows up in a moment.';

  @override
  String get filmOptions_restoreNone => 'No purchases found for this Apple ID.';

  @override
  String get timeline_filmPreview => 'Preview';

  @override
  String get timeline_filmMaking => 'Making…';

  @override
  String get timeline_filmMakingSemantics => 'Making your film';

  @override
  String get timeline_filmPreviewSemantics => 'Preview film';

  @override
  String get journal_secondMemoryNote =>
      'Your journal is always free. Next films unlock with a Film pass or Pro.';

  @override
  String get journal_secondMemoryGotIt => 'Got it';

  @override
  String get plan_sectionLabel => 'Your plan';

  @override
  String get plan_first => 'Your first film is on us';

  @override
  String get plan_free => 'Unlock films with a Film pass or Pro';

  @override
  String plan_passes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Film passes',
      one: '$count Film pass',
    );
    return '$_temp0';
  }

  @override
  String plan_proRenews(String date) {
    return 'Pro · renews $date';
  }

  @override
  String get plan_seeOptions => 'See options';

  @override
  String get plan_buyMore => 'Buy more';

  @override
  String get plan_manage => 'Manage subscription ↗';

  @override
  String get plan_restored => 'Purchases restored';

  @override
  String get plan_loadFailed => 'Couldn\'t load your plan';

  @override
  String get filmSave_video => 'Save video';

  @override
  String get filmSave_options => 'Film options';

  @override
  String filmSave_inlineSaving(String pct) {
    return 'Saving · $pct';
  }

  @override
  String get filmSave_headline => 'Saving your film';

  @override
  String filmSave_line(String pct) {
    return '$pct · keep Storyni open';
  }

  @override
  String get filmSave_cancel => 'Cancel';

  @override
  String get filmSave_doneHeadline => 'Saved to Photos';

  @override
  String get filmSave_share => 'Share';

  @override
  String get filmSave_done => 'Done';

  @override
  String filmSave_pausedHeadline(String pct) {
    return 'Paused at $pct';
  }

  @override
  String get filmSave_continue => 'Continue';

  @override
  String get filmSave_failHeadline => 'Couldn’t save the video';

  @override
  String get filmSave_tryAgain => 'Try again';

  @override
  String get filmSave_spaceHeadline => 'Not enough space on your phone';

  @override
  String filmSave_spaceLine(int mb) {
    return 'Free up about $mb MB and try again.';
  }

  @override
  String get filmSave_permissionHeadline => 'Storyni can’t save to Photos';

  @override
  String get filmSave_openSettings => 'Open Settings';

  @override
  String filmSave_announceProgress(String pct) {
    return 'Saving your film, $pct';
  }

  @override
  String get profile_deleteAccount => 'Delete account';

  @override
  String get deleteAccount_title => 'Delete your account?';

  @override
  String get deleteAccount_body =>
      'This deletes your account and everything in it, for good: every memory with its photos, notes, quests and expenses, and every film. It can\'t be undone.';

  @override
  String get deleteAccount_passes => 'Unused Film passes are lost.';

  @override
  String get deleteAccount_pro =>
      'Pro is billed by Apple: deleting your account doesn\'t cancel it. Cancel it in iPhone Settings › your name › Subscriptions.';

  @override
  String get deleteAccount_confirm => 'Delete forever';

  @override
  String get deleteAccount_deleting => 'Deleting…';

  @override
  String get deleteAccount_failed =>
      'Couldn\'t finish deleting your account. Try again.';

  @override
  String get director_titleFilm => 'Your film needs the Storyni Director';

  @override
  String get director_sentence =>
      'It reads your notes and picks your best photos, so your film tells your story.';

  @override
  String get director_factSent =>
      'Only small copies of a memory’s photos and its notes are sent, and only to make your film.';

  @override
  String get director_factProvider =>
      'Powered by Claude, an AI by Anthropic. Turn it off anytime in Profile.';

  @override
  String get director_sentLink => 'What exactly is sent';

  @override
  String get director_turnOn => 'Turn on';

  @override
  String get director_cancel => 'Cancel';

  @override
  String get director_close => 'Close';

  @override
  String get director_sentLead =>
      'Each time a film is made, from that memory only:';

  @override
  String get director_sentLabel => 'Sent';

  @override
  String get director_sentPhotos => 'Small copies of its photos';

  @override
  String get director_sentNotes => 'Its notes and captions';

  @override
  String get director_sentMemory => 'Its name, vibes, places, dates and times';

  @override
  String get director_sentDayTitles => 'Its day titles';

  @override
  String get director_notSentLabel => 'Not sent';

  @override
  String get director_notSentName => 'Your name and email';

  @override
  String get director_notSentContacts => 'Your contacts';

  @override
  String get director_notSentMemories => 'Your other memories';

  @override
  String get director_gotIt => 'Got it';

  @override
  String get director_sampleNote =>
      'Up before sunrise, and the whole sky was balloons.';

  @override
  String get director_sampleTitle => '“The whole sky was balloons.”';

  @override
  String get director_sampleKicker => 'Day 1 · sample';

  @override
  String get director_a11yStage =>
      'Example: loose photos and a handwritten note come together into a film page, with the note as its title over the best photo.';

  @override
  String get director_titleProfile => 'Turn on the Storyni Director';

  @override
  String get director_kicker => 'How your films get made';

  @override
  String get director_headline => 'Meet the\nStoryni Director';

  @override
  String get director_factTraining => 'Never used to train AI.';

  @override
  String get director_notNow => 'Not now';

  @override
  String get director_profileSection => 'Films';

  @override
  String get director_profileTitle => 'Storyni Director';

  @override
  String get director_profileLine =>
      'Your AI film director: makes your films from your notes and best photos. Powered by Claude by Anthropic.';

  @override
  String get director_offTitle => 'Turn off the\nStoryni Director?';

  @override
  String get director_offMessage =>
      'New films need the Storyni Director. Films you already have keep playing.';

  @override
  String get director_offKeep => 'Keep it on';

  @override
  String get director_offTurnOff => 'Turn off';

  @override
  String get analytics_headline => 'Help improve\nStoryni';

  @override
  String get analytics_sentence =>
      'Share anonymous usage and crash reports, so we can see what works and fix what breaks.';

  @override
  String get analytics_factSent =>
      'Sent: which features you use, any crashes, your app version, language and iPhone model.';

  @override
  String get analytics_factNever =>
      'Never sent: your photos, notes, captions, places, name or email.';

  @override
  String get analytics_factWhere =>
      'Kept by PostHog in the EU, under a random ID. Change it anytime in Profile.';

  @override
  String get analytics_allow => 'Allow';

  @override
  String get analytics_notNow => 'Not now';

  @override
  String get analytics_settingsTitle => 'Share usage and crash reports';

  @override
  String get analytics_settingsLine => 'Anonymous. Helps improve Storyni.';
}
