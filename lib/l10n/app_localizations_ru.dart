// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get common_cancel => 'Отмена';

  @override
  String get common_done => 'Готово';

  @override
  String get common_retry => 'Повторить';

  @override
  String get common_upgrade => 'Улучшить';

  @override
  String get nav_home => 'Главная';

  @override
  String get nav_expenses => 'Расходы';

  @override
  String get datePicker_defaultLabel => 'Выберите дату';

  @override
  String placeholder_onItsWay(String title) {
    return '$title — скоро будет.';
  }

  @override
  String get error_network => 'Проверьте подключение к интернету.';

  @override
  String get error_permission => 'У вас нет доступа.';

  @override
  String get error_notFound => 'Запрошенные данные не найдены.';

  @override
  String get error_unknown => 'Произошла неизвестная ошибка. Попробуйте позже.';

  @override
  String get error_questPlanningClosed =>
      'Это событие добавлено после его окончания, поэтому планировать нечего.';

  @override
  String get error_authLink =>
      'Ссылка устарела или уже использована. Если вы уже подтвердили почту, просто войдите.';

  @override
  String get error_passwordResetLink =>
      'Ссылка для сброса устарела или уже использована. Отправьте себе новую.';

  @override
  String get error_rateLimitedEmail =>
      'Мы отправили слишком много писем. Попробуйте чуть позже.';

  @override
  String get error_rateLimited =>
      'Слишком много попыток. Подождите немного и попробуйте снова.';

  @override
  String error_rateLimitedSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Слишком много попыток. Подождите $count секунды и попробуйте снова.',
      many:
          'Слишком много попыток. Подождите $count секунд и попробуйте снова.',
      few:
          'Слишком много попыток. Подождите $count секунды и попробуйте снова.',
      one:
          'Слишком много попыток. Подождите $count секунду и попробуйте снова.',
    );
    return '$_temp0';
  }

  @override
  String get common_back => 'Назад';

  @override
  String common_dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String common_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String get auth_logIn => 'Войти';

  @override
  String get auth_createAccount => 'Регистрация';

  @override
  String get auth_createMyAccount => 'Создать аккаунт';

  @override
  String get auth_titleLead => 'Начните свою';

  @override
  String get auth_titleEmphasis => 'коллекцию.';

  @override
  String get auth_nameLabel => 'Имя';

  @override
  String get auth_nameHint => 'Анна Смирнова';

  @override
  String get auth_emailLabel => 'Email';

  @override
  String get auth_emailHint => 'anna@example.com';

  @override
  String get auth_passwordLabel => 'Пароль';

  @override
  String get auth_confirmPasswordLabel => 'Повторите пароль';

  @override
  String get auth_nameRequired => 'Введите имя.';

  @override
  String get auth_emailRequired => 'Введите email.';

  @override
  String get auth_emailInvalid => 'Введите корректный email.';

  @override
  String get auth_passwordRequiredSignup => 'Придумайте пароль.';

  @override
  String get auth_passwordRequiredLogin => 'Введите пароль.';

  @override
  String get auth_passwordTooShort => 'Не менее 6 символов.';

  @override
  String get auth_passwordsMismatch => 'Пароли не совпадают.';

  @override
  String get auth_showPassword => 'Показать';

  @override
  String get auth_hidePassword => 'Скрыть';

  @override
  String get auth_strengthWeak => 'Слабый';

  @override
  String get auth_strengthGood => 'Хороший';

  @override
  String get auth_strengthStrong => 'Надёжный';

  @override
  String get auth_or => 'или';

  @override
  String get auth_signInWithApple => 'Вход с Apple';

  @override
  String get auth_continueWithGoogle => 'Продолжить с Google';

  @override
  String get auth_checkInbox => 'Проверьте почту';

  @override
  String auth_confirmationSent(String email) {
    return 'Мы отправили ссылку для подтверждения на $email. Откройте её на этом телефоне и вы сразу войдёте, или подтвердите на другом устройстве и войдите здесь.';
  }

  @override
  String get auth_backToLogin => 'Вернуться ко входу';

  @override
  String auth_resendIn(int seconds) {
    return 'Отправить снова через $seconds с';
  }

  @override
  String get auth_resendEmail => 'Отправить письмо снова';

  @override
  String get auth_sentAgain => 'Отправлено ✓';

  @override
  String get auth_useDifferentEmail => 'Указать другой email';

  @override
  String get auth_forgotPassword => 'Забыли пароль?';

  @override
  String get auth_forgotTitleLead => 'Сбросить';

  @override
  String get auth_forgotTitleEmphasis => 'пароль.';

  @override
  String get auth_forgotIntro =>
      'Введите email, с которым вы регистрировались, — мы пришлём ссылку, чтобы задать новый пароль.';

  @override
  String get auth_sendResetLink => 'Отправить ссылку';

  @override
  String get auth_checkEmail => 'Проверьте почту';

  @override
  String auth_resetLinkSent(String email) {
    return 'Если для $email есть аккаунт Storyni, мы отправили туда ссылку для нового пароля. Откройте её на этом телефоне.';
  }

  @override
  String get auth_sendNewLink => 'Отправить новую ссылку';

  @override
  String get auth_newPasswordTitleLead => 'Придумайте новый';

  @override
  String get auth_newPasswordTitleEmphasis => 'пароль.';

  @override
  String get auth_newPasswordIntro => 'Теперь вы будете входить с ним.';

  @override
  String get auth_newPasswordLabel => 'Новый пароль';

  @override
  String get auth_saveNewPassword => 'Сохранить пароль';

  @override
  String get auth_passwordUpdated => 'Пароль обновлён.';

  @override
  String get guest_eyebrow => 'Хранитель ваших воспоминаний';

  @override
  String get guest_headlineLead => 'Каждое воспоминание ';

  @override
  String get guest_headlineEmphasis => 'бережно сохранено.';

  @override
  String get guest_body =>
      'От больших праздников до спонтанных маленьких приключений, некоторые моменты слишком хороши, чтобы их забыть. Планируйте их, проживайте, а мы превратим лучшее в истории, к которым захочется возвращаться снова и снова.';

  @override
  String get guest_occasionWeddings => 'Свадьбы';

  @override
  String get guest_occasionTrips => 'Поездки';

  @override
  String get guest_occasionBirthdays => 'Дни рождения';

  @override
  String get guest_occasionMilestones => 'Важные события';

  @override
  String get guest_cta => 'Начните сохранять свои моменты';

  @override
  String get guest_howTitle => 'Планируйте. Вспоминайте. Сохраняйте навсегда.';

  @override
  String get guest_stepBeforeEyebrow => 'До';

  @override
  String get guest_stepBeforeTitle => 'Планируйте веселье. Детали на нас.';

  @override
  String get guest_stepBeforeBody =>
      'Большие выходные? Маленькое приключение? Или просто вторник, который хочется запомнить? Составляйте планы и ведите дневник — всё в одном уютном месте.';

  @override
  String get guest_stepDuringEyebrow => 'Во время';

  @override
  String get guest_stepDuringTitle => 'Проживайте. Записывайте.';

  @override
  String get guest_stepDuringBody =>
      'Снимайте фото, оставляйте короткие заметки и принимайте неожиданные вызовы по пути. Лучшие воспоминания не всегда те, что вы планировали.';

  @override
  String get guest_stepAfterEyebrow => 'После';

  @override
  String get guest_stepAfterTitle => 'Хорошие моменты стоит пересмотреть.';

  @override
  String get guest_stepAfterBody =>
      'Когда приключение закончится, ваши моменты соберутся в личный фильм. Переживите волшебство снова и сохраните воспоминания.';

  @override
  String get guest_sampleMemoriesEyebrow =>
      'Несколько сохранённых воспоминаний';

  @override
  String get guest_sampleTokyo => 'Семейная поездка в Токио';

  @override
  String get guest_sampleSolo => 'Путешествие в одиночку';

  @override
  String get guest_sampleAnniversary => 'Наша годовщина';

  @override
  String get guest_sampleGraduation => 'Выпускной';

  @override
  String get guest_sampleFood => 'Выходные гурмана';

  @override
  String get guest_sampleBucketList => 'Мечта, ставшая явью';

  @override
  String get common_today => 'Сегодня';

  @override
  String common_dayOf(int day, int total) {
    return 'День $day из $total';
  }

  @override
  String common_starCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count звезды',
      many: '$count звёзд',
      few: '$count звезды',
      one: '$count звезда',
    );
    return '$_temp0';
  }

  @override
  String get home_greetingNoName => 'Привет!';

  @override
  String home_greeting(String name) {
    return 'Привет, $name';
  }

  @override
  String get home_happeningNow => 'Сейчас';

  @override
  String get home_comingUp => 'Скоро';

  @override
  String get home_keptForever => 'Сохранено навсегда';

  @override
  String get home_readyToKeep => 'Можно сохранить';

  @override
  String get home_emptyTitle => 'Пока нет событий';

  @override
  String get home_emptyBody =>
      'Создайте событие, и оно превратится в дневник, который останется с вами навсегда.';

  @override
  String get home_emptyCta => 'Создать первое событие';

  @override
  String get home_keptForeverEmpty =>
      'Пока ничего нет. Завершённые события появятся здесь.';

  @override
  String home_statMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'события',
      many: 'событий',
      few: 'события',
      one: 'событие',
    );
    return '$_temp0';
  }

  @override
  String home_statPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'места',
      many: 'мест',
      few: 'места',
      one: 'место',
    );
    return '$_temp0';
  }

  @override
  String home_statDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'дня',
      many: 'дней',
      few: 'дня',
      one: 'день',
    );
    return '$_temp0';
  }

  @override
  String get home_countdownToday => 'сегодня';

  @override
  String home_countdownInDays(int days) {
    return 'через $days дн.';
  }

  @override
  String get home_datesTbd => 'Даты не выбраны';

  @override
  String home_questsPlanned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дела в плане',
      many: '$count дел в плане',
      few: '$count дела в плане',
      one: '$count дело в плане',
    );
    return '$_temp0';
  }

  @override
  String get home_nothingPlanned => 'Пока ничего не запланировано';

  @override
  String get home_planArrow => 'План →';

  @override
  String get home_actionPlan => 'План';

  @override
  String get home_actionExpenses => 'Расходы';

  @override
  String get home_actionJournal => 'Дневник';

  @override
  String get home_coverOpenPlan => 'Открыть план';

  @override
  String get home_coverOpenJournal => 'Открыть дневник';

  @override
  String get home_checklist => 'Чек-лист';

  @override
  String home_packedProgress(int packed, int total) {
    return 'Собрано $packed из $total →';
  }

  @override
  String get vibe_romantic => 'Романтика';

  @override
  String get vibe_adventure => 'Приключения';

  @override
  String get vibe_cultural => 'Культура';

  @override
  String get vibe_chill => 'Отдых';

  @override
  String get vibe_foodie => 'Гастрономия';

  @override
  String get vibe_roadTrip => 'Автопутешествие';

  @override
  String get vibe_hikingCamping => 'Походы и кемпинг';

  @override
  String get vibe_wellness => 'Велнес';

  @override
  String get vibe_wildlife => 'Дикая природа';

  @override
  String get vibe_nightlife => 'Ночная жизнь';

  @override
  String get vibe_photography => 'Фотография';

  @override
  String get trip_newMemory => 'Новое событие';

  @override
  String get trip_createTitleLead => 'Что за';

  @override
  String get trip_createTitleEmphasis => 'событие?';

  @override
  String get trip_nameLabel => 'Название';

  @override
  String get trip_nameHint => 'например, Лето в Токио';

  @override
  String get trip_nameRequired => 'Дайте событию название.';

  @override
  String get trip_whereLabel => 'Где';

  @override
  String get trip_whereHint => 'Где?';

  @override
  String get trip_startsLabel => 'Начало';

  @override
  String get trip_endsLabel => 'Конец';

  @override
  String get trip_endBeforeStart =>
      'Дата окончания не может быть раньше даты начала.';

  @override
  String get trip_datesRequired => 'Укажите даты начала и окончания.';

  @override
  String get trip_datesHint =>
      'Ещё не уверены? Выберите примерные даты их можно изменить позже.';

  @override
  String get trip_vibeLabel => 'Настроение';

  @override
  String trip_vibesLimit(int count) {
    return 'Выберите до $count';
  }

  @override
  String trip_vibesChosen(int count) {
    return 'выбрано: $count';
  }

  @override
  String get trip_createCta => 'Создать событие';

  @override
  String trip_rewardNudge(String stars) {
    return 'Пишите заметки, чтобы заработать $stars и открыть значок «Рассказчик».';
  }

  @override
  String get trip_coverChoose => 'Выберите обложку';

  @override
  String get trip_coverUploadTitle => 'Загрузить фото обложки';

  @override
  String get trip_takePhoto => 'Сделать фото';

  @override
  String get trip_chooseFromGallery => 'Выбрать из галереи';

  @override
  String get trip_deleteTitle => 'Удалить событие';

  @override
  String get trip_deleteConfirm => 'Да! Удалить навсегда';

  @override
  String trip_noteDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня заметок',
      many: '$count дней заметок',
      few: '$count дня заметок',
      one: '$count день заметок',
    );
    return '$_temp0';
  }

  @override
  String trip_deleteConsequence(String photos, String notes) {
    return 'Будут удалены $photos и $notes. Заработанные звёзды исчезнут. Отменить это нельзя.';
  }

  @override
  String get common_edit => 'Изменить';

  @override
  String get common_delete => 'Удалить';

  @override
  String get common_save => 'Сохранить';

  @override
  String get toast_questDone => '+1 ✦ · дело сделано';

  @override
  String get toast_packed => '✦ Собрано отлично';

  @override
  String get plan_eyebrow => 'План';

  @override
  String plan_daysTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'всего $count дня',
      many: 'всего $count дней',
      few: 'всего $count дня',
      one: 'всего $count день',
    );
    return '$_temp0';
  }

  @override
  String get plan_noDates => 'Добавьте даты, чтобы начать планировать дни.';

  @override
  String plan_dayN(int day) {
    return 'День $day';
  }

  @override
  String plan_doneCount(int done, int total) {
    return 'готово $done из $total';
  }

  @override
  String get plan_addQuest => '+ Добавить дело';

  @override
  String plan_addQuestToDay(int day) {
    return '+ Добавить дело на день $day';
  }

  @override
  String get plan_addTitle => 'Новое дело';

  @override
  String get plan_editTitle => 'Изменить дело';

  @override
  String get plan_nameLabel => 'Название';

  @override
  String get plan_nameHint => 'например, Собрать машину';

  @override
  String get plan_nameRequired => 'Дайте делу название.';

  @override
  String get plan_timeLabel => 'Время (необязательно)';

  @override
  String get plan_noTime => 'Время не задано';

  @override
  String get plan_detailLabel => 'Подробности (необязательно)';

  @override
  String get plan_detailHint => 'например, Холодильник, пледы, ботинки';

  @override
  String get manage_title => 'Изменить событие';

  @override
  String get manage_nameLabel => 'Название';

  @override
  String get manage_rename => 'Переименовать';

  @override
  String get manage_saveDates => 'Сохранить даты';

  @override
  String get manage_deleteAndSave => 'Удалить и сохранить';

  @override
  String manage_datesConsequence(String range, String items) {
    return 'Вне дат $range: $items. Они будут удалены. Это нельзя отменить.';
  }

  @override
  String manage_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String manage_questCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дела',
      many: '$count дел',
      few: '$count дела',
      one: '$count дело',
    );
    return '$_temp0';
  }

  @override
  String manage_bonusTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count бонусного задания',
      many: '$count бонусных заданий',
      few: '$count бонусных задания',
      one: '$count бонусное задание',
    );
    return '$_temp0';
  }

  @override
  String get manage_cover => 'Обложка';

  @override
  String get manage_saveVibes => 'Сохранить настроение';

  @override
  String manage_filmStyleChange(String from, String to) {
    return 'Стиль фильма: $from → $to';
  }

  @override
  String get manage_keptLocked =>
      'Стиль фильма — часть сохранённого фильма, поэтому настроение и даты не меняются.';

  @override
  String manage_datesBlocked(String items, String days) {
    return '$items окажутся вне этих дат ($days). Выберите даты, которые их включают.';
  }

  @override
  String manage_and(String first, String second) {
    return '$first и $second';
  }

  @override
  String get checklist_title => 'Соберитесь в дорогу';

  @override
  String get checklist_emptyCategory => 'В этой категории пока ничего нет.';

  @override
  String get checklist_addHint => 'Добавьте что-то своё…';

  @override
  String get checklist_essential => 'Важное';

  @override
  String checklist_packedOf(int checked, int total) {
    return 'Собрано $checked из $total';
  }

  @override
  String get checklist_catTravelEssentials => 'Самое нужное';

  @override
  String get checklist_catClothingShoes => 'Одежда и обувь';

  @override
  String get checklist_catGadgetsTech => 'Гаджеты и техника';

  @override
  String get checklist_catToiletriesHealth => 'Гигиена и здоровье';

  @override
  String get checklist_catNiceToHaves => 'Приятные мелочи';

  @override
  String get journal_eyebrow => 'Дневник';

  @override
  String get journal_editMemory => 'Изменить событие';

  @override
  String journal_dayTitle(int day, String name) {
    return 'День $day — $name';
  }

  @override
  String journal_noteStamp(int day, String date) {
    return 'День $day · $date';
  }

  @override
  String get journal_noDates => 'Добавьте даты, чтобы начать дневник.';

  @override
  String get journal_dayNotYet => 'Этот день ещё не наступил';

  @override
  String get journal_toDo => 'Дела';

  @override
  String get journal_todayToDo => 'Дела на сегодня';

  @override
  String get journal_viewWrapUp => 'Смотреть итоги';

  @override
  String journal_wrapUpExplainer(String ask) {
    return 'Фильму пока не хватает материала. $ask';
  }

  @override
  String journal_wrapUpAskPhotosAndNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавьте ещё $count фото и одну заметку, чтобы открыть фильм.',
    );
    return '$_temp0';
  }

  @override
  String journal_wrapUpAskPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавьте ещё $count фото, чтобы открыть фильм.',
    );
    return '$_temp0';
  }

  @override
  String get journal_wrapUpAskNote =>
      'Напишите одну заметку, чтобы открыть фильм.';

  @override
  String journal_wrapUpAskPhotosHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Добавьте ещё $count фото для фильма ($hidden с отметкой «Не показывать»).',
    );
    return '$_temp0';
  }

  @override
  String journal_wrapUpAskPhotosAndNoteHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Добавьте ещё $count фото и одну заметку для фильма ($hidden с отметкой «Не показывать»).',
    );
    return '$_temp0';
  }

  @override
  String journal_filmStyle(String style) {
    return 'Стиль фильма: $style';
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
    return '$count фото в этом событии';
  }

  @override
  String get journal_wrapUpReqNote => 'Хотя бы одна заметка';

  @override
  String journal_wordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count слова',
      many: '$count слов',
      few: '$count слова',
      one: '$count слово',
    );
    return '$_temp0';
  }

  @override
  String get toast_noteSaved => '+1 ✦ · заметка сохранена';

  @override
  String get note_discardTitle => 'Отменить изменения?';

  @override
  String get note_deleteTitle => 'Удалить эту заметку?';

  @override
  String get note_deleteBody =>
      'Заметка за этот день будет удалена. Её звезда ✦1 останется. Это нельзя отменить.';

  @override
  String get note_keepNote => 'Оставить';

  @override
  String get note_keepWriting => 'Продолжить';

  @override
  String get note_discard => 'Удалить';

  @override
  String get note_bodyHint =>
      'Продолжайте: печатайте или нажмите на микрофон и просто говорите.';

  @override
  String get note_micOff =>
      'Микрофон выключен. Включите его в Настройках или просто печатайте.';

  @override
  String get note_voiceUnavailable =>
      'Голосовой ввод сейчас недоступен но можно печатать.';

  @override
  String get note_typeSemantics => 'Печатать';

  @override
  String get note_dictateSemantics => 'Диктовать';

  @override
  String get note_stopDictationSemantics => 'Остановить диктовку';

  @override
  String get dictation_tapToTalk => 'Нажмите, чтобы говорить';

  @override
  String get dictation_tapToStop => 'Нажмите, чтобы остановить';

  @override
  String get photo_addTitle => 'Добавить фото';

  @override
  String get photo_detailsTitle => 'Новое фото';

  @override
  String get photo_captionLabel => 'Подпись (необязательно)';

  @override
  String get photo_captionHint => 'например, Закат в гавани';

  @override
  String get photo_placeLabel => 'Место (необязательно)';

  @override
  String get photo_placeHint => 'например, Старый город';

  @override
  String get toast_photoLogged => '+2 ✦ · фото добавлено';

  @override
  String toast_photosLogged(int points, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото добавлено',
    );
    return '+$points ✦ · $_temp0';
  }

  @override
  String get photo_uploadingTitle => 'Загружаем фото';

  @override
  String photo_uploadingProgress(int current, int total) {
    return 'Загрузка $current из $total…';
  }

  @override
  String get photo_uploadComplete => 'Загрузка завершена';

  @override
  String photo_uploadSummary(int success, int failed) {
    return 'Загружено: $success, с ошибкой: $failed.';
  }

  @override
  String photo_retryFailed(int count) {
    return 'Повторить неудачные ($count)';
  }

  @override
  String get photo_locationTitle => 'Отметить место съёмки?';

  @override
  String photo_locationBody(String appName) {
    return '$appName может сохранять место съёмки, чтобы оно появилось в дневнике и итогах. Фото можно добавлять и без этого.';
  }

  @override
  String get photo_notNow => 'Не сейчас';

  @override
  String get photo_allow => 'Разрешить';

  @override
  String get photo_deleteSemantics => 'Удалить фото';

  @override
  String get expense_eyebrow => 'Расходы';

  @override
  String get expense_compareLink => 'Сравнить';

  @override
  String get expense_searchHint => 'Поиск событий';

  @override
  String get expense_sortLatest => 'Сначала новые';

  @override
  String get expense_sortBiggest => 'Самые затратные';

  @override
  String get expense_memoriesHeader => 'События';

  @override
  String expense_visibleOf(int visible, int total) {
    return '$visible из $total';
  }

  @override
  String get expense_noSearchMatch => 'Ничего не найдено.';

  @override
  String get expense_loadThreeMore => 'Показать ещё 3';

  @override
  String expense_loadMoreRemaining(int count) {
    return 'Показать ещё ($count)';
  }

  @override
  String get expense_addExpense => 'Добавить расход';

  @override
  String get expense_addShort => 'Расход';

  @override
  String get expense_emptyTitle => 'Пока нет расходов';

  @override
  String get expense_emptyBody =>
      'Сначала создайте событие, а потом отмечайте, сколько тратите.';

  @override
  String get expense_byCategory => 'По категориям';

  @override
  String get expense_allExpenses => 'Все расходы';

  @override
  String expense_itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
    );
    return '$_temp0';
  }

  @override
  String expense_durationShort(int days) {
    return '$days дн.';
  }

  @override
  String get expense_totalSpent => 'Всего потрачено';

  @override
  String get expense_perDayAvg => 'В среднем в день';

  @override
  String get expense_biggestCategory => 'Главная статья';

  @override
  String get expense_pickMemoryTitle => 'Выберите событие выше';

  @override
  String get expense_pickMemoryBody =>
      'Вы увидите итог, на что ушли деньги, и каждый расход так, как вы его записали.';

  @override
  String get expense_memoryLabel => 'Событие';

  @override
  String get expense_memoryRequired =>
      'Выберите, к какому событию это относится.';

  @override
  String get expense_descriptionLabel => 'Описание';

  @override
  String get expense_descriptionHint => 'Ужин на закате';

  @override
  String get expense_descriptionRequired => 'На что потратили?';

  @override
  String get expense_amountLabel => 'Сумма';

  @override
  String get expense_amountInvalid => 'Введите сумму больше 0.';

  @override
  String get expense_categoryHeader => 'Категория';

  @override
  String get expense_spentOn => 'Дата';

  @override
  String expense_todayDate(String date) {
    return 'Сегодня · $date';
  }

  @override
  String get expense_saveExpense => 'Сохранить расход';

  @override
  String get expense_catFood => 'Еда';

  @override
  String get expense_catDrinks => 'Напитки';

  @override
  String get expense_catTransport => 'Транспорт';

  @override
  String get expense_catAccommodation => 'Жильё';

  @override
  String get expense_catActivities => 'Развлечения';

  @override
  String get expense_catShopping => 'Покупки';

  @override
  String get expense_catOther => 'Другое';

  @override
  String get expense_editExpense => 'Изменить расход';

  @override
  String get expense_amountError => 'Введите сумму больше € 0';

  @override
  String get expense_descriptionPlaceholder => 'Что это было? (необязательно)';

  @override
  String get expense_descriptionSemantic => 'Описание, необязательно';

  @override
  String get expense_dayGroup => 'День';

  @override
  String get expense_keypadGroup => 'Клавиатура суммы';

  @override
  String get expense_keyDecimal => 'Десятичная точка';

  @override
  String get expense_keyDelete => 'Удалить цифру. Удерживайте, чтобы очистить';

  @override
  String get expense_clearAmount => 'Очистить сумму';

  @override
  String expense_memoryChipLabel(String name) {
    return 'Воспоминание: $name. Сменить воспоминание';
  }

  @override
  String get expense_switcherTitle => 'В какое воспоминание добавить?';

  @override
  String get expense_nowBadge => 'Сейчас';

  @override
  String get expense_saveAndAddAnother => 'Сохранить и добавить ещё';

  @override
  String get expense_saveChanges => 'Сохранить изменения';

  @override
  String get expense_deleteExpenseSemantic => 'Удалить расход';

  @override
  String expense_deleteConfirm(String name, String amount) {
    return 'Удалить $name · $amount?';
  }

  @override
  String get expense_keep => 'Оставить';

  @override
  String get expense_discardTitle => 'Отменить этот расход?';

  @override
  String get expense_discardKeep => 'Продолжить';

  @override
  String get expense_discardConfirm => 'Отменить';

  @override
  String expense_addedToast(String memory, String total) {
    return '✓ Добавлено: $memory · всего $total';
  }

  @override
  String get expense_changesSavedToast => '✓ Изменения сохранены';

  @override
  String expense_deletedToast(String name) {
    return 'Удалено: $name';
  }

  @override
  String get expense_undo => 'Вернуть';

  @override
  String get expense_noAmount => 'Сумма не указана';

  @override
  String expense_savedAnnounce(String amount, String memory) {
    return 'Сохранено. $amount добавлено: $memory';
  }

  @override
  String expense_rowSemantic(String name, String amount) {
    return 'Изменить $name, $amount';
  }

  @override
  String get compare_eyebrow => 'Сравнение';

  @override
  String get compare_titleLead => 'Какое событие обошлось';

  @override
  String get compare_titleEmphasis => 'дороже на самом деле?';

  @override
  String get compare_hintPickTwo =>
      'Выберите два события, чтобы сравнить расходы.';

  @override
  String get compare_hintPickSecond => 'Теперь выберите второе.';

  @override
  String compare_hintReady(String a, String b) {
    return '«$a» и «$b» — нажмите на любое, чтобы заменить.';
  }

  @override
  String get compare_needTwo =>
      'Создайте хотя бы два события, чтобы сравнить расходы.';

  @override
  String get compare_doneComparing => 'Закончить сравнение';

  @override
  String get compare_pickTwo => 'Выберите два';

  @override
  String get compare_tableHeader => 'Сравнение расходов';

  @override
  String get compare_total => 'Итого';

  @override
  String get compare_perDay => 'В день';

  @override
  String compare_verdictSame(String a, String b) {
    return 'События «$a» и «$b» обошлись примерно одинаково.';
  }

  @override
  String compare_verdictSameButPerDay(
    String a,
    String b,
    String higher,
    String perDay,
    String cheaper,
  ) {
    return 'События «$a» и «$b» обошлись примерно одинаково, но в «$higher» в день уходило на $perDay больше. «$cheaper» — дешевле в пересчёте на день.';
  }

  @override
  String compare_verdictMore(String bigger, String total, String smaller) {
    return 'Событие «$bigger» обошлось на $total дороже, чем «$smaller».';
  }

  @override
  String compare_verdictMoreAndPerDay(
    String bigger,
    String total,
    String perDay,
    String cheaper,
  ) {
    return 'Событие «$bigger» обошлось на $total дороже, и в день тоже уходило на $perDay больше. «$cheaper» — дешевле в пересчёте на день.';
  }

  @override
  String compare_verdictMoreButPerDay(
    String bigger,
    String total,
    String higher,
    String perDay,
    String cheaper,
  ) {
    return 'Событие «$bigger» обошлось на $total дороже, но в «$higher» в день уходило на $perDay больше. «$cheaper» — дешевле в пересчёте на день.';
  }

  @override
  String get bonus_eyebrow => 'Бонусные задания';

  @override
  String get bonus_nextMemory => 'Следующее событие';

  @override
  String get bonus_upcomingLead => 'Новые задания —';

  @override
  String bonus_upcomingEmphasis(String weekday, String date) {
    String _temp0 = intl.Intl.selectLogic(
      weekday,
      {
        'mon': 'в понедельник',
        'tue': 'во вторник',
        'wed': 'в среду',
        'thu': 'в четверг',
        'fri': 'в пятницу',
        'sat': 'в субботу',
        'other': 'в воскресенье',
      },
    );
    return '$_temp0, $date';
  }

  @override
  String bonus_upcomingBody(int days, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Через $days дня, когда начнётся $title.',
      many: 'Через $days дней, когда начнётся $title.',
      few: 'Через $days дня, когда начнётся $title.',
      one: 'Через $days день, когда начнётся $title.',
    );
    return '$_temp0 До тех пор ничего делать не нужно.';
  }

  @override
  String bonus_upcomingBodyTomorrow(String title) {
    return 'Завтра, когда начнётся $title. До тех пор ничего делать не нужно.';
  }

  @override
  String get bonus_trayPreview => 'Как выглядят задания';

  @override
  String get bonus_trayCaption =>
      'Два маленьких вызова в день. Одно, оба или ни одного — это не домашка.';

  @override
  String get bonus_nothingEyebrow => 'Ничего не запланировано';

  @override
  String get bonus_nothingLead => 'Бонусные задания начнутся';

  @override
  String get bonus_nothingEmphasisNext => 'с вашим следующим событием';

  @override
  String get bonus_nothingEmphasisFirst => 'с вашим первым событием';

  @override
  String get bonus_nothingBody =>
      'Добавьте хотя бы черновик. Задания появятся в первый день.';

  @override
  String get bonus_brandNewBody =>
      'Свадьба, поездка на выходные, ужин в день рождения. Всё, что хочется сохранить.';

  @override
  String get bonus_createMemory => 'Создать событие';

  @override
  String get stars_yourStars => 'Ваши звёзды';

  @override
  String stars_acrossMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'в $count событиях',
      many: 'в $count событиях',
      few: 'в $count событиях',
      one: 'в $count событии',
    );
    return '$_temp0';
  }

  @override
  String get stars_photos => 'Фото';

  @override
  String get stars_notes => 'Заметки';

  @override
  String get stars_quests => 'Квесты';

  @override
  String get stars_bonusTasks => 'Бонусные задания';

  @override
  String stars_bonusCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шт.',
    );
    return '$_temp0';
  }

  @override
  String get stars_byMemory => 'По событиям';

  @override
  String get stars_allMemories => 'Все события ›';

  @override
  String get stars_allMemoriesTitle => 'Все события';

  @override
  String get stars_earlierMemories => 'Прошлые события';

  @override
  String get stars_statusKept => 'Сохранено';

  @override
  String get stars_statusNow => 'Сейчас';

  @override
  String get stars_statusUpcoming => 'Скоро';

  @override
  String get stars_howCollect => 'Как копятся звёзды';

  @override
  String get stars_guideIntro =>
      'Каждая звезда появится здесь — по тому, откуда она.';

  @override
  String get stars_guidePhoto => 'Фото';

  @override
  String get stars_guideNote => 'Заметка';

  @override
  String get stars_guideQuest => 'Выполненный квест';

  @override
  String get stars_guideBonus => 'Бонусное задание';

  @override
  String get stars_footer =>
      'Звёзды считают то, что вы сохранили. Их не тратят — это просто след ваших воспоминаний.';

  @override
  String toast_dareDone(int points) {
    return '+$points ✦ · задание выполнено';
  }

  @override
  String get bonus_streakSaverHeader => 'Не спешите · подождёт';

  @override
  String get bonus_completed => 'Выполнено';

  @override
  String bonus_completedDay(int day) {
    return 'Выполнено · день $day';
  }

  @override
  String get bonus_openCamera => 'Открыть камеру';

  @override
  String get bonus_maybeLater => 'Может, позже';

  @override
  String get bonus_stretchUnlocked => 'Открыто · по желанию';

  @override
  String bonus_bothDone(int stars) {
    return 'Оба выполнены · ✦$stars сегодня';
  }

  @override
  String get bonus_newOnesTomorrow => 'Новые завтра.';

  @override
  String get notif_promptTitle => 'Напоминать, пока идёт воспоминание?';

  @override
  String notif_promptBody(String appName) {
    return '$appName напомнит утром и вечером, пока идет воспоминание, чтобы ни один день не остался пустым, но никогда после 21:00. Отключить можно в любой момент в настройках.';
  }

  @override
  String notif_dayMorningTitle(int day, String name) {
    return 'День $day · $name ✦';
  }

  @override
  String get notif_dayMorningBody =>
      'Вас ждут два маленьких задания. Одного фото хватит, чтобы сохранить этот день.';

  @override
  String notif_lastDayMorningTitle(String name) {
    return 'Последний день · $name ✦';
  }

  @override
  String get notif_lastDayMorningBody =>
      'Проведите его на полную, ведь сегодня последние задания.';

  @override
  String get notif_eveningTitle => 'Ещё есть время для задания';

  @override
  String get notif_eveningBody => 'Сегодняшние бонусные задания ждут вас.';

  @override
  String get notif_nothingLoggedTitle => 'За сегодня пока ничего';

  @override
  String notif_nothingLoggedBody(String name) {
    return 'Одно фото или пара строк о «$name» — это десять секунд.';
  }

  @override
  String get notif_lastDayEveningTitle => 'Бонусные задания закончатся сегодня';

  @override
  String notif_lastDayEveningBody(String name) {
    return 'Сохраните последний день «$name», пока он не прошёл.';
  }

  @override
  String notif_afterEndTitle(String name) {
    return 'Воспоминание «$name» завершено';
  }

  @override
  String get notif_afterEndBody =>
      'Добавьте последние заметки и сохраните его навсегда.';

  @override
  String get notif_arrivalTitle => 'Ваше воспоминание начинается сегодня ✦';

  @override
  String get notif_arrivalBody =>
      'Сохраните первый момент и посмотрите, что вас ждёт.';

  @override
  String get notif_channelName => 'Напоминания';

  @override
  String get notif_channelDescription =>
      'Утром и вечером, пока идёт воспоминание.';

  @override
  String get profile_eyebrow => 'Профиль';

  @override
  String get profile_defaultName => 'Ваше имя';

  @override
  String profile_joined(String date) {
    return 'С нами с $date';
  }

  @override
  String get profile_logOut => 'Выйти';

  @override
  String get profile_achievements => 'Достижения';

  @override
  String profile_achievementProgressMemories(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current ИЗ $target СОБЫТИЙ',
      many: '$current ИЗ $target СОБЫТИЙ',
      few: '$current ИЗ $target СОБЫТИЙ',
      one: '$current ИЗ $target СОБЫТИЯ',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressCountries(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current ИЗ $target СТРАН',
      many: '$current ИЗ $target СТРАН',
      few: '$current ИЗ $target СТРАН',
      one: '$current ИЗ $target СТРАНЫ',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressDays(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current ИЗ $target ДНЕЙ',
      many: '$current ИЗ $target ДНЕЙ',
      few: '$current ИЗ $target ДНЕЙ',
      one: '$current ИЗ $target ДНЯ',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressStars(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current ИЗ $target ЗВЁЗД',
      many: '$current ИЗ $target ЗВЁЗД',
      few: '$current ИЗ $target ЗВЁЗД',
      one: '$current ИЗ $target ЗВЕЗДЫ',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementProgressPhotos(int current, int target) {
    String _temp0 = intl.Intl.pluralLogic(
      target,
      locale: localeName,
      other: '$current ИЗ $target ФОТО',
      many: '$current ИЗ $target ФОТО',
      few: '$current ИЗ $target ФОТО',
      one: '$current ИЗ $target ФОТО',
    );
    return '$_temp0';
  }

  @override
  String profile_achievementsEarned(int earned, int total) {
    return 'получено $earned/$total';
  }

  @override
  String get profile_updatePhoto => 'Обновить фото';

  @override
  String get profile_editTitle => 'Редактировать профиль';

  @override
  String get profile_nameLabel => 'Имя';

  @override
  String get profile_bioLabel => 'О себе';

  @override
  String get profile_bioHint => 'Пара слов о ваших путешествиях';

  @override
  String profile_statMemories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'события',
      many: 'событий',
      few: 'события',
      one: 'событие',
    );
    return '$_temp0';
  }

  @override
  String profile_statCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'страны',
      many: 'стран',
      few: 'страны',
      one: 'страна',
    );
    return '$_temp0';
  }

  @override
  String profile_statDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'дня',
      many: 'дней',
      few: 'дня',
      one: 'день',
    );
    return '$_temp0';
  }

  @override
  String profile_statStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'звезды',
      many: 'звёзд',
      few: 'звезды',
      one: 'звезда',
    );
    return '$_temp0';
  }

  @override
  String get wrapUp_openJournal => 'Открыть дневник';

  @override
  String get wrapUp_keepForever => 'Сохранить навсегда';

  @override
  String get wrapUp_draftHint =>
      'Фильм обновляется, когда вы добавляете фото и заметки. Сохраните его, когда он вам понравится.';

  @override
  String get wrapUp_refreshCappedHint =>
      'Новые фото и заметки полностью появятся в фильме завтра.';

  @override
  String get wrapUp_keepConfirmTitle => 'Сохранить фильм навсегда?';

  @override
  String get wrapUp_keepConfirmBody =>
      'После сохранения фильм станет окончательным. Название можно будет исправить, а фото — убрать.';

  @override
  String get wrapUp_keepConfirm => 'Сохранить';

  @override
  String get wrapUp_notYet => 'Не сейчас';

  @override
  String get wrapUp_mute => 'Выключить музыку';

  @override
  String get wrapUp_unmute => 'Включить музыку';

  @override
  String get wrapUp_openMemory => 'Открыть воспоминание';

  @override
  String get wrapUp_backToMemory => 'Назад к воспоминанию';

  @override
  String keptMemory_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String get keptMemory_playFilm => 'Смотреть фильм';

  @override
  String get keptMemory_slideshow => 'Слайд-шоу';

  @override
  String get keptMemory_pause => 'Пауза';

  @override
  String keptMemory_day(int day) {
    return 'День $day';
  }

  @override
  String get keptMemory_plan => 'План';

  @override
  String keptMemory_planDone(int done, int total) {
    return '$done из $total выполнено';
  }

  @override
  String keptMemory_planDay(int day) {
    return 'Д$day';
  }

  @override
  String keptMemory_since(String date) {
    return 'Сохранено навсегда · с $date';
  }

  @override
  String get keptMemory_more => 'Ещё';

  @override
  String keptMemory_viewerPosition(int day, int position, int total) {
    return 'День $day · $position / $total';
  }

  @override
  String keptMemory_bonusTag(String prompt, int stars) {
    return 'Вызов · $prompt · ✦$stars';
  }

  @override
  String wrapUp_photographs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'фотографии',
      many: 'фотографий',
      few: 'фотографии',
      one: 'фотография',
    );
    return '$_temp0';
  }

  @override
  String wrapUp_bonusTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'бонусных задания',
      many: 'бонусных заданий',
      few: 'бонусных задания',
      one: 'бонусное задание',
    );
    return '$_temp0';
  }

  @override
  String wrapUp_stars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'звезды',
      many: 'звёзд',
      few: 'звезды',
      one: 'звезда',
    );
    return '$_temp0';
  }

  @override
  String get wrapUp_footnoteClosing => 'Но запомните вы её совсем не поэтому.';

  @override
  String get filmBuild_headline => 'Собираем ваш фильм';

  @override
  String get filmBuild_linePhotos => 'Отбираем фотографии';

  @override
  String get filmBuild_lineNotes => 'Читаем ваши заметки';

  @override
  String get filmBuild_lineMoments => 'Выбираем лучшие моменты';

  @override
  String get filmBuild_lineScenes => 'Расставляем сцены';

  @override
  String get filmBuild_lineMusic => 'Добавляем музыку';

  @override
  String get filmBuild_lineAlmost => 'Почти готово';

  @override
  String get filmBuild_lineLong => 'Чуть дольше обычного';

  @override
  String get filmBuild_failHeadline => 'Не получилось собрать фильм';

  @override
  String get filmBuild_failLine => 'Проверьте интернет и попробуйте снова.';

  @override
  String get filmBuild_tryAgain => 'Попробовать снова';

  @override
  String get filmBuild_close => 'Закрыть';

  @override
  String get settings_header => 'Настройки';

  @override
  String get settings_language => 'Язык';

  @override
  String get settings_memoryReminders => 'Напоминания';

  @override
  String get settings_memoryRemindersSubtitle =>
      'Утром и вечером, пока идёт воспоминание';

  @override
  String get settings_reduceFlashing => 'Меньше вспышек';

  @override
  String get settings_reduceFlashingSubtitle =>
      'Мягче вспышки в фильмах о вечеринках';

  @override
  String get settings_reduceFlashingByPhone =>
      'Включено: в телефоне уменьшено движение';

  @override
  String get language_systemDefault => 'Как в системе';

  @override
  String get language_sheetSubtitle => 'Изменения применяются сразу.';

  @override
  String get language_footer =>
      'Меняются только надписи в приложении. Ваши заметки, названия и подписи остаются такими, как вы их написали.';

  @override
  String language_toast(String name) {
    return 'Язык: $name';
  }

  @override
  String get language_selfName => 'русский';

  @override
  String language_name(String lang) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'Английский',
        'ru': 'Русский',
        'et': 'Эстонский',
        'other': 'Английский',
      },
    );
    return '$_temp0';
  }

  @override
  String language_systemFollows(String platform, String lang) {
    String _temp0 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'Как на iPhone',
        'android': 'Как на Android',
        'other': 'Как на устройстве',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'английский',
        'ru': 'русский',
        'et': 'эстонский',
        'other': 'английский',
      },
    );
    return '$_temp0 — сейчас $_temp1';
  }

  @override
  String get dictation_title => 'Говорить на…';

  @override
  String dictation_sheetSubtitle(String lang) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'английском',
        'ru': 'русском',
        'et': 'эстонском',
        'other': 'английском',
      },
    );
    return 'Меняется только язык диктовки. Приложение останется на $_temp0.';
  }

  @override
  String dictation_unavailableRow(String lang, String platform) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'Английский',
        'ru': 'Русский',
        'et': 'Эстонский',
        'other': 'Английский',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'iPhone',
        'android': 'телефоне',
        'other': 'устройстве',
      },
    );
    return '$_temp0 — распознавание речи недоступно на этом $_temp1. Печатать можно как обычно.';
  }

  @override
  String get dictation_remember => 'Запомним для следующей заметки.';

  @override
  String get dictation_notAvailable => 'Недоступно';

  @override
  String dictation_unavailableWarning(String lang, String platform) {
    String _temp0 = intl.Intl.selectLogic(
      lang,
      {
        'en': 'английском',
        'ru': 'русском',
        'et': 'эстонском',
        'other': 'английском',
      },
    );
    String _temp1 = intl.Intl.selectLogic(
      platform,
      {
        'ios': 'iPhone',
        'android': 'телефоне',
        'other': 'устройстве',
      },
    );
    return 'Распознавание речи на $_temp0 недоступно на этом $_temp1.';
  }

  @override
  String get dictation_chooseAnother => 'Выбрать другой язык';

  @override
  String dictation_languageSemantics(String name) {
    return 'Язык диктовки: $name';
  }

  @override
  String get note_bodyHintUnavailable =>
      'Продолжайте печатать или выберите другой язык и говорите.';

  @override
  String note_listeningIn(String code, String time) {
    return 'Слушаю · $code · $time';
  }

  @override
  String note_wordCountShort(int count) {
    return '$count сл.';
  }

  @override
  String get content_bonus_worst_photo_of_day_title => 'Худшее фото дня';

  @override
  String get content_bonus_worst_photo_of_day_detail =>
      'Не лучший ракурс. Не лучший момент. В этом и смысл.';

  @override
  String get content_bonus_something_free_title => 'Найдите что-то бесплатное';

  @override
  String get content_bonus_something_free_detail =>
      'Вид, улыбка, уличный артист: снимите то, что сегодня ничего вам не стоило.';

  @override
  String get content_bonus_local_snack_title =>
      'Попробуйте перекус, которого нет дома';

  @override
  String get content_bonus_local_snack_detail =>
      'Бонус, если не можете выговорить название.';

  @override
  String get content_bonus_menu_mystery_title =>
      'Закажите то, что не можете перевести';

  @override
  String get content_bonus_menu_mystery_detail =>
      'Ткните в меню и без отступлений.';

  @override
  String get content_bonus_stranger_kindness_title =>
      'Запечатлейте маленькую доброту незнакомца';

  @override
  String get content_bonus_stranger_kindness_detail =>
      'Взмах рукой, улыбка, подсказка, когда вы заблудились.';

  @override
  String get content_bonus_overheard_title => 'Сфотографируйте то, что слышите';

  @override
  String get content_bonus_overheard_detail =>
      'Уличная музыка, незнакомый язык, звуки нового места.';

  @override
  String get content_bonus_souvenir_hunt_title =>
      'Сфотографируйте самый безвкусный сувенир';

  @override
  String get content_bonus_souvenir_hunt_detail =>
      'Покупать не обязательно. Просто полюбуйтесь.';

  @override
  String get content_bonus_sky_moment_title => 'Поймайте небо в деле';

  @override
  String get content_bonus_sky_moment_detail =>
      'Закат, грозовые тучи, неприлично много звёзд.';

  @override
  String get content_bonus_local_transport_title =>
      'Покажите, как вы сегодня передвигались';

  @override
  String get content_bonus_local_transport_detail =>
      'Автобус, велосипед, лодка, стёртые ноги — всё считается.';

  @override
  String get content_bonus_unexpected_detour_title =>
      'Снимите незапланированный крюк';

  @override
  String get content_bonus_unexpected_detour_detail =>
      'Не тот поворот, который оказался тем самым.';

  @override
  String get content_bonus_color_hunt_title => 'Найдите самое яркое вокруг';

  @override
  String get content_bonus_color_hunt_detail =>
      'Стена, прилавок на рынке, чей-то сомнительный наряд.';

  @override
  String get content_bonus_closeup_texture_title =>
      'Снимите текстуру крупным планом';

  @override
  String get content_bonus_closeup_texture_detail =>
      'Брусчатка, кора дерева, странный узор на покрывале в отеле.';

  @override
  String get content_bonus_reflection_shot_title => 'Поймайте отражение';

  @override
  String get content_bonus_reflection_shot_detail =>
      'Вода, стекло, подозрительно блестящая ложка.';

  @override
  String get content_bonus_halfway_selfie_title => 'Селфи на полпути';

  @override
  String get content_bonus_halfway_selfie_detail =>
      'Уставшие глаза — по желанию. Широкая улыбка — обязательно.';

  @override
  String get content_bonus_local_hangout_title =>
      'Сфотографируйте, где на самом деле проводят время местные';

  @override
  String get content_bonus_local_hangout_detail =>
      'Не открыточное место а настоящее.';

  @override
  String get content_bonus_comfort_food_title =>
      'Снимите еду, которая напомнила о доме';

  @override
  String get content_bonus_comfort_food_detail =>
      'Даже за тысячи километров от него.';

  @override
  String get content_bonus_new_skill_title =>
      'Попробуйте то, чего никогда не делали';

  @override
  String get content_bonus_new_skill_detail =>
      'Танцевальное движение, блюдо, язык, который вы нарочно коверкаете.';

  @override
  String get content_bonus_market_haul_title =>
      'Сфотографируйте поход на рынок или в магазин';

  @override
  String get content_bonus_market_haul_detail =>
      'Что вы чуть не купили, но передумали?';

  @override
  String get content_bonus_quiet_moment_title =>
      'Запечатлейте тихий момент посреди поездки';

  @override
  String get content_bonus_quiet_moment_detail =>
      'Не всё должно быть лучшими кадрами.';

  @override
  String get content_bonus_view_from_bed_title =>
      'Сфотографируйте вид оттуда, где вы живёте';

  @override
  String get content_bonus_view_from_bed_detail =>
      'Балкон, окно или просто очень честный потолок.';

  @override
  String get content_bonus_unplanned_friend_title =>
      'Снимите того, с кем познакомились в пути';

  @override
  String get content_bonus_unplanned_friend_detail =>
      'Новый друг, попутчик, очень своенравный местный кот.';

  @override
  String get content_bonus_touchdown_title => 'Отметьте момент прибытия';

  @override
  String get content_bonus_touchdown_detail =>
      'Табличка в аэропорту, перрон, первый вдох нового воздуха.';

  @override
  String get content_bonus_first_impression_title =>
      'Снимите самое первое впечатление';

  @override
  String get content_bonus_first_impression_detail =>
      'Вид, запах, суматоха — поймайте их, пока они не стали привычными.';

  @override
  String get content_bonus_unpacking_ritual_title =>
      'Сфотографируйте свой ритуал распаковки';

  @override
  String get content_bonus_unpacking_ritual_detail =>
      'Каким бы хаотичным он ни был. Каким бы быстрым.';

  @override
  String get content_bonus_last_look_title =>
      'Взгляните в последний раз перед отъездом';

  @override
  String get content_bonus_last_look_detail =>
      'Вид, комната, место, по которому будете скучать больше всего.';

  @override
  String get content_bonus_farewell_meal_title =>
      'Сфотографируйте последнюю трапезу здесь';

  @override
  String get content_bonus_farewell_meal_detail =>
      'Пусть она запомнится или будет тем, что осталось в холодильнике.';

  @override
  String get content_bonus_souvenir_final_title =>
      'Сфотографируйте то, что увозите домой';

  @override
  String get content_bonus_souvenir_final_detail => 'В прямом смысле или нет.';

  @override
  String get content_bonus_snap_anything_title => 'Снимите что угодно';

  @override
  String get content_bonus_snap_anything_detail =>
      'Серьёзно. Что угодно. Это просто чтобы начать.';

  @override
  String get content_bonus_snap_suitecase_title =>
      'Сфотографируйте, как вы собираетесь';

  @override
  String get content_bonus_snap_suitecase_detail =>
      'Запечатлейте хаос сборов в поездку.';

  @override
  String get content_bonus_stranger_portrait_title =>
      'Спросите незнакомца, можно ли его сфотографировать';

  @override
  String get content_bonus_stranger_portrait_detail =>
      'Бонус за смелость. Скорее всего, вам скажут «да».';

  @override
  String get content_bonus_no_phone_hour_title =>
      'Проведите час без телефона, а потом расскажите, что заметили';

  @override
  String get content_bonus_no_phone_hour_detail =>
      'Запишите, а не просто запомните.';

  @override
  String get content_bonus_try_the_dare_title =>
      'Сделайте то, от чего себя всё время отговариваете';

  @override
  String get content_bonus_try_the_dare_detail => 'Вы знаете, о чём речь.';

  @override
  String get content_bonus_milestone_week_one_title =>
      'Неделя позади! Как эта поездка уже изменила вас?';

  @override
  String get content_bonus_milestone_week_one_detail =>
      'Фото и минута честности.';

  @override
  String get content_bonus_milestone_two_weeks_title =>
      'Две недели в пути! Что вы знаете теперь, чего не знали в начале?';

  @override
  String get content_bonus_milestone_two_weeks_detail =>
      'Поймайте момент, когда всё сложилось.';

  @override
  String get content_bonus_milestone_three_weeks_title =>
      'Три недели в пути! По чему вы будете скучать больше всего, когда всё закончится?';

  @override
  String get content_bonus_milestone_three_weeks_detail =>
      'Скажите это, пока не пришлось.';

  @override
  String get content_bonus_streak_saver_checkin_title => 'Просто отметьтесь';

  @override
  String get content_bonus_streak_saver_checkin_detail =>
      'Без давления и без темы просто одно фото того места, где вы сейчас.';

  @override
  String get content_achievement_first_adventure_title => 'Первое приключение';

  @override
  String get content_achievement_first_adventure_description =>
      'Создайте первое событие.';

  @override
  String get content_achievement_globetrotter_title => 'Путешественник по миру';

  @override
  String get content_achievement_globetrotter_description =>
      'Побывайте в 10 странах.';

  @override
  String get content_achievement_century_title => '100 дней в пути';

  @override
  String get content_achievement_century_description =>
      'Запечатлейте 100 дней путешествий.';

  @override
  String get content_achievement_star_collector_title => 'Собиратель звёзд';

  @override
  String get content_achievement_star_collector_description =>
      'Заработайте 250 звёзд.';

  @override
  String get content_achievement_shutterbug_title => 'Скажите «сыр»';

  @override
  String get content_achievement_shutterbug_description =>
      'Добавьте 50 фото в события.';

  @override
  String get content_achievement_storyteller_title => 'Рассказчик';

  @override
  String get content_achievement_storyteller_description =>
      'Напишите заметки за 20 дней.';

  @override
  String get content_achievement_jetsetter_title => 'Заядлый путешественник';

  @override
  String get content_achievement_jetsetter_description => 'Создайте 5 событий.';

  @override
  String get content_achievement_legend_title => 'Легенда';

  @override
  String get content_achievement_legend_description =>
      'Заработайте 1000 звёзд.';

  @override
  String get content_checklist_passport => 'Паспорт';

  @override
  String get content_checklist_visa_documents => 'Визовые документы';

  @override
  String get content_checklist_travel_insurance => 'Туристическая страховка';

  @override
  String get content_checklist_boarding_passes_tickets =>
      'Посадочные талоны / билеты';

  @override
  String get content_checklist_id_card => 'Удостоверение личности';

  @override
  String get content_checklist_local_currency_cash =>
      'Наличные в местной валюте';

  @override
  String get content_checklist_credit_debit_cards =>
      'Кредитные / дебетовые карты';

  @override
  String get content_checklist_phone_charger => 'Зарядка для телефона';

  @override
  String get content_checklist_underwear => 'Нижнее бельё';

  @override
  String get content_checklist_comfortable_walking_shoes =>
      'Удобная обувь для прогулок';

  @override
  String get content_checklist_t_shirts => 'Футболки';

  @override
  String get content_checklist_jacket => 'Куртка';

  @override
  String get content_checklist_swimsuit => 'Купальник / плавки';

  @override
  String get content_checklist_sleepwear => 'Одежда для сна';

  @override
  String get content_checklist_sunglasses => 'Солнцезащитные очки';

  @override
  String get content_checklist_toothbrush_toothpaste => 'Зубная щётка и паста';

  @override
  String get content_checklist_prescription_medications =>
      'Рецептурные лекарства';

  @override
  String get content_checklist_first_aid_kit => 'Аптечка';

  @override
  String get content_checklist_sunscreen => 'Солнцезащитный крем';

  @override
  String get content_checklist_deodorant => 'Дезодорант';

  @override
  String get content_checklist_hand_sanitizer => 'Антисептик для рук';

  @override
  String get content_checklist_shampoo_conditioner => 'Шампунь и кондиционер';

  @override
  String get content_checklist_contact_lenses_or_glasses =>
      'Контактные линзы или очки';

  @override
  String get content_checklist_phone => 'Телефон';

  @override
  String get content_checklist_charging_cables => 'Зарядные кабели';

  @override
  String get content_checklist_power_adapter => 'Переходник для розетки';

  @override
  String get content_checklist_portable_battery_pack => 'Пауэрбанк';

  @override
  String get content_checklist_headphones => 'Наушники';

  @override
  String get content_checklist_camera => 'Фотоаппарат';

  @override
  String get content_checklist_sim_card_or_esim => 'SIM-карта или eSIM';

  @override
  String get content_checklist_travel_pillow => 'Подушка для путешествий';

  @override
  String get content_checklist_reusable_water_bottle =>
      'Многоразовая бутылка для воды';

  @override
  String get content_checklist_snacks => 'Перекусы';

  @override
  String get content_checklist_packing_cubes => 'Органайзеры для вещей';

  @override
  String get content_checklist_earplugs_eye_mask => 'Беруши и маска для сна';

  @override
  String get content_checklist_travel_journal => 'Дневник путешествий';

  @override
  String get content_checklist_umbrella => 'Зонт';

  @override
  String get film_inTheFilm => 'В фильме';

  @override
  String get film_choiceShow => 'Показать в фильме';

  @override
  String get film_choiceHide => 'Не показывать';

  @override
  String get film_choiceHiddenHint =>
      'Фото остаётся в дневнике, но не попадёт в фильм.';

  @override
  String get photoView_close => 'Закрыть фото';

  @override
  String get photoView_previous => 'Предыдущее фото';

  @override
  String get photoView_next => 'Следующее фото';

  @override
  String photoView_position(int index, int total) {
    return 'Фото $index из $total';
  }

  @override
  String photoView_timeLabel(String time, String period) {
    return 'Время фото, $time, $period. Изменить время';
  }

  @override
  String get photoView_filmGroup => 'Фильм воспоминания';

  @override
  String get photoView_notePlaceholder => 'Добавьте заметку об этом моменте…';

  @override
  String get photoView_noteEdit => 'Править';

  @override
  String get photoView_noteTitle => 'Заметка';

  @override
  String photoView_noteTooLong(int count, int max) {
    return 'Слишком длинно · $count / $max';
  }

  @override
  String get photoView_noteSaveFailed => 'Не удалось сохранить';

  @override
  String photoView_deleteBody(int day) {
    return 'Оно исчезнет из дня $day и из фильма. Это нельзя отменить.';
  }

  @override
  String photoView_deleteBodyWithNote(int day) {
    return 'Оно исчезнет из дня $day и из фильма вместе с заметкой. Это нельзя отменить.';
  }

  @override
  String get photoView_keepIt => 'Оставить';

  @override
  String get film_outOfDate => 'Фото изменились · Пересобрать фильм';

  @override
  String get skyStory_eyebrowStory => 'История одного воспоминания';

  @override
  String skyStory_day(int day) {
    return 'День $day';
  }

  @override
  String get skyStory_partMorning => 'утро';

  @override
  String get skyStory_partAfternoon => 'день';

  @override
  String get skyStory_partEvening => 'вечер';

  @override
  String get goldenVows_packedHeading => 'Перед важным днём';

  @override
  String goldenVows_packedCount(int packed, int total) {
    return 'Что мы взяли · $packed из $total';
  }

  @override
  String get goldenVows_plannedHeading => 'Что мы запланировали';

  @override
  String get goldenVows_heartTitle => 'Каждый миг';

  @override
  String goldenVows_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count момента',
      many: '$count моментов',
      few: '$count момента',
      one: '$count момент',
    );
    return '$_temp0';
  }

  @override
  String goldenVows_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get goldenVows_endLine => 'Навсегда начинается здесь';

  @override
  String skyStory_days(int first, int last) {
    return 'Дни $first–$last';
  }

  @override
  String skyStory_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String skyStory_photosLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'фото',
    );
    return '$_temp0';
  }

  @override
  String skyStory_morning(String weekday) {
    return '$weekday, утро';
  }

  @override
  String skyStory_afternoon(String weekday) {
    return '$weekday, день';
  }

  @override
  String skyStory_evening(String weekday) {
    return '$weekday, вечер';
  }

  @override
  String skyStory_night(String weekday) {
    return '$weekday, ночь';
  }

  @override
  String skyStory_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count момента',
      many: '$count моментов',
      few: '$count момента',
      one: '$count момент',
    );
    return '$_temp0';
  }

  @override
  String get skyStory_tagline => 'Каждое воспоминание бережно сохранено';

  @override
  String get neonNight_planTitle => 'План на ночь';

  @override
  String get neonNight_burst => 'Серия';

  @override
  String neonNight_noteTag(String number) {
    return 'Заметка $number';
  }

  @override
  String get neonNight_headline => 'Вот это ночь';

  @override
  String neonNight_moments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count момента',
      many: '$count моментов',
      few: '$count момента',
      one: '$count момент',
    );
    return '$_temp0';
  }

  @override
  String neonNight_photos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String neonNight_notes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String neonNight_ticks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count отметки',
      many: '$count отметок',
      few: '$count отметки',
      one: '$count отметка',
    );
    return '$_temp0';
  }

  @override
  String neonNight_planMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'и ещё $count',
    );
    return '$_temp0';
  }

  @override
  String timeline_afterMidnight(String date) {
    return 'После полуночи · $date';
  }

  @override
  String get timeline_later => 'Позже';

  @override
  String get timeline_earlierNote => 'Прежняя заметка';

  @override
  String get timeline_justNow => 'Только что';

  @override
  String timeline_writtenOn(String date) {
    return 'Написано $date';
  }

  @override
  String timeline_lastEdited(String time, String words) {
    return 'Изменено $time · $words';
  }

  @override
  String get timeline_more => 'ещё';

  @override
  String get timeline_less => 'свернуть';

  @override
  String timeline_onPhoto(String time) {
    return 'К фото · $time';
  }

  @override
  String timeline_photoNotInFilm(String label) {
    return '$label, не в фильме';
  }

  @override
  String get timeline_photoGeneric => 'Фото';

  @override
  String get timeline_filmEntry => 'Фильм';

  @override
  String get timeline_filmWatchAgain => 'Смотреть ещё';

  @override
  String timeline_photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String timeline_noteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String get timeline_capturePhoto => 'Фото';

  @override
  String get timeline_captureNote => 'Заметка';

  @override
  String get timeline_addPhotoSemantics => 'Добавить фото';

  @override
  String get timeline_addNoteSemantics => 'Добавить заметку';

  @override
  String get timeline_editNote => 'Изменить заметку';

  @override
  String get timeline_deleteNote => 'Удалить заметку';

  @override
  String timeline_deleteTitle(String time) {
    return 'Удалить заметку от $time?';
  }

  @override
  String get timeline_deleteBody =>
      'Она исчезнет из этого дня и не попадёт в фильм. Фото останутся. Это нельзя отменить.';

  @override
  String get timeline_deleteUpdatesFilm =>
      'Если это есть в вашем фильме, он обновится уже без этого.';

  @override
  String get timeline_keep => 'Оставить';

  @override
  String get timeline_noteUpdated => 'Заметка изменена';

  @override
  String get timeline_noteDeleted => 'Заметка удалена';

  @override
  String get timeline_noteSavedNoStar => 'Заметка сохранена';

  @override
  String timeline_emptyTitle(String weekday) {
    return '$weekday: пока ни строчки';
  }

  @override
  String get timeline_emptyWrite => '✎ Первая заметка';

  @override
  String get timeline_emptyOrPhoto => 'или добавьте фото';

  @override
  String get timeline_emptyLine => 'Первая заметка появится тут…';

  @override
  String note_stampNew(String time) {
    return 'Новая заметка · $time';
  }

  @override
  String note_stampEdit(String time) {
    return 'Правка заметки · $time';
  }

  @override
  String get photoNote_add => '✎ Написать заметку к фото';

  @override
  String photoNote_listLabel(int count) {
    return 'Заметки к фото · $count';
  }

  @override
  String note_stampPhoto(String time) {
    return 'Заметка к фото · $time';
  }

  @override
  String note_onThisPhoto(String time) {
    return 'К этому фото · $time';
  }

  @override
  String get note_photoHint =>
      'Что здесь происходило? Пишите или нажмите на микрофон.';

  @override
  String get nav_createMemory => 'Создать событие';

  @override
  String get timeline_deletePhoto => 'Удалить фото';

  @override
  String get timeline_deletePhotoTitle => 'Удалить это фото?';

  @override
  String get timeline_photoDeleted => 'Фото удалено';

  @override
  String photo_movePromptTitle(String date) {
    return 'Это фото снято $date';
  }

  @override
  String photo_movePromptBody(String date) {
    return 'Перенести его на $date?';
  }

  @override
  String photo_moveBatchTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото сняты в другие дни',
      many: '$count фото сняты в другие дни',
      few: '$count фото сняты в другие дни',
      one: '$count фото снято в другой день',
    );
    return '$_temp0';
  }

  @override
  String get photo_moveBatchBody => 'Перенести их на дни, когда они сняты?';

  @override
  String get photo_moveAction => 'Перенести';

  @override
  String get photo_keepHere => 'Оставить здесь';

  @override
  String get photo_addedLater => 'добавлено позже';

  @override
  String get timeline_addedLater => 'добавлена позже';

  @override
  String get timeline_editTime => 'Изменить время';

  @override
  String get lastRound_specialsTitle => 'Сегодня в меню';

  @override
  String lastRound_specialsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ещё $count',
    );
    return '$_temp0';
  }

  @override
  String lastRound_round(String number) {
    String _temp0 = intl.Intl.selectLogic(
      number,
      {
        '1': 'Первый раунд',
        '2': 'Второй раунд',
        '3': 'Третий раунд',
        '4': 'Четвёртый раунд',
        '5': 'Пятый раунд',
        'other': 'Раунд $number',
      },
    );
    return '$_temp0';
  }

  @override
  String lastRound_chapterTag(String number, String count) {
    return 'Гл $number/$count';
  }

  @override
  String get lastRound_wallOfShame => 'Доска позора';

  @override
  String get lastRound_lastOrders => 'Последний заказ';

  @override
  String lastRound_prints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count снимка',
      many: '$count снимков',
      few: '$count снимка',
      one: '$count снимок',
    );
    return '$_temp0';
  }

  @override
  String lastRound_noteTag(String number) {
    return 'Заметка $number';
  }

  @override
  String get lastRound_headline => 'Ещё по одной';

  @override
  String get lastRound_receiptPlaces => 'Места';

  @override
  String get lastRound_receiptPhotos => 'Фото';

  @override
  String get lastRound_receiptNotes => 'Заметки';

  @override
  String get lastRound_receiptHours => 'Часов гуляли';

  @override
  String get lastRound_receiptTotal => 'Итого: отличный вечер';

  @override
  String get fieldNotes_plan => 'План';

  @override
  String fieldNotes_day(int day) {
    return 'День $day';
  }

  @override
  String fieldNotes_days(int first, int last) {
    return 'Дни $first–$last';
  }

  @override
  String get fieldNotes_roll => 'Плёнка 01';

  @override
  String fieldNotes_noteDay(int day) {
    return 'день $day';
  }

  @override
  String fieldNotes_countDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String fieldNotes_countPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места',
      many: '$count мест',
      few: '$count места',
      one: '$count место',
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
    return 'Шаг $step из $total';
  }

  @override
  String get createMemory_coverTitle => 'Подберите обложку';

  @override
  String get createMemory_nameError =>
      'Дайте название — рабочее тоже подойдёт.';

  @override
  String get createMemory_whereTitle => 'Где это?';

  @override
  String get createMemory_datesTitle => 'Когда это?';

  @override
  String get createMemory_vibesTitle => 'Какое настроение?';

  @override
  String get createMemory_next => 'Далее →';

  @override
  String get createMemory_skip => 'Пропустить шаг';

  @override
  String get createMemory_datesLabel => 'Даты';

  @override
  String createMemory_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get createMemory_datesEmpty => 'Выберите дни';

  @override
  String get createMemory_hintEmpty =>
      'Проведите пальцем по дням — или коснитесь первого и последнего.';

  @override
  String createMemory_hintFirstDay(String date) {
    return 'Теперь коснитесь последнего дня — или $date ещё раз для одного дня';
  }

  @override
  String get createMemory_hintSwapped => '↺ Поменяли местами, чтобы шло вперёд';

  @override
  String get createMemory_errorDatesEmpty => 'Выберите дни, когда это было.';

  @override
  String createMemory_errorDatesOnlyStart(String date) {
    return 'Коснитесь последнего дня — или $date ещё раз для воспоминания на один день.';
  }

  @override
  String get createMemory_quickToday => 'Сегодня';

  @override
  String get createMemory_quickWeekend => 'Выходные';

  @override
  String get createMemory_quickWeek => '1 неделя';

  @override
  String get createMemory_quickTwoWeeks => '2 недели';

  @override
  String get createMemory_quickMonth => '1 месяц';

  @override
  String get createMemory_dayToday => ', сегодня';

  @override
  String get createMemory_dayRangeStart => ', начало периода';

  @override
  String get createMemory_dayRangeEnd => ', конец периода';

  @override
  String get createMemory_dayInRange => ', в периоде';

  @override
  String get createMemory_daySelectedOne => ', выбран, один день';

  @override
  String get createMemory_dayFirstPicked => ', первый день выбран';

  @override
  String get createMemory_actionStartEarlier => 'Начало на день раньше';

  @override
  String get createMemory_actionStartLater => 'Начало на день позже';

  @override
  String get createMemory_actionEndEarlier => 'Конец на день раньше';

  @override
  String get createMemory_actionEndLater => 'Конец на день позже';

  @override
  String createMemory_announceFirstDay(String date) {
    return 'Первый день: $date. Теперь выберите последний.';
  }

  @override
  String createMemory_announceRange(String range, String days) {
    return 'Даты: $range, $days';
  }

  @override
  String createMemory_announceStep(int step, int total, String name) {
    return 'Шаг $step из $total: $name';
  }

  @override
  String createMemory_announceOptional(String step) {
    return '$step, по желанию';
  }

  @override
  String get createMemory_stepCover => 'Обложка';

  @override
  String get createMemory_stepName => 'Название';

  @override
  String get createMemory_stepWhere => 'Место';

  @override
  String get createMemory_stepDates => 'Даты';

  @override
  String get createMemory_stepVibes => 'Настроение';

  @override
  String get createMemory_toastCreated => '✦ +10 звёзд · воспоминание создано';

  @override
  String get editDates_title => 'Изменить даты';

  @override
  String get editDates_change => 'Изменить даты';

  @override
  String get timePicker_titleQuest => 'Время квеста';

  @override
  String get timePicker_titleNote => 'Время заметки';

  @override
  String get timePicker_titlePhoto => 'Время фото';

  @override
  String get timePicker_periodDawn => 'Рассвет';

  @override
  String get timePicker_periodMorning => 'Утро';

  @override
  String get timePicker_periodMidday => 'Полдень';

  @override
  String get timePicker_periodAfternoon => 'День';

  @override
  String get timePicker_periodGoldenHour => 'Золотой час';

  @override
  String get timePicker_periodNight => 'Ночь';

  @override
  String get timePicker_untimed => 'Без времени';

  @override
  String get timePicker_typeHour => 'Введите часы';

  @override
  String get timePicker_typeMinutes => 'Введите минуты';

  @override
  String get timePicker_errorHours24 => 'Часы — до 23';

  @override
  String get timePicker_errorHours12 => 'Часы — от 1 до 12';

  @override
  String get timePicker_errorMinutes => 'Минуты — до 59';

  @override
  String timePicker_hoursLabel(String value) {
    return 'Часы, $value. Нажмите дважды, чтобы ввести.';
  }

  @override
  String timePicker_minutesLabel(String value) {
    return 'Минуты, $value. Нажмите дважды, чтобы ввести.';
  }

  @override
  String get timePicker_hoursNotSet =>
      'Часы не заданы. Нажмите дважды, чтобы ввести.';

  @override
  String get timePicker_minutesNotSet =>
      'Минуты не заданы. Нажмите дважды, чтобы ввести.';

  @override
  String get timePicker_hoursField => 'Часы';

  @override
  String get timePicker_minutesField => 'Минуты';

  @override
  String get timePicker_padBackspace => 'Стереть цифру';

  @override
  String get timePicker_padDone => 'Закрыть цифры';

  @override
  String get timePicker_earlier => 'На минуту раньше';

  @override
  String get timePicker_later => 'На минуту позже';

  @override
  String get timePicker_meridiemGroup => 'AM или PM';

  @override
  String get timePicker_dialLabel => 'Время суток';

  @override
  String get timePicker_dialNoTime => 'Время не задано';

  @override
  String timePicker_dialValue(String time, String period) {
    return '$time, $period';
  }

  @override
  String get timePicker_untimedHint => 'Проведите по небу или выберите время';

  @override
  String get timePicker_quickGroup => 'Быстрый выбор';

  @override
  String get timePicker_quickNow => 'Сейчас';

  @override
  String get timePicker_quickMorning => 'Утро';

  @override
  String get timePicker_quickNoon => 'Полдень';

  @override
  String get timePicker_quickEvening => 'Вечер';

  @override
  String get timePicker_quickNight => 'Ночь';

  @override
  String get timePicker_noTime => 'Без времени';

  @override
  String get timePicker_noTimeSub => 'Квест остаётся в дне без времени';

  @override
  String get timePicker_announceNoTime =>
      'Без времени. Этот пункт остаётся без времени.';

  @override
  String timePicker_announceTime(String time) {
    return '$time';
  }

  @override
  String get error_noFilmPass => 'У вас не осталось пропусков на фильм.';

  @override
  String get error_filmNotReady =>
      'Фильм этого события ещё не готов. Сначала добавьте ещё несколько фото.';

  @override
  String get error_filmLocked =>
      'Откройте этот фильм, прежде чем сохранить его навсегда.';

  @override
  String get filmPreview_headline => 'Смотреть фильм целиком';

  @override
  String filmPreview_days(int from, int to) {
    return 'Дни $from–$to';
  }

  @override
  String filmPreview_day(int day) {
    return 'День $day';
  }

  @override
  String filmPreview_moreSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ещё $count секунды',
      many: 'ещё $count секунд',
      few: 'ещё $count секунды',
      one: 'ещё $count секунда',
    );
    return '$_temp0';
  }

  @override
  String filmPreview_moreMinutes(int minutes, int seconds) {
    return 'ещё $minutes мин $seconds с';
  }

  @override
  String filmPreview_dataLine(String days, String time) {
    return '$days · $time';
  }

  @override
  String get filmPreview_usePass => 'Использовать 1 пропуск';

  @override
  String get filmPreview_unlock => 'Открыть весь фильм';

  @override
  String get filmPreview_notNow => 'Не сейчас';

  @override
  String get filmPreview_unlocked => '✓ Весь фильм открыт';

  @override
  String get filmPreview_offline =>
      'Нет сети. Подключитесь, чтобы открыть фильм.';

  @override
  String get filmOptions_title => 'Откройте свой фильм';

  @override
  String get filmOptions_titleProfile => 'Откройте свои фильмы';

  @override
  String filmOptions_chapters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count главы',
      many: '$count глав',
      few: '$count главы',
      one: '$count глава',
    );
    return '$_temp0';
  }

  @override
  String get filmOptions_passTitle => 'Пропуск на фильм';

  @override
  String get filmOptions_passLine => 'Один фильм навсегда.';

  @override
  String get filmOptions_threeTitle => '3 пропуска';

  @override
  String get filmOptions_threeLine => 'Три следующих фильма.';

  @override
  String filmOptions_threeBadge(int percent) {
    return 'Выгода $percent%';
  }

  @override
  String get filmOptions_proTitle => 'Pro';

  @override
  String get filmOptions_proLine => 'Все фильмы.';

  @override
  String get filmOptions_proBadge => 'Выгоднее всего';

  @override
  String get filmOptions_perYear => 'в год';

  @override
  String filmOptions_buyPass(String price) {
    return 'Открыть за $price';
  }

  @override
  String filmOptions_buyThree(String price) {
    return '3 пропуска · $price';
  }

  @override
  String filmOptions_buyPro(String price) {
    return 'Pro · $price в год';
  }

  @override
  String get filmOptions_threeNote => '1 сразу · 2 на потом';

  @override
  String get filmOptions_proNote =>
      'Продлевается каждый год. Отмена в любой момент.';

  @override
  String get filmOptions_restore => 'Восстановить покупки';

  @override
  String get filmOptions_terms => 'Условия';

  @override
  String get filmOptions_privacy => 'Конфиденциальность';

  @override
  String get filmOptions_loading => 'Открываем App Store…';

  @override
  String get filmOptions_unlockedTitle => 'Весь фильм открыт';

  @override
  String get filmOptions_unlockedLine => 'Продолжаем с главы 2…';

  @override
  String get filmOptions_proDoneTitle => 'У вас Pro';

  @override
  String get filmOptions_proDoneLine => 'Все фильмы открыты.';

  @override
  String get filmOptions_passesAdded => 'Пропуски добавлены';

  @override
  String get filmOptions_failedTitle => 'Не удалось связаться с App Store';

  @override
  String get filmOptions_failedLine => 'Деньги не списаны.';

  @override
  String get filmOptions_tryAgain => 'Попробовать снова';

  @override
  String get filmOptions_pendingTitle => 'Ждём подтверждения';

  @override
  String get filmOptions_pendingLine => 'Фильм откроется после подтверждения.';

  @override
  String get filmOptions_confirmingTitle => 'Почти готово';

  @override
  String get filmOptions_confirmingLine =>
      'Покупка подтверждается. Она появится через минуту.';

  @override
  String get filmOptions_restoreNone =>
      'Для этого Apple ID покупок не найдено.';

  @override
  String get timeline_filmPreview => 'Предпоказ';

  @override
  String get timeline_filmMaking => 'Собираем…';

  @override
  String get timeline_filmMakingSemantics => 'Собираем ваш фильм';

  @override
  String get timeline_filmPreviewSemantics => 'Предпоказ фильма';

  @override
  String get journal_secondMemoryNote =>
      'Журнал всегда бесплатный. Следующие фильмы открываются с пропуском или Pro.';

  @override
  String get journal_secondMemoryGotIt => 'Понятно';

  @override
  String get plan_sectionLabel => 'Ваш план';

  @override
  String get plan_first => 'Первый фильм — в подарок';

  @override
  String get plan_free => 'Открывайте фильмы с пропуском или Pro';

  @override
  String plan_passes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пропуска на фильм',
      many: '$count пропусков на фильм',
      few: '$count пропуска на фильм',
      one: '$count пропуск на фильм',
    );
    return '$_temp0';
  }

  @override
  String plan_proRenews(String date) {
    return 'Pro · продление $date';
  }

  @override
  String get plan_seeOptions => 'Варианты';

  @override
  String get plan_buyMore => 'Купить ещё';

  @override
  String get plan_manage => 'Управлять подпиской ↗';

  @override
  String get plan_restored => 'Покупки восстановлены';

  @override
  String get plan_loadFailed => 'Не удалось загрузить ваш план';

  @override
  String get filmSave_video => 'Сохранить видео';

  @override
  String get filmSave_options => 'Параметры фильма';

  @override
  String filmSave_inlineSaving(String pct) {
    return 'Сохраняем · $pct';
  }

  @override
  String get filmSave_headline => 'Сохраняем фильм';

  @override
  String filmSave_line(String pct) {
    return '$pct · не закрывайте Storyni';
  }

  @override
  String get filmSave_cancel => 'Отмена';

  @override
  String get filmSave_doneHeadline => 'Сохранено в Фото';

  @override
  String get filmSave_share => 'Поделиться';

  @override
  String get filmSave_done => 'Готово';

  @override
  String filmSave_pausedHeadline(String pct) {
    return 'Пауза на $pct';
  }

  @override
  String get filmSave_continue => 'Продолжить';

  @override
  String get filmSave_failHeadline => 'Не удалось сохранить видео';

  @override
  String get filmSave_tryAgain => 'Попробовать снова';

  @override
  String get filmSave_spaceHeadline => 'Мало места на телефоне';

  @override
  String filmSave_spaceLine(int mb) {
    return 'Освободите около $mb МБ и попробуйте снова.';
  }

  @override
  String get filmSave_permissionHeadline => 'Storyni не может сохранить в Фото';

  @override
  String get filmSave_openSettings => 'Открыть настройки';

  @override
  String filmSave_announceProgress(String pct) {
    return 'Сохраняем фильм, $pct';
  }

  @override
  String get profile_deleteAccount => 'Удалить аккаунт';

  @override
  String get deleteAccount_title => 'Удалить аккаунт?';

  @override
  String get deleteAccount_body =>
      'Аккаунт и всё в нём удалятся навсегда: все воспоминания с фото, заметками, заданиями и расходами и все фильмы. Это нельзя отменить.';

  @override
  String get deleteAccount_passes => 'Неиспользованные пропуски сгорят.';

  @override
  String get deleteAccount_pro =>
      'Pro оплачивается через Apple: удаление аккаунта его не отменяет. Отмените подписку в Настройках iPhone › ваше имя › Подписки.';

  @override
  String get deleteAccount_confirm => 'Удалить навсегда';

  @override
  String get deleteAccount_deleting => 'Удаляем…';

  @override
  String get deleteAccount_failed =>
      'Не удалось удалить аккаунт до конца. Попробуйте ещё раз.';

  @override
  String get director_titleFilm => 'Для фильма нужен режиссёр Storyni';

  @override
  String get director_sentence =>
      'Он читает ваши заметки и выбирает лучшие фото, чтобы фильм рассказал именно вашу историю.';

  @override
  String get director_factSent =>
      'Отправляются только уменьшенные копии фото и заметки воспоминания, и только для вашего фильма.';

  @override
  String get director_factProvider =>
      'Использует Claude (ИИ от Anthropic). Можно выключить в любой момент в профиле.';

  @override
  String get director_sentLink => 'Что именно отправляется';

  @override
  String get director_turnOn => 'Включить';

  @override
  String get director_cancel => 'Отмена';

  @override
  String get director_close => 'Закрыть';

  @override
  String get director_sentLead =>
      'Для каждого создания фильма из воспоминания:';

  @override
  String get director_sentLabel => 'Отправляется';

  @override
  String get director_sentPhotos => 'Уменьшенные копии его фото';

  @override
  String get director_sentNotes => 'Его заметки и подписи';

  @override
  String get director_sentMemory =>
      'Его название, настроение, места, даты и время';

  @override
  String get director_sentDayTitles => 'Названия дней';

  @override
  String get director_notSentLabel => 'Не отправляется';

  @override
  String get director_notSentName => 'Ваше имя и почта';

  @override
  String get director_notSentContacts => 'Ваши контакты';

  @override
  String get director_notSentMemories => 'Другие ваши воспоминания';

  @override
  String get director_gotIt => 'Понятно';

  @override
  String get director_sampleNote =>
      'Встали до рассвета, а всё небо было в шарах.';

  @override
  String get director_sampleTitle => '«Всё небо было в шарах.»';

  @override
  String get director_sampleKicker => 'День 1 · пример';

  @override
  String get director_a11yStage =>
      'Пример: разрозненные фото и заметка от руки собираются в страницу фильма — заметка становится заголовком над лучшим фото.';

  @override
  String get director_titleProfile => 'Включить режиссёра Storyni';

  @override
  String get director_kicker => 'Как создаются ваши фильмы';

  @override
  String get director_headline => 'Знакомьтесь:\nрежиссёр Storyni';

  @override
  String get director_factTraining =>
      'Никогда не используется для обучения ИИ.';

  @override
  String get director_notNow => 'Не сейчас';

  @override
  String get director_profileSection => 'Фильмы';

  @override
  String get director_profileTitle => 'Режиссёр Storyni';

  @override
  String get director_profileLine =>
      'Ваш ИИ-режиссёр: создаёт фильмы из ваших заметок и лучших фото. Использует Claude от Anthropic.';

  @override
  String get director_offTitle => 'Выключить\nрежиссёра Storyni?';

  @override
  String get director_offMessage =>
      'Для новых фильмов нужен режиссёр Storyni. Уже готовые фильмы продолжат воспроизводиться.';

  @override
  String get director_offKeep => 'Оставить';

  @override
  String get director_offTurnOff => 'Выключить';

  @override
  String get analytics_headline => 'Помогите улучшить\nStoryni';

  @override
  String get analytics_sentence =>
      'Делитесь анонимными данными об использовании и сбоях: так мы увидим, что работает, и исправим ошибки.';

  @override
  String get analytics_factSent =>
      'Отправляются: какими функциями вы пользуетесь, сбои, версия и язык приложения, модель iPhone.';

  @override
  String get analytics_factNever =>
      'Никогда не отправляются: ваши фото, заметки, подписи, места, имя и email.';

  @override
  String get analytics_factWhere =>
      'Данные хранит PostHog в ЕС под случайным ID. Изменить выбор можно в профиле.';

  @override
  String get analytics_allow => 'Разрешить';

  @override
  String get analytics_notNow => 'Не сейчас';

  @override
  String get analytics_settingsTitle =>
      'Отправлять данные об использовании и сбоях';

  @override
  String get analytics_settingsLine => 'Анонимно. Помогает улучшать Storyni.';
}
