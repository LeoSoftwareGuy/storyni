import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @common_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get common_done;

  /// No description provided for @common_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get common_retry;

  /// Snackbar action that opens the paywall.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get common_upgrade;

  /// Bottom nav tab. @maxLength 9
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get nav_home;

  /// Bottom nav tab. @maxLength 9
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get nav_expenses;

  /// Eyebrow above the date picker when the caller gives no label.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get datePicker_defaultLabel;

  /// Body of a coming-soon page.
  ///
  /// In en, this message translates to:
  /// **'{title} is on its way.'**
  String placeholder_onItsWay(String title);

  /// No description provided for @error_network.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection.'**
  String get error_network;

  /// No description provided for @error_permission.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission.'**
  String get error_permission;

  /// No description provided for @error_notFound.
  ///
  /// In en, this message translates to:
  /// **'The requested data was not found.'**
  String get error_notFound;

  /// No description provided for @error_unknown.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred. Try again later.'**
  String get error_unknown;

  /// No description provided for @error_questPlanningClosed.
  ///
  /// In en, this message translates to:
  /// **'This memory was logged after the trip ended, so there\'s nothing to plan.'**
  String get error_questPlanningClosed;

  /// No description provided for @error_authLink.
  ///
  /// In en, this message translates to:
  /// **'That link has expired or was already used. If you\'ve already confirmed your email, just log in.'**
  String get error_authLink;

  /// No description provided for @error_passwordResetLink.
  ///
  /// In en, this message translates to:
  /// **'That reset link has expired or was already used. Send yourself a new one.'**
  String get error_passwordResetLink;

  /// No description provided for @error_rateLimitedEmail.
  ///
  /// In en, this message translates to:
  /// **'We\'ve sent too many emails for now. Please try again in a little while.'**
  String get error_rateLimitedEmail;

  /// No description provided for @error_rateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a bit and try again.'**
  String get error_rateLimited;

  /// No description provided for @error_rateLimitedSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Too many attempts. Please wait 1 second and try again.} other{Too many attempts. Please wait {count} seconds and try again.}}'**
  String error_rateLimitedSeconds(int count);

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @common_dayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String common_dayCount(int count);

  /// No description provided for @common_photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String common_photoCount(int count);

  /// No description provided for @auth_logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get auth_logIn;

  /// Mode toggle segment.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get auth_createAccount;

  /// Sign-up submit button.
  ///
  /// In en, this message translates to:
  /// **'Create my account'**
  String get auth_createMyAccount;

  /// Auth title, line 1 (upright).
  ///
  /// In en, this message translates to:
  /// **'Begin your'**
  String get auth_titleLead;

  /// Auth title, line 2 (italic accent).
  ///
  /// In en, this message translates to:
  /// **'collection.'**
  String get auth_titleEmphasis;

  /// No description provided for @auth_nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get auth_nameLabel;

  /// Example name in the empty field.
  ///
  /// In en, this message translates to:
  /// **'Ada Wong'**
  String get auth_nameHint;

  /// No description provided for @auth_emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get auth_emailLabel;

  /// No description provided for @auth_emailHint.
  ///
  /// In en, this message translates to:
  /// **'ada@example.com'**
  String get auth_emailHint;

  /// No description provided for @auth_passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get auth_passwordLabel;

  /// No description provided for @auth_confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get auth_confirmPasswordLabel;

  /// No description provided for @auth_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get auth_nameRequired;

  /// No description provided for @auth_emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email.'**
  String get auth_emailRequired;

  /// No description provided for @auth_emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get auth_emailInvalid;

  /// No description provided for @auth_passwordRequiredSignup.
  ///
  /// In en, this message translates to:
  /// **'Enter a password.'**
  String get auth_passwordRequiredSignup;

  /// No description provided for @auth_passwordRequiredLogin.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get auth_passwordRequiredLogin;

  /// No description provided for @auth_passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters.'**
  String get auth_passwordTooShort;

  /// No description provided for @auth_passwordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get auth_passwordsMismatch;

  /// No description provided for @auth_showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get auth_showPassword;

  /// No description provided for @auth_hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get auth_hidePassword;

  /// No description provided for @auth_strengthWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get auth_strengthWeak;

  /// No description provided for @auth_strengthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get auth_strengthGood;

  /// No description provided for @auth_strengthStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get auth_strengthStrong;

  /// Divider between the form and social sign-in.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get auth_or;

  /// Apple's own button wording per language.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get auth_signInWithApple;

  /// No description provided for @auth_continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get auth_continueWithGoogle;

  /// No description provided for @auth_checkInbox.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get auth_checkInbox;

  /// {email} is shown bold.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Open it on this phone and you\'ll be signed straight in, or confirm anywhere and log in here.'**
  String auth_confirmationSent(String email);

  /// No description provided for @auth_backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to log in'**
  String get auth_backToLogin;

  /// No description provided for @auth_resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String auth_resendIn(int seconds);

  /// No description provided for @auth_resendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get auth_resendEmail;

  /// No description provided for @auth_sentAgain.
  ///
  /// In en, this message translates to:
  /// **'Sent again ✓'**
  String get auth_sentAgain;

  /// No description provided for @auth_useDifferentEmail.
  ///
  /// In en, this message translates to:
  /// **'Use a different email'**
  String get auth_useDifferentEmail;

  /// No description provided for @auth_forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get auth_forgotPassword;

  /// No description provided for @auth_forgotTitleLead.
  ///
  /// In en, this message translates to:
  /// **'Reset your'**
  String get auth_forgotTitleLead;

  /// No description provided for @auth_forgotTitleEmphasis.
  ///
  /// In en, this message translates to:
  /// **'password.'**
  String get auth_forgotTitleEmphasis;

  /// No description provided for @auth_forgotIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the email you signed up with and we\'ll send you a link to choose a new password.'**
  String get auth_forgotIntro;

  /// No description provided for @auth_sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get auth_sendResetLink;

  /// No description provided for @auth_checkEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get auth_checkEmail;

  /// Shown for every address, so it must not say whether an account exists (#485).
  ///
  /// In en, this message translates to:
  /// **'If there\'s a Storyni account for {email}, we\'ve sent it a link to choose a new password. Open it on this phone.'**
  String auth_resetLinkSent(String email);

  /// No description provided for @auth_sendNewLink.
  ///
  /// In en, this message translates to:
  /// **'Send a new link'**
  String get auth_sendNewLink;

  /// No description provided for @auth_newPasswordTitleLead.
  ///
  /// In en, this message translates to:
  /// **'Choose a new'**
  String get auth_newPasswordTitleLead;

  /// No description provided for @auth_newPasswordTitleEmphasis.
  ///
  /// In en, this message translates to:
  /// **'password.'**
  String get auth_newPasswordTitleEmphasis;

  /// No description provided for @auth_newPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'You\'ll use it to log in from now on.'**
  String get auth_newPasswordIntro;

  /// No description provided for @auth_newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get auth_newPasswordLabel;

  /// No description provided for @auth_saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get auth_saveNewPassword;

  /// No description provided for @auth_passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated.'**
  String get auth_passwordUpdated;

  /// Mono eyebrow, uppercased in code. @maxLength 26
  ///
  /// In en, this message translates to:
  /// **'Your memory companion'**
  String get guest_eyebrow;

  /// Hero headline line 1 (upright).
  ///
  /// In en, this message translates to:
  /// **'Every memory,'**
  String get guest_headlineLead;

  /// Hero headline line 2 (italic accent).
  ///
  /// In en, this message translates to:
  /// **'beautifully captured.'**
  String get guest_headlineEmphasis;

  /// No description provided for @guest_body.
  ///
  /// In en, this message translates to:
  /// **'From big celebrations to spontaneous little adventures, some moments are just too good to forget. Plan them, live them, and let us turn the best bits into stories you\'ll want to revisit again and again.'**
  String get guest_body;

  /// No description provided for @guest_occasionWeddings.
  ///
  /// In en, this message translates to:
  /// **'Weddings'**
  String get guest_occasionWeddings;

  /// No description provided for @guest_occasionTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get guest_occasionTrips;

  /// No description provided for @guest_occasionBirthdays.
  ///
  /// In en, this message translates to:
  /// **'Birthdays'**
  String get guest_occasionBirthdays;

  /// No description provided for @guest_occasionMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get guest_occasionMilestones;

  /// No description provided for @guest_cta.
  ///
  /// In en, this message translates to:
  /// **'Start capturing your moments'**
  String get guest_cta;

  /// No description provided for @guest_howTitle.
  ///
  /// In en, this message translates to:
  /// **'Make plans. Make memories. Make them last.'**
  String get guest_howTitle;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'The before'**
  String get guest_stepBeforeEyebrow;

  /// No description provided for @guest_stepBeforeTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan the fun. We\'ll handle the details.'**
  String get guest_stepBeforeTitle;

  /// No description provided for @guest_stepBeforeBody.
  ///
  /// In en, this message translates to:
  /// **'Big weekend? Little adventure? Just a Tuesday worth remembering? Map out your plans, make your lists, and keep everything in one happy place.'**
  String get guest_stepBeforeBody;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'The during'**
  String get guest_stepDuringEyebrow;

  /// No description provided for @guest_stepDuringTitle.
  ///
  /// In en, this message translates to:
  /// **'Live it up. Jot it down.'**
  String get guest_stepDuringTitle;

  /// No description provided for @guest_stepDuringBody.
  ///
  /// In en, this message translates to:
  /// **'Snap photos, drop little notes, and take on surprise challenges along the way. The best memories aren\'t always the ones you planned.'**
  String get guest_stepDuringBody;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'The after'**
  String get guest_stepAfterEyebrow;

  /// No description provided for @guest_stepAfterTitle.
  ///
  /// In en, this message translates to:
  /// **'Good times deserve a replay.'**
  String get guest_stepAfterTitle;

  /// No description provided for @guest_stepAfterBody.
  ///
  /// In en, this message translates to:
  /// **'When the adventure ends, watch your moments come together in a personal highlight film. Relive the magic and keep the memories.'**
  String get guest_stepAfterBody;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'A few memories, kept'**
  String get guest_sampleMemoriesEyebrow;

  /// No description provided for @guest_sampleTokyo.
  ///
  /// In en, this message translates to:
  /// **'Family trip to Tokyo'**
  String get guest_sampleTokyo;

  /// No description provided for @guest_sampleSolo.
  ///
  /// In en, this message translates to:
  /// **'A solo getaway'**
  String get guest_sampleSolo;

  /// No description provided for @guest_sampleAnniversary.
  ///
  /// In en, this message translates to:
  /// **'Our anniversary'**
  String get guest_sampleAnniversary;

  /// No description provided for @guest_sampleGraduation.
  ///
  /// In en, this message translates to:
  /// **'Graduation'**
  String get guest_sampleGraduation;

  /// No description provided for @guest_sampleFood.
  ///
  /// In en, this message translates to:
  /// **'A food lover\'s weekend'**
  String get guest_sampleFood;

  /// No description provided for @guest_sampleBucketList.
  ///
  /// In en, this message translates to:
  /// **'A bucket-list moment'**
  String get guest_sampleBucketList;

  /// No description provided for @common_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get common_today;

  /// Day pager / hero pill. ET abbreviates per spec.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String common_dayOf(int day, int total);

  /// No description provided for @common_starCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String common_starCount(int count);

  /// Greeting when the profile has no username (e.g. Apple sign-in hid the name).
  ///
  /// In en, this message translates to:
  /// **'Hello!'**
  String get home_greetingNoName;

  /// {name} is shown in the accent colour.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String home_greeting(String name);

  /// Mono eyebrow, uppercased in code. @maxLength 26
  ///
  /// In en, this message translates to:
  /// **'Happening now'**
  String get home_happeningNow;

  /// Mono eyebrow, uppercased in code. @maxLength 26
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get home_comingUp;

  /// Mono eyebrow and badge.
  ///
  /// In en, this message translates to:
  /// **'Kept forever'**
  String get home_keptForever;

  /// Mono eyebrow, uppercased in code: finished memories whose film isn't kept yet.
  ///
  /// In en, this message translates to:
  /// **'Ready to keep'**
  String get home_readyToKeep;

  /// No description provided for @home_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get home_emptyTitle;

  /// No description provided for @home_emptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start your first memory and watch it become a journal you keep forever.'**
  String get home_emptyBody;

  /// No description provided for @home_emptyCta.
  ///
  /// In en, this message translates to:
  /// **'Create your first memory'**
  String get home_emptyCta;

  /// No description provided for @home_keptForeverEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories logged yet — they show up here once a trip wraps.'**
  String get home_keptForeverEmpty;

  /// Stat label under the number, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{memory} other{memories}}'**
  String home_statMemories(int count);

  /// Stat label under the number, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{place} other{places}}'**
  String home_statPlaces(int count);

  /// Stat label under the number, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day} other{days}}'**
  String home_statDays(int count);

  /// Countdown pill on an upcoming memory.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get home_countdownToday;

  /// Countdown pill on an upcoming memory.
  ///
  /// In en, this message translates to:
  /// **'in {days}d'**
  String home_countdownInDays(int days);

  /// No description provided for @home_datesTbd.
  ///
  /// In en, this message translates to:
  /// **'Dates TBD'**
  String get home_datesTbd;

  /// No description provided for @home_questsPlanned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 quest planned} other{{count} quests planned}}'**
  String home_questsPlanned(int count);

  /// No description provided for @home_nothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get home_nothingPlanned;

  /// No description provided for @home_planArrow.
  ///
  /// In en, this message translates to:
  /// **'Plan →'**
  String get home_planArrow;

  /// Hero action button. @maxLength 10
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get home_actionPlan;

  /// Hero action button. @maxLength 10
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get home_actionExpenses;

  /// Hero action button. @maxLength 10
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get home_actionJournal;

  /// Screen-reader label for the hero card cover tap.
  ///
  /// In en, this message translates to:
  /// **'Open plan'**
  String get home_coverOpenPlan;

  /// Screen-reader label for the hero card cover tap.
  ///
  /// In en, this message translates to:
  /// **'Open journal'**
  String get home_coverOpenJournal;

  /// No description provided for @home_checklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get home_checklist;

  /// No description provided for @home_packedProgress.
  ///
  /// In en, this message translates to:
  /// **'{packed} of {total} packed →'**
  String home_packedProgress(int packed, int total);

  /// No description provided for @vibe_romantic.
  ///
  /// In en, this message translates to:
  /// **'Romantic'**
  String get vibe_romantic;

  /// No description provided for @vibe_adventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get vibe_adventure;

  /// No description provided for @vibe_cultural.
  ///
  /// In en, this message translates to:
  /// **'Cultural'**
  String get vibe_cultural;

  /// No description provided for @vibe_chill.
  ///
  /// In en, this message translates to:
  /// **'Chill'**
  String get vibe_chill;

  /// No description provided for @vibe_foodie.
  ///
  /// In en, this message translates to:
  /// **'Foodie'**
  String get vibe_foodie;

  /// No description provided for @vibe_roadTrip.
  ///
  /// In en, this message translates to:
  /// **'Road trip'**
  String get vibe_roadTrip;

  /// No description provided for @vibe_hikingCamping.
  ///
  /// In en, this message translates to:
  /// **'Hiking & camping'**
  String get vibe_hikingCamping;

  /// No description provided for @vibe_wellness.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get vibe_wellness;

  /// No description provided for @vibe_wildlife.
  ///
  /// In en, this message translates to:
  /// **'Wildlife'**
  String get vibe_wildlife;

  /// No description provided for @vibe_nightlife.
  ///
  /// In en, this message translates to:
  /// **'Nightlife'**
  String get vibe_nightlife;

  /// No description provided for @vibe_photography.
  ///
  /// In en, this message translates to:
  /// **'Photography'**
  String get vibe_photography;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'New memory'**
  String get trip_newMemory;

  /// No description provided for @trip_createTitleLead.
  ///
  /// In en, this message translates to:
  /// **'What deserves'**
  String get trip_createTitleLead;

  /// No description provided for @trip_createTitleEmphasis.
  ///
  /// In en, this message translates to:
  /// **'a memory?'**
  String get trip_createTitleEmphasis;

  /// No description provided for @trip_nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name it'**
  String get trip_nameLabel;

  /// No description provided for @trip_nameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Summer in Tokyo'**
  String get trip_nameHint;

  /// No description provided for @trip_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give this memory a name.'**
  String get trip_nameRequired;

  /// No description provided for @trip_whereLabel.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get trip_whereLabel;

  /// No description provided for @trip_whereHint.
  ///
  /// In en, this message translates to:
  /// **'Where?'**
  String get trip_whereHint;

  /// No description provided for @trip_startsLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get trip_startsLabel;

  /// No description provided for @trip_endsLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get trip_endsLabel;

  /// No description provided for @trip_endBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'End date can\'t be before the start date.'**
  String get trip_endBeforeStart;

  /// No description provided for @trip_datesRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a start and end date.'**
  String get trip_datesRequired;

  /// No description provided for @trip_datesHint.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet? Pick your best guess you can change it later.'**
  String get trip_datesHint;

  /// No description provided for @trip_vibeLabel.
  ///
  /// In en, this message translates to:
  /// **'The vibe'**
  String get trip_vibeLabel;

  /// Shown for a moment when a vibe is tapped past the limit (#432).
  ///
  /// In en, this message translates to:
  /// **'Pick up to {count}'**
  String trip_vibesLimit(int count);

  /// No description provided for @trip_vibesChosen.
  ///
  /// In en, this message translates to:
  /// **'{count} chosen'**
  String trip_vibesChosen(int count);

  /// No description provided for @trip_createCta.
  ///
  /// In en, this message translates to:
  /// **'Create memory'**
  String get trip_createCta;

  /// {stars} is common_starCount(10), shown highlighted.
  ///
  /// In en, this message translates to:
  /// **'Creating this earns {stars}. Log a note each day and you\'ll unlock Storyteller.'**
  String trip_rewardNudge(String stars);

  /// No description provided for @trip_coverChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a cover'**
  String get trip_coverChoose;

  /// No description provided for @trip_coverUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload a cover photo'**
  String get trip_coverUploadTitle;

  /// No description provided for @trip_takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get trip_takePhoto;

  /// No description provided for @trip_chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get trip_chooseFromGallery;

  /// No description provided for @trip_deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this memory'**
  String get trip_deleteTitle;

  /// No description provided for @trip_deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Yes! Delete it forever'**
  String get trip_deleteConfirm;

  /// No description provided for @trip_noteDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day of notes} other{{count} days of notes}}'**
  String trip_noteDays(int count);

  /// {photos} is common_photoCount, {notes} is trip_noteDays.
  ///
  /// In en, this message translates to:
  /// **'This removes {photos} and {notes}. Your earned stars are lost. It can\'t be undone.'**
  String trip_deleteConsequence(String photos, String notes);

  /// No description provided for @common_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get common_edit;

  /// No description provided for @common_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get common_delete;

  /// No description provided for @common_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get common_save;

  /// Star award toast. The ✦ glyph replaces the word "star" (spec Phase 4).
  ///
  /// In en, this message translates to:
  /// **'+1 ✦ · quest done'**
  String get toast_questDone;

  /// Checklist toast (no stars awarded).
  ///
  /// In en, this message translates to:
  /// **'✦ Packed — nice'**
  String get toast_packed;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'The plan'**
  String get plan_eyebrow;

  /// Follows home_questsPlanned after a ·.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day total} other{{count} days total}}'**
  String plan_daysTotal(int count);

  /// No description provided for @plan_noDates.
  ///
  /// In en, this message translates to:
  /// **'Add dates to this memory to start planning your days.'**
  String get plan_noDates;

  /// Day pager title / tab.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String plan_dayN(int day);

  /// Mono sub-line under the day title.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String plan_doneCount(int done, int total);

  /// No description provided for @plan_addQuest.
  ///
  /// In en, this message translates to:
  /// **'+ Add a quest'**
  String get plan_addQuest;

  /// No description provided for @plan_addQuestToDay.
  ///
  /// In en, this message translates to:
  /// **'+ Add a quest to Day {day}'**
  String plan_addQuestToDay(int day);

  /// No description provided for @plan_addTitle.
  ///
  /// In en, this message translates to:
  /// **'Add plan'**
  String get plan_addTitle;

  /// No description provided for @plan_editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit plan'**
  String get plan_editTitle;

  /// No description provided for @plan_nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name this plan'**
  String get plan_nameLabel;

  /// No description provided for @plan_nameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pack the car'**
  String get plan_nameHint;

  /// No description provided for @plan_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give this plan a name.'**
  String get plan_nameRequired;

  /// No description provided for @plan_timeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get plan_timeLabel;

  /// No description provided for @plan_noTime.
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get plan_noTime;

  /// No description provided for @plan_detailLabel.
  ///
  /// In en, this message translates to:
  /// **'Detail (optional)'**
  String get plan_detailLabel;

  /// No description provided for @plan_detailHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Cooler, blankets, hiking boots'**
  String get plan_detailHint;

  /// No description provided for @manage_title.
  ///
  /// In en, this message translates to:
  /// **'Edit this memory'**
  String get manage_title;

  /// The memory's name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get manage_nameLabel;

  /// No description provided for @manage_rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get manage_rename;

  /// No description provided for @manage_saveDates.
  ///
  /// In en, this message translates to:
  /// **'Save dates'**
  String get manage_saveDates;

  /// No description provided for @manage_deleteAndSave.
  ///
  /// In en, this message translates to:
  /// **'Delete and save'**
  String get manage_deleteAndSave;

  /// Two-step warning when new dates leave content outside the memory (#271). {range} is the new 'd MMM y – d MMM y' range; {items} is a comma-joined list of manage_noteCount / common_photoCount / manage_questCount / manage_bonusTaskCount.
  ///
  /// In en, this message translates to:
  /// **'Outside {range}: {items}. They\'ll be deleted. This can\'t be undone.'**
  String manage_datesConsequence(String range, String items);

  /// No description provided for @manage_noteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String manage_noteCount(int count);

  /// No description provided for @manage_questCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 quest} other{{count} quests}}'**
  String manage_questCount(int count);

  /// No description provided for @manage_bonusTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bonus task} other{{count} bonus tasks}}'**
  String manage_bonusTaskCount(int count);

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get manage_cover;

  /// No description provided for @manage_saveVibes.
  ///
  /// In en, this message translates to:
  /// **'Save vibes'**
  String get manage_saveVibes;

  /// Edit sheet (#484): the picked vibes switch the memory's film. {from} and {to} are film_style* names.
  ///
  /// In en, this message translates to:
  /// **'Film style: {from} → {to}'**
  String manage_filmStyleChange(String from, String to);

  /// Edit sheet for a memory whose film was kept forever (#484): why vibes and dates can't change.
  ///
  /// In en, this message translates to:
  /// **'The film style is part of the kept film, so the vibes and dates stay as they are.'**
  String get manage_keptLocked;

  /// Edit sheet, past memory (#484): new dates would leave photos or notes outside the memory, so they can't be saved. {items} is e.g. '3 photos and 1 note' (common_photoCount / manage_noteCount joined), {days} the Journal days, e.g. '12 Apr, 13 Apr'.
  ///
  /// In en, this message translates to:
  /// **'{items} would fall outside these dates ({days}). Pick dates that include them.'**
  String manage_datesBlocked(String items, String days);

  /// No description provided for @manage_and.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String manage_and(String first, String second);

  /// No description provided for @checklist_title.
  ///
  /// In en, this message translates to:
  /// **'Pack for the trip'**
  String get checklist_title;

  /// No description provided for @checklist_emptyCategory.
  ///
  /// In en, this message translates to:
  /// **'No items in this category yet.'**
  String get checklist_emptyCategory;

  /// No description provided for @checklist_addHint.
  ///
  /// In en, this message translates to:
  /// **'Add something of your own...'**
  String get checklist_addHint;

  /// Badge on must-pack items.
  ///
  /// In en, this message translates to:
  /// **'Essential'**
  String get checklist_essential;

  /// No description provided for @checklist_packedOf.
  ///
  /// In en, this message translates to:
  /// **'{checked} of {total} packed'**
  String checklist_packedOf(int checked, int total);

  /// No description provided for @checklist_catTravelEssentials.
  ///
  /// In en, this message translates to:
  /// **'Travel essentials'**
  String get checklist_catTravelEssentials;

  /// No description provided for @checklist_catClothingShoes.
  ///
  /// In en, this message translates to:
  /// **'Clothing & shoes'**
  String get checklist_catClothingShoes;

  /// No description provided for @checklist_catGadgetsTech.
  ///
  /// In en, this message translates to:
  /// **'Gadgets & tech'**
  String get checklist_catGadgetsTech;

  /// No description provided for @checklist_catToiletriesHealth.
  ///
  /// In en, this message translates to:
  /// **'Toiletries & health'**
  String get checklist_catToiletriesHealth;

  /// No description provided for @checklist_catNiceToHaves.
  ///
  /// In en, this message translates to:
  /// **'Nice-to-haves'**
  String get checklist_catNiceToHaves;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get journal_eyebrow;

  /// Semantics label of the Journal header's ⋯ button (a past memory whose film isn't kept).
  ///
  /// In en, this message translates to:
  /// **'Edit memory'**
  String get journal_editMemory;

  /// {name} is the memory's own title (user content).
  ///
  /// In en, this message translates to:
  /// **'Day {day} — {name}'**
  String journal_dayTitle(int day, String name);

  /// Note page stamp, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Day {day} · {date}'**
  String journal_noteStamp(int day, String date);

  /// No description provided for @journal_noDates.
  ///
  /// In en, this message translates to:
  /// **'Add dates to this memory to start your journal.'**
  String get journal_noDates;

  /// No description provided for @journal_dayNotYet.
  ///
  /// In en, this message translates to:
  /// **'This day hasn\'t happened yet'**
  String get journal_dayNotYet;

  /// No description provided for @journal_toDo.
  ///
  /// In en, this message translates to:
  /// **'To Do'**
  String get journal_toDo;

  /// No description provided for @journal_todayToDo.
  ///
  /// In en, this message translates to:
  /// **'Today\'s to do'**
  String get journal_todayToDo;

  /// Wrap-up button; the unlocked one appends ▸ in code.
  ///
  /// In en, this message translates to:
  /// **'View wrap-up'**
  String get journal_viewWrapUp;

  /// {ask} is one of journal_wrapUpAsk*.
  ///
  /// In en, this message translates to:
  /// **'Your film needs a little more to work with. {ask}'**
  String journal_wrapUpExplainer(String ask);

  /// No description provided for @journal_wrapUpAskPhotosAndNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 more photo and one note to unlock it.} other{Add {count} more photos and one note to unlock it.}}'**
  String journal_wrapUpAskPhotosAndNote(int count);

  /// No description provided for @journal_wrapUpAskPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 more photo to unlock it.} other{Add {count} more photos to unlock it.}}'**
  String journal_wrapUpAskPhotos(int count);

  /// No description provided for @journal_wrapUpAskNote.
  ///
  /// In en, this message translates to:
  /// **'Write one note to unlock it.'**
  String get journal_wrapUpAskNote;

  /// The ask line when some photos are set to Don't show (#596, docs/film-refresh-rules.md): only photos in the film count toward the 15.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 more photo for the film ({hidden} set to Don\'t show).} other{Add {count} more photos for the film ({hidden} set to Don\'t show).}}'**
  String journal_wrapUpAskPhotosHidden(int count, int hidden);

  /// As journal_wrapUpAskPhotosHidden, when a note is missing too (#596).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 more photo and one note for the film ({hidden} set to Don\'t show).} other{Add {count} more photos and one note for the film ({hidden} set to Don\'t show).}}'**
  String journal_wrapUpAskPhotosAndNoteHidden(int count, int hidden);

  /// Under View wrap-up (#433): the film the memory's vibes chose. style is one of film_style*.
  ///
  /// In en, this message translates to:
  /// **'Film style: {style}'**
  String journal_filmStyle(String style);

  /// The party film's name (#363, #433).
  ///
  /// In en, this message translates to:
  /// **'Neon Night'**
  String get film_styleNeonNight;

  /// The romantic album film's name (#346, #433).
  ///
  /// In en, this message translates to:
  /// **'Golden Vows'**
  String get film_styleGoldenVows;

  /// The balloon film's name (#345, #433).
  ///
  /// In en, this message translates to:
  /// **'Sky Story'**
  String get film_styleSkyStory;

  /// The trail-journal film's name, for Hiking & camping memories (#494, #507).
  ///
  /// In en, this message translates to:
  /// **'Field Notes'**
  String get film_styleFieldNotes;

  /// The winter film's name, for memories with snow or in winter (#508).
  ///
  /// In en, this message translates to:
  /// **'First Snow'**
  String get film_styleFirstSnow;

  /// The warm-weather film's name, for summer and tropical memories (#551).
  ///
  /// In en, this message translates to:
  /// **'Sunkissed'**
  String get film_styleSunkissed;

  /// No description provided for @journal_wrapUpReqPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count} photos in this memory'**
  String journal_wrapUpReqPhotos(int count);

  /// No description provided for @journal_wrapUpReqNote.
  ///
  /// In en, this message translates to:
  /// **'At least one note written'**
  String get journal_wrapUpReqNote;

  /// No description provided for @journal_wordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String journal_wordCount(int count);

  /// Star award toast (spec copy table).
  ///
  /// In en, this message translates to:
  /// **'+1 ✦ · note saved'**
  String get toast_noteSaved;

  /// No description provided for @note_discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get note_discardTitle;

  /// No description provided for @note_deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this note?'**
  String get note_deleteTitle;

  /// No description provided for @note_deleteBody.
  ///
  /// In en, this message translates to:
  /// **'The note for this day will be removed. Its ✦1 star stays. This can\'t be undone.'**
  String get note_deleteBody;

  /// No description provided for @note_keepNote.
  ///
  /// In en, this message translates to:
  /// **'Keep note'**
  String get note_keepNote;

  /// No description provided for @note_keepWriting.
  ///
  /// In en, this message translates to:
  /// **'Keep writing'**
  String get note_keepWriting;

  /// No description provided for @note_discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get note_discard;

  /// No description provided for @note_bodyHint.
  ///
  /// In en, this message translates to:
  /// **'Keep going: type, or tap the mic and just talk.'**
  String get note_bodyHint;

  /// No description provided for @note_micOff.
  ///
  /// In en, this message translates to:
  /// **'Microphone is off. Turn it on in Settings, or just type.'**
  String get note_micOff;

  /// No description provided for @note_voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice isn\'t available right now only typing works.'**
  String get note_voiceUnavailable;

  /// Screen-reader label for the Aa button.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get note_typeSemantics;

  /// Screen-reader label for the mic.
  ///
  /// In en, this message translates to:
  /// **'Dictate'**
  String get note_dictateSemantics;

  /// Screen-reader label for the mic while listening.
  ///
  /// In en, this message translates to:
  /// **'Stop dictation'**
  String get note_stopDictationSemantics;

  /// No description provided for @dictation_tapToTalk.
  ///
  /// In en, this message translates to:
  /// **'Tap to talk'**
  String get dictation_tapToTalk;

  /// No description provided for @dictation_tapToStop.
  ///
  /// In en, this message translates to:
  /// **'Tap to stop'**
  String get dictation_tapToStop;

  /// Source picker sheet title.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get photo_addTitle;

  /// Details form title before saving.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get photo_detailsTitle;

  /// No description provided for @photo_captionLabel.
  ///
  /// In en, this message translates to:
  /// **'Caption (optional)'**
  String get photo_captionLabel;

  /// No description provided for @photo_captionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunset at the harbor'**
  String get photo_captionHint;

  /// No description provided for @photo_placeLabel.
  ///
  /// In en, this message translates to:
  /// **'Place (optional)'**
  String get photo_placeLabel;

  /// No description provided for @photo_placeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Old Town'**
  String get photo_placeHint;

  /// Star award toast.
  ///
  /// In en, this message translates to:
  /// **'+2 ✦ · photo logged'**
  String get toast_photoLogged;

  /// Star award toast after a batch upload.
  ///
  /// In en, this message translates to:
  /// **'+{points} ✦ · {count, plural, =1{1 photo logged} other{{count} photos logged}}'**
  String toast_photosLogged(int points, int count);

  /// No description provided for @photo_uploadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Uploading photos'**
  String get photo_uploadingTitle;

  /// No description provided for @photo_uploadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading {current} of {total}…'**
  String photo_uploadingProgress(int current, int total);

  /// No description provided for @photo_uploadComplete.
  ///
  /// In en, this message translates to:
  /// **'Upload complete'**
  String get photo_uploadComplete;

  /// No description provided for @photo_uploadSummary.
  ///
  /// In en, this message translates to:
  /// **'{success} uploaded, {failed} failed.'**
  String photo_uploadSummary(int success, int failed);

  /// No description provided for @photo_retryFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry failed ({count})'**
  String photo_retryFailed(int count);

  /// No description provided for @photo_locationTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag this photo with its location?'**
  String get photo_locationTitle;

  /// No description provided for @photo_locationBody.
  ///
  /// In en, this message translates to:
  /// **'{appName} can save where a photo was taken so it shows up in your journal and wrap-up. You can still add photos without this.'**
  String photo_locationBody(String appName);

  /// No description provided for @photo_notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get photo_notNow;

  /// No description provided for @photo_allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get photo_allow;

  /// Screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get photo_deleteSemantics;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expense_eyebrow;

  /// No description provided for @expense_compareLink.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get expense_compareLink;

  /// No description provided for @expense_searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search memories'**
  String get expense_searchHint;

  /// Sort toggle.
  ///
  /// In en, this message translates to:
  /// **'Latest first'**
  String get expense_sortLatest;

  /// Sort toggle.
  ///
  /// In en, this message translates to:
  /// **'Biggest spender'**
  String get expense_sortBiggest;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get expense_memoriesHeader;

  /// Mono counter, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{visible} of {total}'**
  String expense_visibleOf(int visible, int total);

  /// No description provided for @expense_noSearchMatch.
  ///
  /// In en, this message translates to:
  /// **'No memories match your search.'**
  String get expense_noSearchMatch;

  /// No description provided for @expense_loadThreeMore.
  ///
  /// In en, this message translates to:
  /// **'Load 3 more'**
  String get expense_loadThreeMore;

  /// No description provided for @expense_loadMoreRemaining.
  ///
  /// In en, this message translates to:
  /// **'Load more ({count} more)'**
  String expense_loadMoreRemaining(int count);

  /// No description provided for @expense_addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expense_addExpense;

  /// Label of the small "+ Expense" pill in the Expenses header (#486); the + is an icon.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense_addShort;

  /// No description provided for @expense_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet'**
  String get expense_emptyTitle;

  /// No description provided for @expense_emptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a memory first, then start tracking what you spend on it.'**
  String get expense_emptyBody;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get expense_byCategory;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'All expenses'**
  String get expense_allExpenses;

  /// No description provided for @expense_itemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String expense_itemCount(int count);

  /// Compact trip length on a summary row.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String expense_durationShort(int days);

  /// Mono label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get expense_totalSpent;

  /// Mono label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Per day avg'**
  String get expense_perDayAvg;

  /// Mono label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Biggest category'**
  String get expense_biggestCategory;

  /// No description provided for @expense_pickMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a memory above'**
  String get expense_pickMemoryTitle;

  /// No description provided for @expense_pickMemoryBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll see the total, where it went, and every expense as you logged it.'**
  String get expense_pickMemoryBody;

  /// No description provided for @expense_memoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get expense_memoryLabel;

  /// No description provided for @expense_memoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick which memory this belongs to.'**
  String get expense_memoryRequired;

  /// No description provided for @expense_descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get expense_descriptionLabel;

  /// No description provided for @expense_descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Sunset dinner'**
  String get expense_descriptionHint;

  /// No description provided for @expense_descriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'What was it?'**
  String get expense_descriptionRequired;

  /// No description provided for @expense_amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expense_amountLabel;

  /// No description provided for @expense_amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get expense_amountInvalid;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get expense_categoryHeader;

  /// Date picker eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Spent on'**
  String get expense_spentOn;

  /// No description provided for @expense_todayDate.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String expense_todayDate(String date);

  /// No description provided for @expense_saveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save expense'**
  String get expense_saveExpense;

  /// No description provided for @expense_catFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get expense_catFood;

  /// No description provided for @expense_catDrinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get expense_catDrinks;

  /// No description provided for @expense_catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get expense_catTransport;

  /// No description provided for @expense_catAccommodation.
  ///
  /// In en, this message translates to:
  /// **'Accommodation'**
  String get expense_catAccommodation;

  /// No description provided for @expense_catActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get expense_catActivities;

  /// No description provided for @expense_catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get expense_catShopping;

  /// No description provided for @expense_catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expense_catOther;

  /// No description provided for @expense_editExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expense_editExpense;

  /// No description provided for @expense_amountError.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above € 0'**
  String get expense_amountError;

  /// No description provided for @expense_descriptionPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'What was it? (optional)'**
  String get expense_descriptionPlaceholder;

  /// No description provided for @expense_descriptionSemantic.
  ///
  /// In en, this message translates to:
  /// **'Description, optional'**
  String get expense_descriptionSemantic;

  /// No description provided for @expense_dayGroup.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get expense_dayGroup;

  /// No description provided for @expense_keypadGroup.
  ///
  /// In en, this message translates to:
  /// **'Amount keypad'**
  String get expense_keypadGroup;

  /// No description provided for @expense_keyDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get expense_keyDecimal;

  /// No description provided for @expense_keyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete digit. Hold to clear'**
  String get expense_keyDelete;

  /// No description provided for @expense_clearAmount.
  ///
  /// In en, this message translates to:
  /// **'Clear amount'**
  String get expense_clearAmount;

  /// No description provided for @expense_memoryChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Memory: {name}. Change memory'**
  String expense_memoryChipLabel(String name);

  /// No description provided for @expense_switcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to which memory?'**
  String get expense_switcherTitle;

  /// No description provided for @expense_nowBadge.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get expense_nowBadge;

  /// No description provided for @expense_saveAndAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Save & add another'**
  String get expense_saveAndAddAnother;

  /// No description provided for @expense_saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get expense_saveChanges;

  /// No description provided for @expense_deleteExpenseSemantic.
  ///
  /// In en, this message translates to:
  /// **'Delete expense'**
  String get expense_deleteExpenseSemantic;

  /// No description provided for @expense_deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} · {amount}?'**
  String expense_deleteConfirm(String name, String amount);

  /// No description provided for @expense_keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get expense_keep;

  /// No description provided for @expense_discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this expense?'**
  String get expense_discardTitle;

  /// No description provided for @expense_discardKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get expense_discardKeep;

  /// No description provided for @expense_discardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get expense_discardConfirm;

  /// No description provided for @expense_addedToast.
  ///
  /// In en, this message translates to:
  /// **'✓ Added to {memory} · total {total}'**
  String expense_addedToast(String memory, String total);

  /// No description provided for @expense_changesSavedToast.
  ///
  /// In en, this message translates to:
  /// **'✓ Changes saved'**
  String get expense_changesSavedToast;

  /// No description provided for @expense_deletedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String expense_deletedToast(String name);

  /// No description provided for @expense_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get expense_undo;

  /// No description provided for @expense_noAmount.
  ///
  /// In en, this message translates to:
  /// **'No amount'**
  String get expense_noAmount;

  /// No description provided for @expense_savedAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Saved. {amount} added to {memory}'**
  String expense_savedAnnounce(String amount, String memory);

  /// No description provided for @expense_rowSemantic.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}, {amount}'**
  String expense_rowSemantic(String name, String amount);

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compare_eyebrow;

  /// No description provided for @compare_titleLead.
  ///
  /// In en, this message translates to:
  /// **'Which trip cost'**
  String get compare_titleLead;

  /// No description provided for @compare_titleEmphasis.
  ///
  /// In en, this message translates to:
  /// **'what, really?'**
  String get compare_titleEmphasis;

  /// No description provided for @compare_hintPickTwo.
  ///
  /// In en, this message translates to:
  /// **'Pick two memories to put their spending side by side.'**
  String get compare_hintPickTwo;

  /// No description provided for @compare_hintPickSecond.
  ///
  /// In en, this message translates to:
  /// **'Now pick a second one.'**
  String get compare_hintPickSecond;

  /// {a}/{b} are memory names (user content).
  ///
  /// In en, this message translates to:
  /// **'{a} vs {b} — tap either to swap it out.'**
  String compare_hintReady(String a, String b);

  /// No description provided for @compare_needTwo.
  ///
  /// In en, this message translates to:
  /// **'Create at least two memories to compare their spending.'**
  String get compare_needTwo;

  /// Screen reader label of the Compare page's Done button.
  ///
  /// In en, this message translates to:
  /// **'Done comparing'**
  String get compare_doneComparing;

  /// No description provided for @compare_pickTwo.
  ///
  /// In en, this message translates to:
  /// **'Pick two'**
  String get compare_pickTwo;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Financial comparison'**
  String get compare_tableHeader;

  /// No description provided for @compare_total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get compare_total;

  /// No description provided for @compare_perDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get compare_perDay;

  /// All names are memory names; amounts come pre-formatted.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b} cost about the same overall.'**
  String compare_verdictSame(String a, String b);

  /// No description provided for @compare_verdictSameButPerDay.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b} cost about the same overall, but {higher} ran {perDay}/day higher. {cheaper} was the cheaper trip per day.'**
  String compare_verdictSameButPerDay(
    String a,
    String b,
    String higher,
    String perDay,
    String cheaper,
  );

  /// No description provided for @compare_verdictMore.
  ///
  /// In en, this message translates to:
  /// **'{bigger} cost {total} more overall than {smaller}.'**
  String compare_verdictMore(String bigger, String total, String smaller);

  /// No description provided for @compare_verdictMoreAndPerDay.
  ///
  /// In en, this message translates to:
  /// **'{bigger} cost {total} more overall and ran {perDay}/day higher too. {cheaper} was the cheaper trip per day.'**
  String compare_verdictMoreAndPerDay(
    String bigger,
    String total,
    String perDay,
    String cheaper,
  );

  /// No description provided for @compare_verdictMoreButPerDay.
  ///
  /// In en, this message translates to:
  /// **'{bigger} cost {total} more overall, but {higher} ran {perDay}/day higher. {cheaper} was the cheaper trip per day.'**
  String compare_verdictMoreButPerDay(
    String bigger,
    String total,
    String higher,
    String perDay,
    String cheaper,
  );

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Bonus tasks'**
  String get bonus_eyebrow;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Next memory'**
  String get bonus_nextMemory;

  /// Headline line 1; line 2 is bonus_upcomingEmphasis in italic.
  ///
  /// In en, this message translates to:
  /// **'Your next tray opens'**
  String get bonus_upcomingLead;

  /// Italic headline line 2. weekday is mon…sun; date is the day and month, e.g. '21 October'.
  ///
  /// In en, this message translates to:
  /// **'{weekday, select, mon{Monday} tue{Tuesday} wed{Wednesday} thu{Thursday} fri{Friday} sat{Saturday} other{Sunday}}, {date}'**
  String bonus_upcomingEmphasis(String weekday, String date);

  /// days is 2 or more (1 uses bonus_upcomingBodyTomorrow); title is the memory's own name, unquoted.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{That\'s in 1 day, when {title} begins.} other{That\'s in {days} days, when {title} begins.}} Nothing to do before then.'**
  String bonus_upcomingBody(int days, String title);

  /// title is the memory's own name, unquoted.
  ///
  /// In en, this message translates to:
  /// **'That\'s tomorrow, when {title} begins. Nothing to do before then.'**
  String bonus_upcomingBodyTomorrow(String title);

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'What a tray looks like'**
  String get bonus_trayPreview;

  /// No description provided for @bonus_trayCaption.
  ///
  /// In en, this message translates to:
  /// **'Two small dares a day. Do one, both, or neither. They\'re never homework.'**
  String get bonus_trayCaption;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the way'**
  String get bonus_nothingEyebrow;

  /// Headline line 1.
  ///
  /// In en, this message translates to:
  /// **'Bonus tasks start'**
  String get bonus_nothingLead;

  /// Italic headline line 2 when the user already has stars.
  ///
  /// In en, this message translates to:
  /// **'with your next memory'**
  String get bonus_nothingEmphasisNext;

  /// Italic headline line 2 for a brand-new user.
  ///
  /// In en, this message translates to:
  /// **'with your first memory'**
  String get bonus_nothingEmphasisFirst;

  /// No description provided for @bonus_nothingBody.
  ///
  /// In en, this message translates to:
  /// **'Add one, even a rough one. Dares show up on its first day.'**
  String get bonus_nothingBody;

  /// No description provided for @bonus_brandNewBody.
  ///
  /// In en, this message translates to:
  /// **'A wedding, a weekend away, a birthday dinner. Anything you\'d want to keep.'**
  String get bonus_brandNewBody;

  /// No description provided for @bonus_createMemory.
  ///
  /// In en, this message translates to:
  /// **'Create a memory'**
  String get bonus_createMemory;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Your stars'**
  String get stars_yourStars;

  /// Follows the big star total.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{across 1 memory} other{across {count} memories}}'**
  String stars_acrossMemories(int count);

  /// No description provided for @stars_photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get stars_photos;

  /// No description provided for @stars_notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get stars_notes;

  /// No description provided for @stars_quests.
  ///
  /// In en, this message translates to:
  /// **'Quests'**
  String get stars_quests;

  /// No description provided for @stars_bonusTasks.
  ///
  /// In en, this message translates to:
  /// **'Bonus tasks'**
  String get stars_bonusTasks;

  /// Mono detail on the Bonus tasks row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dare} other{{count} dares}}'**
  String stars_bonusCount(int count);

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'By memory'**
  String get stars_byMemory;

  /// No description provided for @stars_allMemories.
  ///
  /// In en, this message translates to:
  /// **'All memories ›'**
  String get stars_allMemories;

  /// Title of the full stars-by-memory list.
  ///
  /// In en, this message translates to:
  /// **'All memories'**
  String get stars_allMemoriesTitle;

  /// Stars from memories that no longer exist.
  ///
  /// In en, this message translates to:
  /// **'Earlier memories'**
  String get stars_earlierMemories;

  /// Memory status in a mono meta line, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get stars_statusKept;

  /// Memory status in a mono meta line, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get stars_statusNow;

  /// Memory status in a mono meta line, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get stars_statusUpcoming;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'How stars collect'**
  String get stars_howCollect;

  /// No description provided for @stars_guideIntro.
  ///
  /// In en, this message translates to:
  /// **'Every star you earn shows up here, sorted by where it came from.'**
  String get stars_guideIntro;

  /// No description provided for @stars_guidePhoto.
  ///
  /// In en, this message translates to:
  /// **'A photo'**
  String get stars_guidePhoto;

  /// No description provided for @stars_guideNote.
  ///
  /// In en, this message translates to:
  /// **'A note'**
  String get stars_guideNote;

  /// No description provided for @stars_guideQuest.
  ///
  /// In en, this message translates to:
  /// **'A quest done'**
  String get stars_guideQuest;

  /// No description provided for @stars_guideBonus.
  ///
  /// In en, this message translates to:
  /// **'A bonus task'**
  String get stars_guideBonus;

  /// No description provided for @stars_footer.
  ///
  /// In en, this message translates to:
  /// **'Stars keep count of what you\'ve captured. They aren\'t points to spend, just a record of the memories you made.'**
  String get stars_footer;

  /// Star award toast (spec format).
  ///
  /// In en, this message translates to:
  /// **'+{points} ✦ · dare done'**
  String toast_dareDone(int points);

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'No rush · waits for you'**
  String get bonus_streakSaverHeader;

  /// Mono header / badge, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bonus_completed;

  /// Mono badge, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Completed · Day {day}'**
  String bonus_completedDay(int day);

  /// No description provided for @bonus_openCamera.
  ///
  /// In en, this message translates to:
  /// **'Open camera'**
  String get bonus_openCamera;

  /// No description provided for @bonus_maybeLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get bonus_maybeLater;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Unlocked · optional'**
  String get bonus_stretchUnlocked;

  /// No description provided for @bonus_bothDone.
  ///
  /// In en, this message translates to:
  /// **'Both done · ✦{stars} today'**
  String bonus_bothDone(int stars);

  /// No description provided for @bonus_newOnesTomorrow.
  ///
  /// In en, this message translates to:
  /// **'New ones tomorrow.'**
  String get bonus_newOnesTomorrow;

  /// No description provided for @notif_promptTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind you while a memory is happening?'**
  String get notif_promptTitle;

  /// No description provided for @notif_promptBody.
  ///
  /// In en, this message translates to:
  /// **'{appName} can nudge you in the morning and in the evening while a memory is happening, so no day slips by unlogged but never after 9 pm. Turn it off any time in Settings.'**
  String notif_promptBody(String appName);

  /// Local notification, ~9:00 on a middle day of a memory.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {name} ✦'**
  String notif_dayMorningTitle(int day, String name);

  /// No description provided for @notif_dayMorningBody.
  ///
  /// In en, this message translates to:
  /// **'Two little dares are waiting. One photo is enough to keep today.'**
  String get notif_dayMorningBody;

  /// Local notification, ~9:00 on a memory's last day.
  ///
  /// In en, this message translates to:
  /// **'Last day of {name} ✦'**
  String notif_lastDayMorningTitle(String name);

  /// No description provided for @notif_lastDayMorningBody.
  ///
  /// In en, this message translates to:
  /// **'Make it count since today\'s dares are the last ones.'**
  String get notif_lastDayMorningBody;

  /// Local notification, ~19:00 when something was logged today but a bonus task is still open.
  ///
  /// In en, this message translates to:
  /// **'Still time for a dare'**
  String get notif_eveningTitle;

  /// No description provided for @notif_eveningBody.
  ///
  /// In en, this message translates to:
  /// **'Today\'s bonus tasks are waiting.'**
  String get notif_eveningBody;

  /// Local notification, ~19:00 on a memory day with nothing logged.
  ///
  /// In en, this message translates to:
  /// **'Nothing from today yet'**
  String get notif_nothingLoggedTitle;

  /// No description provided for @notif_nothingLoggedBody.
  ///
  /// In en, this message translates to:
  /// **'One photo or a line about {name} — it takes ten seconds.'**
  String notif_nothingLoggedBody(String name);

  /// Local notification, ~18:00 on a memory's last day.
  ///
  /// In en, this message translates to:
  /// **'Bonus tasks end tonight'**
  String get notif_lastDayEveningTitle;

  /// No description provided for @notif_lastDayEveningBody.
  ///
  /// In en, this message translates to:
  /// **'Log the last day of {name} before it\'s gone.'**
  String notif_lastDayEveningBody(String name);

  /// Local notification, ~10:00 the day after a memory ends.
  ///
  /// In en, this message translates to:
  /// **'{name} has ended'**
  String notif_afterEndTitle(String name);

  /// No description provided for @notif_afterEndBody.
  ///
  /// In en, this message translates to:
  /// **'Add your last notes and keep it forever.'**
  String get notif_afterEndBody;

  /// Local notification on the morning a memory starts.
  ///
  /// In en, this message translates to:
  /// **'Your memory starts today ✦'**
  String get notif_arrivalTitle;

  /// No description provided for @notif_arrivalBody.
  ///
  /// In en, this message translates to:
  /// **'Log the first moment and see what\'s waiting.'**
  String get notif_arrivalBody;

  /// Android notification channel name, shown in system settings.
  ///
  /// In en, this message translates to:
  /// **'Memory reminders'**
  String get notif_channelName;

  /// No description provided for @notif_channelDescription.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening nudges while a memory is happening.'**
  String get notif_channelDescription;

  /// Mono eyebrow, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile_eyebrow;

  /// No description provided for @profile_defaultName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profile_defaultName;

  /// Mono line, uppercased in code; {date} is month + year.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String profile_joined(String date);

  /// No description provided for @profile_logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get profile_logOut;

  /// Mono header, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get profile_achievements;

  /// Locked achievement card progress line (#479), e.g. "9 OF 14 DAYS".
  ///
  /// In en, this message translates to:
  /// **'{target, plural, =1{{current} OF {target} MEMORY} other{{current} OF {target} MEMORIES}}'**
  String profile_achievementProgressMemories(int current, int target);

  /// Locked achievement card progress line (#479), e.g. "9 OF 14 DAYS".
  ///
  /// In en, this message translates to:
  /// **'{target, plural, =1{{current} OF {target} COUNTRY} other{{current} OF {target} COUNTRIES}}'**
  String profile_achievementProgressCountries(int current, int target);

  /// Locked achievement card progress line (#479), e.g. "9 OF 14 DAYS".
  ///
  /// In en, this message translates to:
  /// **'{target, plural, =1{{current} OF {target} DAY} other{{current} OF {target} DAYS}}'**
  String profile_achievementProgressDays(int current, int target);

  /// Locked achievement card progress line (#479), e.g. "9 OF 14 DAYS".
  ///
  /// In en, this message translates to:
  /// **'{target, plural, =1{{current} OF {target} STAR} other{{current} OF {target} STARS}}'**
  String profile_achievementProgressStars(int current, int target);

  /// Locked achievement card progress line (#479), e.g. "9 OF 14 DAYS".
  ///
  /// In en, this message translates to:
  /// **'{target, plural, =1{{current} OF {target} PHOTO} other{{current} OF {target} PHOTOS}}'**
  String profile_achievementProgressPhotos(int current, int target);

  /// No description provided for @profile_achievementsEarned.
  ///
  /// In en, this message translates to:
  /// **'{earned}/{total} earned'**
  String profile_achievementsEarned(int earned, int total);

  /// No description provided for @profile_updatePhoto.
  ///
  /// In en, this message translates to:
  /// **'Update your photo'**
  String get profile_updatePhoto;

  /// No description provided for @profile_editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit your profile'**
  String get profile_editTitle;

  /// No description provided for @profile_nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profile_nameLabel;

  /// No description provided for @profile_bioLabel.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profile_bioLabel;

  /// No description provided for @profile_bioHint.
  ///
  /// In en, this message translates to:
  /// **'A line about your travels'**
  String get profile_bioHint;

  /// Stat label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{memory} other{memories}}'**
  String profile_statMemories(int count);

  /// Stat label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{country} other{countries}}'**
  String profile_statCountries(int count);

  /// Stat label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day} other{days}}'**
  String profile_statDays(int count);

  /// Stat label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{star} other{stars}}'**
  String profile_statStars(int count);

  /// No description provided for @wrapUp_openJournal.
  ///
  /// In en, this message translates to:
  /// **'Open journal'**
  String get wrapUp_openJournal;

  /// No description provided for @wrapUp_keepForever.
  ///
  /// In en, this message translates to:
  /// **'Keep forever'**
  String get wrapUp_keepForever;

  /// Film HUD, draft film (#484): above Keep forever.
  ///
  /// In en, this message translates to:
  /// **'This film updates as you add photos and notes. Keep it when it looks right.'**
  String get wrapUp_draftHint;

  /// In the draft player's hint area, only when the memory used today's AI refreshes while changes wait (#596, docs/film-refresh-rules.md).
  ///
  /// In en, this message translates to:
  /// **'Your newest photos and notes will be fully worked into your film tomorrow.'**
  String get wrapUp_refreshCappedHint;

  /// No description provided for @wrapUp_keepConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep this film forever?'**
  String get wrapUp_keepConfirmTitle;

  /// No description provided for @wrapUp_keepConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Keeping makes this film final. You can still fix its title and remove photos later.'**
  String get wrapUp_keepConfirmBody;

  /// Keep-forever confirmation sheet (#484): the button that keeps the film.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get wrapUp_keepConfirm;

  /// No description provided for @wrapUp_notYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get wrapUp_notYet;

  /// Film HUD: tooltip/screen-reader label of the speaker button that silences the Sky Story film's music (#345).
  ///
  /// In en, this message translates to:
  /// **'Mute music'**
  String get wrapUp_mute;

  /// Film HUD: tooltip/screen-reader label of the speaker button while the film's music is muted (#345).
  ///
  /// In en, this message translates to:
  /// **'Play music'**
  String get wrapUp_unmute;

  /// Film HUD primary button on a kept memory: replaces the film with the Kept Memory page (#279).
  ///
  /// In en, this message translates to:
  /// **'Open memory'**
  String get wrapUp_openMemory;

  /// Film HUD primary button when the film was opened from the Kept Memory page (#279).
  ///
  /// In en, this message translates to:
  /// **'Back to memory'**
  String get wrapUp_backToMemory;

  /// Kept Memory hero meta segment (#279); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String keptMemory_noteCount(int count);

  /// No description provided for @keptMemory_playFilm.
  ///
  /// In en, this message translates to:
  /// **'Play the film'**
  String get keptMemory_playFilm;

  /// Kept Memory page button and photo viewer toggle: plays every photo automatically.
  ///
  /// In en, this message translates to:
  /// **'Slideshow'**
  String get keptMemory_slideshow;

  /// Photo viewer toggle while the slideshow plays.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get keptMemory_pause;

  /// Day chapter header, followed by · and the date; shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String keptMemory_day(int day);

  /// No description provided for @keptMemory_plan.
  ///
  /// In en, this message translates to:
  /// **'The plan'**
  String get keptMemory_plan;

  /// Plan card header count; shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String keptMemory_planDone(int done, int total);

  /// Short day label at the end of a plan row (D2 = day 2).
  ///
  /// In en, this message translates to:
  /// **'D{day}'**
  String keptMemory_planDay(int day);

  /// Kept Memory page footer; shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Kept forever · since {date}'**
  String keptMemory_since(String date);

  /// Semantics label for the hero's ⋯ button.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get keptMemory_more;

  /// Photo viewer top bar; shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Day {day} · {position} / {total}'**
  String keptMemory_viewerPosition(int day, int position, int total);

  /// Photo viewer pill on a photo that completed a bonus task. {prompt} is the task's title.
  ///
  /// In en, this message translates to:
  /// **'Dare · {prompt} · ✦{stars}'**
  String keptMemory_bonusTag(String prompt, int stars);

  /// Film footnote label under a number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{photograph} other{photographs}}'**
  String wrapUp_photographs(int count);

  /// Film footnote label under a number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{bonus task} other{bonus tasks}}'**
  String wrapUp_bonusTasks(int count);

  /// Film footnote label under a number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{star} other{stars}}'**
  String wrapUp_stars(int count);

  /// No description provided for @wrapUp_footnoteClosing.
  ///
  /// In en, this message translates to:
  /// **'None of which is the reason you\'ll remember it.'**
  String get wrapUp_footnoteClosing;

  /// The film-building screen's headline (#618).
  ///
  /// In en, this message translates to:
  /// **'Making your film'**
  String get filmBuild_headline;

  /// Building screen: small line 1 of 5, rotates every 4 s (#618).
  ///
  /// In en, this message translates to:
  /// **'Gathering your photos'**
  String get filmBuild_linePhotos;

  /// Building screen: small line 2 of 5 (#618).
  ///
  /// In en, this message translates to:
  /// **'Reading your notes'**
  String get filmBuild_lineNotes;

  /// Building screen: small line 3 of 5 (#618).
  ///
  /// In en, this message translates to:
  /// **'Choosing the best moments'**
  String get filmBuild_lineMoments;

  /// Building screen: small line 4 of 5 (#618).
  ///
  /// In en, this message translates to:
  /// **'Setting the scenes'**
  String get filmBuild_lineScenes;

  /// Building screen: small line 5 of 5 (#618).
  ///
  /// In en, this message translates to:
  /// **'Adding the music'**
  String get filmBuild_lineMusic;

  /// Building screen: the server has answered and the phone is composing the film (#618).
  ///
  /// In en, this message translates to:
  /// **'Almost ready'**
  String get filmBuild_lineAlmost;

  /// Building screen: after 45 s, fixed (#618).
  ///
  /// In en, this message translates to:
  /// **'Taking a little longer than usual'**
  String get filmBuild_lineLong;

  /// Building screen: the build failed (#618).
  ///
  /// In en, this message translates to:
  /// **'We couldn’t make your film'**
  String get filmBuild_failHeadline;

  /// Building screen: the build failed because the phone is offline; not shown for other failures (#618).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get filmBuild_failLine;

  /// Building screen: restarts the build (#618).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filmBuild_tryAgain;

  /// Screen-reader label of the building screen's × (#618); the build keeps going.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get filmBuild_close;

  /// Mono header on You, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_header;

  /// No description provided for @settings_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language;

  /// No description provided for @settings_memoryReminders.
  ///
  /// In en, this message translates to:
  /// **'Memory reminders'**
  String get settings_memoryReminders;

  /// No description provided for @settings_memoryRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening while a memory is happening'**
  String get settings_memoryRemindersSubtitle;

  /// No description provided for @settings_reduceFlashing.
  ///
  /// In en, this message translates to:
  /// **'Reduce flashing'**
  String get settings_reduceFlashing;

  /// No description provided for @settings_reduceFlashingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Softer flashes in party films'**
  String get settings_reduceFlashingSubtitle;

  /// No description provided for @settings_reduceFlashingByPhone.
  ///
  /// In en, this message translates to:
  /// **'On while your phone reduces motion'**
  String get settings_reduceFlashingByPhone;

  /// No description provided for @language_systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get language_systemDefault;

  /// No description provided for @language_sheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes apply right away.'**
  String get language_sheetSubtitle;

  /// No description provided for @language_footer.
  ///
  /// In en, this message translates to:
  /// **'Only the app\'s labels change. Your notes, titles and captions stay exactly as you wrote them.'**
  String get language_footer;

  /// Toast after switching, shown in the NEW language; {name} is language_selfName.
  ///
  /// In en, this message translates to:
  /// **'Language: {name}'**
  String language_toast(String name);

  /// This language's own name as used mid-sentence (lowercase in ru/et).
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get language_selfName;

  /// A language's name in the UI language, under its native name in the sheet.
  ///
  /// In en, this message translates to:
  /// **'{lang, select, en{English} ru{Russian} et{Estonian} other{English}}'**
  String language_name(String lang);

  /// Subtitle under System default. platform: ios | android | other.
  ///
  /// In en, this message translates to:
  /// **'{platform, select, ios{Follows your iPhone} android{Follows your Android} other{Follows your device}} — {lang, select, en{English} ru{Russian} et{Estonian} other{English}} right now'**
  String language_systemFollows(String platform, String lang);

  /// Dictation language sheet title (spec copy table).
  ///
  /// In en, this message translates to:
  /// **'Speak in…'**
  String get dictation_title;

  /// {lang} is the current UI language code.
  ///
  /// In en, this message translates to:
  /// **'Only changes dictation. The app stays in {lang, select, en{English} ru{Russian} et{Estonian} other{English}}.'**
  String dictation_sheetSubtitle(String lang);

  /// Disabled row in the sheet. platform: ios | android | other.
  ///
  /// In en, this message translates to:
  /// **'{lang, select, en{English} ru{Russian} et{Estonian} other{English}} · not available for speech on this {platform, select, ios{iPhone} android{phone} other{device}}. You can still type in {lang, select, en{English} ru{Russian} et{Estonian} other{English}}.'**
  String dictation_unavailableRow(String lang, String platform);

  /// Sheet footer (spec copy table).
  ///
  /// In en, this message translates to:
  /// **'We\'ll remember this for your next note.'**
  String get dictation_remember;

  /// Label under the disabled mic (spec copy table).
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get dictation_notAvailable;

  /// Inline warning above the dock; followed by dictation_chooseAnother as a link.
  ///
  /// In en, this message translates to:
  /// **'{lang, select, en{English} ru{Russian} et{Estonian} other{English}} speech recognition isn\'t available on this {platform, select, ios{iPhone} android{phone} other{device}}.'**
  String dictation_unavailableWarning(String lang, String platform);

  /// No description provided for @dictation_chooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another language'**
  String get dictation_chooseAnother;

  /// Screen-reader label for the dock chip.
  ///
  /// In en, this message translates to:
  /// **'Dictation language: {name}'**
  String dictation_languageSemantics(String name);

  /// Body placeholder when the dictation language isn't available (design 2d).
  ///
  /// In en, this message translates to:
  /// **'Keep typing — or pick another language and speak.'**
  String get note_bodyHintUnavailable;

  /// Mono status line, uppercased in code; {code} is the 2-letter dictation language.
  ///
  /// In en, this message translates to:
  /// **'Listening · {code} · {time}'**
  String note_listeningIn(String code, String time);

  /// Compact word count under the dock chip (design 2a). @maxLength 6
  ///
  /// In en, this message translates to:
  /// **'{count} W'**
  String note_wordCountShort(int count);

  /// Seeded bonus task title (DB code worst_photo_of_day).
  ///
  /// In en, this message translates to:
  /// **'The worst photo of the day'**
  String get content_bonus_worst_photo_of_day_title;

  /// Seeded bonus task detail (DB code worst_photo_of_day).
  ///
  /// In en, this message translates to:
  /// **'Not your best angle. Not your best moment. That\'s the point.'**
  String get content_bonus_worst_photo_of_day_detail;

  /// Seeded bonus task title (DB code something_free).
  ///
  /// In en, this message translates to:
  /// **'Find something free'**
  String get content_bonus_something_free_title;

  /// Seeded bonus task detail (DB code something_free).
  ///
  /// In en, this message translates to:
  /// **'A view, a smile, a street performance: snap whatever cost you nothing today.'**
  String get content_bonus_something_free_detail;

  /// Seeded bonus task title (DB code local_snack).
  ///
  /// In en, this message translates to:
  /// **'Try a snack you can\'t get at home'**
  String get content_bonus_local_snack_title;

  /// Seeded bonus task detail (DB code local_snack).
  ///
  /// In en, this message translates to:
  /// **'Bonus points if you can\'t pronounce it.'**
  String get content_bonus_local_snack_detail;

  /// Seeded bonus task title (DB code menu_mystery).
  ///
  /// In en, this message translates to:
  /// **'Order something you can\'t translate'**
  String get content_bonus_menu_mystery_title;

  /// Seeded bonus task detail (DB code menu_mystery).
  ///
  /// In en, this message translates to:
  /// **'Point at the menu and commit.'**
  String get content_bonus_menu_mystery_detail;

  /// Seeded bonus task title (DB code stranger_kindness).
  ///
  /// In en, this message translates to:
  /// **'Capture a small kindness from a stranger'**
  String get content_bonus_stranger_kindness_title;

  /// Seeded bonus task detail (DB code stranger_kindness).
  ///
  /// In en, this message translates to:
  /// **'A wave, a smile, directions when you were lost.'**
  String get content_bonus_stranger_kindness_detail;

  /// Seeded bonus task title (DB code overheard).
  ///
  /// In en, this message translates to:
  /// **'Photograph what you\'re listening to'**
  String get content_bonus_overheard_title;

  /// Seeded bonus task detail (DB code overheard).
  ///
  /// In en, this message translates to:
  /// **'Street music, a language you don\'t speak, the sound of somewhere new.'**
  String get content_bonus_overheard_detail;

  /// Seeded bonus task title (DB code souvenir_hunt).
  ///
  /// In en, this message translates to:
  /// **'Photograph the tackiest souvenir you can find'**
  String get content_bonus_souvenir_hunt_title;

  /// Seeded bonus task detail (DB code souvenir_hunt).
  ///
  /// In en, this message translates to:
  /// **'You don\'t have to buy it. Just admire it.'**
  String get content_bonus_souvenir_hunt_detail;

  /// Seeded bonus task title (DB code sky_moment).
  ///
  /// In en, this message translates to:
  /// **'Catch the sky doing something'**
  String get content_bonus_sky_moment_title;

  /// Seeded bonus task detail (DB code sky_moment).
  ///
  /// In en, this message translates to:
  /// **'Sunset, storm clouds, an unreasonable number of stars.'**
  String get content_bonus_sky_moment_detail;

  /// Seeded bonus task title (DB code local_transport).
  ///
  /// In en, this message translates to:
  /// **'Document how you got around today'**
  String get content_bonus_local_transport_title;

  /// Seeded bonus task detail (DB code local_transport).
  ///
  /// In en, this message translates to:
  /// **'Bus, bike, boat, blistered feet — all valid.'**
  String get content_bonus_local_transport_detail;

  /// Seeded bonus task title (DB code unexpected_detour).
  ///
  /// In en, this message translates to:
  /// **'Snap a detour you didn\'t plan'**
  String get content_bonus_unexpected_detour_title;

  /// Seeded bonus task detail (DB code unexpected_detour).
  ///
  /// In en, this message translates to:
  /// **'The wrong turn that turned out fine.'**
  String get content_bonus_unexpected_detour_detail;

  /// Seeded bonus task title (DB code color_hunt).
  ///
  /// In en, this message translates to:
  /// **'Find the most colorful thing around you'**
  String get content_bonus_color_hunt_title;

  /// Seeded bonus task detail (DB code color_hunt).
  ///
  /// In en, this message translates to:
  /// **'A wall, a market stall, someone\'s questionable fashion choice.'**
  String get content_bonus_color_hunt_detail;

  /// Seeded bonus task title (DB code closeup_texture).
  ///
  /// In en, this message translates to:
  /// **'Get up close on a texture'**
  String get content_bonus_closeup_texture_title;

  /// Seeded bonus task detail (DB code closeup_texture).
  ///
  /// In en, this message translates to:
  /// **'Cobblestones, tree bark, the weird pattern on your hotel bedspread.'**
  String get content_bonus_closeup_texture_detail;

  /// Seeded bonus task title (DB code reflection_shot).
  ///
  /// In en, this message translates to:
  /// **'Catch a reflection'**
  String get content_bonus_reflection_shot_title;

  /// Seeded bonus task detail (DB code reflection_shot).
  ///
  /// In en, this message translates to:
  /// **'Water, glass, a suspiciously shiny spoon.'**
  String get content_bonus_reflection_shot_detail;

  /// Seeded bonus task title (DB code halfway_selfie).
  ///
  /// In en, this message translates to:
  /// **'Take a halfway-there selfie'**
  String get content_bonus_halfway_selfie_title;

  /// Seeded bonus task detail (DB code halfway_selfie).
  ///
  /// In en, this message translates to:
  /// **'Tired eyes optional. Big smile mandatory.'**
  String get content_bonus_halfway_selfie_detail;

  /// Seeded bonus task title (DB code local_hangout).
  ///
  /// In en, this message translates to:
  /// **'Photograph where the locals actually hang out'**
  String get content_bonus_local_hangout_title;

  /// Seeded bonus task detail (DB code local_hangout).
  ///
  /// In en, this message translates to:
  /// **'Not the postcard spot but the real one.'**
  String get content_bonus_local_hangout_detail;

  /// Seeded bonus task title (DB code comfort_food).
  ///
  /// In en, this message translates to:
  /// **'Snap the meal that felt like home'**
  String get content_bonus_comfort_food_title;

  /// Seeded bonus task detail (DB code comfort_food).
  ///
  /// In en, this message translates to:
  /// **'Even a thousand miles from it.'**
  String get content_bonus_comfort_food_detail;

  /// Seeded bonus task title (DB code new_skill).
  ///
  /// In en, this message translates to:
  /// **'Try something you\'ve never done before'**
  String get content_bonus_new_skill_title;

  /// Seeded bonus task detail (DB code new_skill).
  ///
  /// In en, this message translates to:
  /// **'A dance move, a dish, a language you\'re butchering on purpose.'**
  String get content_bonus_new_skill_detail;

  /// Seeded bonus task title (DB code market_haul).
  ///
  /// In en, this message translates to:
  /// **'Document a market or shop visit'**
  String get content_bonus_market_haul_title;

  /// Seeded bonus task detail (DB code market_haul).
  ///
  /// In en, this message translates to:
  /// **'What did you almost buy and talk yourself out of?'**
  String get content_bonus_market_haul_detail;

  /// Seeded bonus task title (DB code quiet_moment).
  ///
  /// In en, this message translates to:
  /// **'Capture a quiet moment mid-trip'**
  String get content_bonus_quiet_moment_title;

  /// Seeded bonus task detail (DB code quiet_moment).
  ///
  /// In en, this message translates to:
  /// **'Not everything has to be a highlight reel.'**
  String get content_bonus_quiet_moment_detail;

  /// Seeded bonus task title (DB code view_from_bed).
  ///
  /// In en, this message translates to:
  /// **'Photograph the view from where you\'re staying'**
  String get content_bonus_view_from_bed_title;

  /// Seeded bonus task detail (DB code view_from_bed).
  ///
  /// In en, this message translates to:
  /// **'Balcony, window, or just a very honest ceiling.'**
  String get content_bonus_view_from_bed_detail;

  /// Seeded bonus task title (DB code unplanned_friend).
  ///
  /// In en, this message translates to:
  /// **'Snap someone you met along the way'**
  String get content_bonus_unplanned_friend_title;

  /// Seeded bonus task detail (DB code unplanned_friend).
  ///
  /// In en, this message translates to:
  /// **'A new friend, a fellow traveler, a very opinionated local cat.'**
  String get content_bonus_unplanned_friend_detail;

  /// Seeded bonus task title (DB code touchdown).
  ///
  /// In en, this message translates to:
  /// **'Mark the moment you arrived'**
  String get content_bonus_touchdown_title;

  /// Seeded bonus task detail (DB code touchdown).
  ///
  /// In en, this message translates to:
  /// **'Airport sign, train platform, that first breath of new air.'**
  String get content_bonus_touchdown_detail;

  /// Seeded bonus task title (DB code first_impression).
  ///
  /// In en, this message translates to:
  /// **'Snap your very first impression'**
  String get content_bonus_first_impression_title;

  /// Seeded bonus task detail (DB code first_impression).
  ///
  /// In en, this message translates to:
  /// **'The view, the smell, the chaos just capture it before it becomes normal.'**
  String get content_bonus_first_impression_detail;

  /// Seeded bonus task title (DB code unpacking_ritual).
  ///
  /// In en, this message translates to:
  /// **'Photograph your unpacking ritual'**
  String get content_bonus_unpacking_ritual_title;

  /// Seeded bonus task detail (DB code unpacking_ritual).
  ///
  /// In en, this message translates to:
  /// **'However messy. However fast.'**
  String get content_bonus_unpacking_ritual_detail;

  /// Seeded bonus task title (DB code last_look).
  ///
  /// In en, this message translates to:
  /// **'Take one last look before you go'**
  String get content_bonus_last_look_title;

  /// Seeded bonus task detail (DB code last_look).
  ///
  /// In en, this message translates to:
  /// **'The view, the room, the spot you\'ll miss most.'**
  String get content_bonus_last_look_detail;

  /// Seeded bonus task title (DB code farewell_meal).
  ///
  /// In en, this message translates to:
  /// **'Capture your final meal here'**
  String get content_bonus_farewell_meal_title;

  /// Seeded bonus task detail (DB code farewell_meal).
  ///
  /// In en, this message translates to:
  /// **'Make it count or make it whatever\'s left in the fridge.'**
  String get content_bonus_farewell_meal_detail;

  /// Seeded bonus task title (DB code souvenir_final).
  ///
  /// In en, this message translates to:
  /// **'Photograph what you\'re bringing home'**
  String get content_bonus_souvenir_final_title;

  /// Seeded bonus task detail (DB code souvenir_final).
  ///
  /// In en, this message translates to:
  /// **'Physical or otherwise.'**
  String get content_bonus_souvenir_final_detail;

  /// Seeded bonus task title (DB code snap_anything).
  ///
  /// In en, this message translates to:
  /// **'Snap anything at all'**
  String get content_bonus_snap_anything_title;

  /// Seeded bonus task detail (DB code snap_anything).
  ///
  /// In en, this message translates to:
  /// **'Seriously. Anything. This one\'s just to get you started.'**
  String get content_bonus_snap_anything_detail;

  /// Seeded bonus task title (DB code snap_suitecase).
  ///
  /// In en, this message translates to:
  /// **'Snap your packing process'**
  String get content_bonus_snap_suitecase_title;

  /// Seeded bonus task detail (DB code snap_suitecase).
  ///
  /// In en, this message translates to:
  /// **'Document the chaos of getting ready for your trip.'**
  String get content_bonus_snap_suitecase_detail;

  /// Seeded bonus task title (DB code stranger_portrait).
  ///
  /// In en, this message translates to:
  /// **'Ask a stranger if you can take their photo'**
  String get content_bonus_stranger_portrait_title;

  /// Seeded bonus task detail (DB code stranger_portrait).
  ///
  /// In en, this message translates to:
  /// **'Bonus vulnerability points. They\'ll probably say yes.'**
  String get content_bonus_stranger_portrait_detail;

  /// Seeded bonus task title (DB code no_phone_hour).
  ///
  /// In en, this message translates to:
  /// **'Go an hour without checking your phone, then tell us what you noticed'**
  String get content_bonus_no_phone_hour_title;

  /// Seeded bonus task detail (DB code no_phone_hour).
  ///
  /// In en, this message translates to:
  /// **'Write it, don\'t just remember it.'**
  String get content_bonus_no_phone_hour_detail;

  /// Seeded bonus task title (DB code try_the_dare).
  ///
  /// In en, this message translates to:
  /// **'Do the thing you keep talking yourself out of'**
  String get content_bonus_try_the_dare_title;

  /// Seeded bonus task detail (DB code try_the_dare).
  ///
  /// In en, this message translates to:
  /// **'You know the one.'**
  String get content_bonus_try_the_dare_detail;

  /// Seeded bonus task title (DB code milestone_week_one).
  ///
  /// In en, this message translates to:
  /// **'One week in. How has this trip changed you already?'**
  String get content_bonus_milestone_week_one_title;

  /// Seeded bonus task detail (DB code milestone_week_one).
  ///
  /// In en, this message translates to:
  /// **'A photo and a moment of honesty.'**
  String get content_bonus_milestone_week_one_detail;

  /// Seeded bonus task title (DB code milestone_two_weeks).
  ///
  /// In en, this message translates to:
  /// **'Two weeks deep. What do you know now that you didn\'t at the start?'**
  String get content_bonus_milestone_two_weeks_title;

  /// Seeded bonus task detail (DB code milestone_two_weeks).
  ///
  /// In en, this message translates to:
  /// **'Capture the moment it clicked.'**
  String get content_bonus_milestone_two_weeks_detail;

  /// Seeded bonus task title (DB code milestone_three_weeks).
  ///
  /// In en, this message translates to:
  /// **'Three weeks out. What will you miss most when this ends?'**
  String get content_bonus_milestone_three_weeks_title;

  /// Seeded bonus task detail (DB code milestone_three_weeks).
  ///
  /// In en, this message translates to:
  /// **'Say it before you have to.'**
  String get content_bonus_milestone_three_weeks_detail;

  /// Seeded bonus task title (DB code streak_saver_checkin).
  ///
  /// In en, this message translates to:
  /// **'Just check in'**
  String get content_bonus_streak_saver_checkin_title;

  /// Seeded bonus task detail (DB code streak_saver_checkin).
  ///
  /// In en, this message translates to:
  /// **'No pressure, no theme just one photo of wherever you are right now.'**
  String get content_bonus_streak_saver_checkin_detail;

  /// Achievement title (DB code first_adventure).
  ///
  /// In en, this message translates to:
  /// **'First Adventure'**
  String get content_achievement_first_adventure_title;

  /// Achievement description (DB code first_adventure).
  ///
  /// In en, this message translates to:
  /// **'Log your first memory.'**
  String get content_achievement_first_adventure_description;

  /// Achievement title (DB code globetrotter).
  ///
  /// In en, this message translates to:
  /// **'World Wanderer'**
  String get content_achievement_globetrotter_title;

  /// Achievement description (DB code globetrotter).
  ///
  /// In en, this message translates to:
  /// **'Visit 10 countries.'**
  String get content_achievement_globetrotter_description;

  /// Achievement title (DB code century).
  ///
  /// In en, this message translates to:
  /// **'100 Days Deep'**
  String get content_achievement_century_title;

  /// Achievement description (DB code century).
  ///
  /// In en, this message translates to:
  /// **'Capture 100 days of travel.'**
  String get content_achievement_century_description;

  /// Achievement title (DB code star_collector).
  ///
  /// In en, this message translates to:
  /// **'Star Collector'**
  String get content_achievement_star_collector_title;

  /// Achievement description (DB code star_collector).
  ///
  /// In en, this message translates to:
  /// **'Earn 250 stars.'**
  String get content_achievement_star_collector_description;

  /// Achievement title (DB code shutterbug).
  ///
  /// In en, this message translates to:
  /// **'Say Cheese'**
  String get content_achievement_shutterbug_title;

  /// Achievement description (DB code shutterbug).
  ///
  /// In en, this message translates to:
  /// **'Add 50 photos to your memories.'**
  String get content_achievement_shutterbug_description;

  /// Achievement title (DB code storyteller).
  ///
  /// In en, this message translates to:
  /// **'Storyteller'**
  String get content_achievement_storyteller_title;

  /// Achievement description (DB code storyteller).
  ///
  /// In en, this message translates to:
  /// **'Write notes on 20 days.'**
  String get content_achievement_storyteller_description;

  /// Achievement title (DB code jetsetter).
  ///
  /// In en, this message translates to:
  /// **'Wanderlust Certified'**
  String get content_achievement_jetsetter_title;

  /// Achievement description (DB code jetsetter).
  ///
  /// In en, this message translates to:
  /// **'Log 5 memories.'**
  String get content_achievement_jetsetter_description;

  /// Achievement title (DB code legend).
  ///
  /// In en, this message translates to:
  /// **'Legend'**
  String get content_achievement_legend_title;

  /// Achievement description (DB code legend).
  ///
  /// In en, this message translates to:
  /// **'Earn 1000 stars.'**
  String get content_achievement_legend_description;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get content_checklist_passport;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Visa documents'**
  String get content_checklist_visa_documents;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Travel insurance'**
  String get content_checklist_travel_insurance;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Boarding passes / tickets'**
  String get content_checklist_boarding_passes_tickets;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'ID card'**
  String get content_checklist_id_card;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Local currency cash'**
  String get content_checklist_local_currency_cash;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Credit / debit cards'**
  String get content_checklist_credit_debit_cards;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Phone charger'**
  String get content_checklist_phone_charger;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Underwear'**
  String get content_checklist_underwear;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Comfortable walking shoes'**
  String get content_checklist_comfortable_walking_shoes;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'T-shirts'**
  String get content_checklist_t_shirts;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Jacket'**
  String get content_checklist_jacket;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Swimsuit'**
  String get content_checklist_swimsuit;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Sleepwear'**
  String get content_checklist_sleepwear;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Sunglasses'**
  String get content_checklist_sunglasses;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Toothbrush & toothpaste'**
  String get content_checklist_toothbrush_toothpaste;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Prescription medications'**
  String get content_checklist_prescription_medications;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'First aid kit'**
  String get content_checklist_first_aid_kit;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Sunscreen'**
  String get content_checklist_sunscreen;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Deodorant'**
  String get content_checklist_deodorant;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Hand sanitizer'**
  String get content_checklist_hand_sanitizer;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Shampoo & conditioner'**
  String get content_checklist_shampoo_conditioner;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Contact lenses or glasses'**
  String get content_checklist_contact_lenses_or_glasses;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get content_checklist_phone;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Charging cables'**
  String get content_checklist_charging_cables;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Power adapter'**
  String get content_checklist_power_adapter;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Portable battery pack'**
  String get content_checklist_portable_battery_pack;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Headphones'**
  String get content_checklist_headphones;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get content_checklist_camera;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'SIM card or eSIM'**
  String get content_checklist_sim_card_or_esim;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Travel pillow'**
  String get content_checklist_travel_pillow;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Reusable water bottle'**
  String get content_checklist_reusable_water_bottle;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Snacks'**
  String get content_checklist_snacks;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Packing cubes'**
  String get content_checklist_packing_cubes;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Earplugs & eye mask'**
  String get content_checklist_earplugs_eye_mask;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Travel journal'**
  String get content_checklist_travel_journal;

  /// Checklist suggestion, written into a new checklist in the UI language.
  ///
  /// In en, this message translates to:
  /// **'Umbrella'**
  String get content_checklist_umbrella;

  /// Eyebrow over the photo viewer's film-pick panel (#294); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'In the film'**
  String get film_inTheFilm;

  /// Film choice segment: the film may use this photo (#577).
  ///
  /// In en, this message translates to:
  /// **'Show in the film'**
  String get film_choiceShow;

  /// Film choice segment: the photo never appears in the film (#577).
  ///
  /// In en, this message translates to:
  /// **'Don\'t show'**
  String get film_choiceHide;

  /// Helper line under the film choice while Don't show is selected (#577).
  ///
  /// In en, this message translates to:
  /// **'This photo stays in your journal, just not in the film.'**
  String get film_choiceHiddenHint;

  /// Photo view (#577): the Close button's label.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get photoView_close;

  /// Photo view (#577): the ‹ button's label.
  ///
  /// In en, this message translates to:
  /// **'Previous photo'**
  String get photoView_previous;

  /// Photo view (#577): the › button's label.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get photoView_next;

  /// Photo view (#577): the count's spoken label.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {total}'**
  String photoView_position(int index, int total);

  /// Photo view (#577): the time row's spoken label. period is Morning, Afternoon…
  ///
  /// In en, this message translates to:
  /// **'Photo time, {time}, {period}. Change time'**
  String photoView_timeLabel(String time, String period);

  /// Photo view (#577): the film choice's group label.
  ///
  /// In en, this message translates to:
  /// **'Wrap-up film'**
  String get photoView_filmGroup;

  /// Photo view (#577): the empty note card.
  ///
  /// In en, this message translates to:
  /// **'Add a note about this moment…'**
  String get photoView_notePlaceholder;

  /// Photo view (#577): the filled note card's link (shown with a ✎).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get photoView_noteEdit;

  /// Photo view (#577): the note editor's title; shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get photoView_noteTitle;

  /// Photo view (#577): the note counter over the limit.
  ///
  /// In en, this message translates to:
  /// **'Too long · {count} / {max}'**
  String photoView_noteTooLong(int count, int max);

  /// Photo view (#577): shown under the note editor when saving failed, before Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save'**
  String get photoView_noteSaveFailed;

  /// Photo view (#577): the delete sheet's body.
  ///
  /// In en, this message translates to:
  /// **'It\'s removed from Day {day} and from the film. You can\'t undo this.'**
  String photoView_deleteBody(int day);

  /// Photo view (#577): the delete sheet's body when the photo has a note.
  ///
  /// In en, this message translates to:
  /// **'It\'s removed from Day {day} and from the film, with its note. You can\'t undo this.'**
  String photoView_deleteBodyWithNote(int day);

  /// Photo view (#577): the delete sheet's cancel button.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get photoView_keepIt;

  /// Chip on a kept film after its photos or picks changed; tapping rebuilds it (#294).
  ///
  /// In en, this message translates to:
  /// **'Photos changed · Rebuild film'**
  String get film_outOfDate;

  /// Sky Story film: small eyebrow over the memory's title on the opening page (#345); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'A memory story'**
  String get skyStory_eyebrowStory;

  /// Sky Story film: a page's eyebrow, the day of the memory (#345); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String skyStory_day(int day);

  /// Sky Story film: a page of a day split into parts, before 12:00, after its day in the eyebrow and fallback headline ('Day 1 · morning') (#561); shown uppercase in the eyebrow.
  ///
  /// In en, this message translates to:
  /// **'morning'**
  String get skyStory_partMorning;

  /// Sky Story film: a page of a day split into parts, 12:00–17:00 ('Day 1 · afternoon') (#561).
  ///
  /// In en, this message translates to:
  /// **'afternoon'**
  String get skyStory_partAfternoon;

  /// Sky Story film: a page of a day split into parts, from 17:00 ('Day 1 · evening') (#561).
  ///
  /// In en, this message translates to:
  /// **'evening'**
  String get skyStory_partEvening;

  /// Golden Vows film: the heading of the packing card, in script (#346).
  ///
  /// In en, this message translates to:
  /// **'Before the big day'**
  String get goldenVows_packedHeading;

  /// Golden Vows film: the packing card's subhead (#346); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'What we packed · {packed} of {total}'**
  String goldenVows_packedCount(int packed, int total);

  /// Golden Vows film: the packing card's subhead when it lists the memory's planned quests instead of checked checklist items (#346); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'What we planned'**
  String get goldenVows_plannedHeading;

  /// Golden Vows film: the title of the album's last page, where every photo forms a heart (#346).
  ///
  /// In en, this message translates to:
  /// **'Every moment'**
  String get goldenVows_heartTitle;

  /// Golden Vows film: how many photos the heart page holds (#346); shown uppercase, joined to goldenVows_days with ' · '.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 moment} other{{count} moments}}'**
  String goldenVows_moments(int count);

  /// Golden Vows film: how many days the memory spans, on the heart page (#346); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One day} other{{count} days}}'**
  String goldenVows_days(int count);

  /// Golden Vows film: the line under the balloon as the photo heart lifts off (#346), when the memory gives none of its own.
  ///
  /// In en, this message translates to:
  /// **'Forever starts here'**
  String get goldenVows_endLine;

  /// Sky Story film: a page's eyebrow when the page covers several days (#345); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'Days {first}–{last}'**
  String skyStory_days(int first, int last);

  /// Sky Story film: the day's photo count in a page's eyebrow (#345); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String skyStory_photoCount(int count);

  /// Sky Story film: the word under the big number in the round photo-count badge (#345); shown uppercase.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{photo} other{photos}}'**
  String skyStory_photosLabel(int count);

  /// Sky Story film: polaroid caption after the place, e.g. 'Alfama · Fri morning' (#345). weekday is abbreviated.
  ///
  /// In en, this message translates to:
  /// **'{weekday} morning'**
  String skyStory_morning(String weekday);

  /// Sky Story film: polaroid caption, photo taken in the afternoon (#345).
  ///
  /// In en, this message translates to:
  /// **'{weekday} afternoon'**
  String skyStory_afternoon(String weekday);

  /// Sky Story film: polaroid caption, photo taken in the evening (#345).
  ///
  /// In en, this message translates to:
  /// **'{weekday} evening'**
  String skyStory_evening(String weekday);

  /// Sky Story film: polaroid caption, photo taken at night (#345).
  ///
  /// In en, this message translates to:
  /// **'{weekday} night'**
  String skyStory_night(String weekday);

  /// Sky Story film: the memory's photo total under the closing photo mosaic (#345).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 moment} other{{count} moments}}'**
  String skyStory_moments(int count);

  /// Sky Story film: the handwritten line under the moment count at the end of the film (#345); the landing page's headline.
  ///
  /// In en, this message translates to:
  /// **'Every memory, beautifully captured'**
  String get skyStory_tagline;

  /// Neon Night film: the heading over the night's planned quests (#363); shown in neon capitals.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s plan'**
  String get neonNight_planTitle;

  /// Neon Night film (#363): the label word on a burst of photos taken within a minute, shown in capitals as 'BURST · 23:41'.
  ///
  /// In en, this message translates to:
  /// **'Burst'**
  String get neonNight_burst;

  /// Neon Night film (#363): the tag over the note written in neon, shown in capitals as 'NOTE 04 · 00:31'. number is the note's place among the memory's notes, already zero-padded.
  ///
  /// In en, this message translates to:
  /// **'Note {number}'**
  String neonNight_noteTag(String number);

  /// Neon Night film (#363): the Finale's headline over the heart of photos when the memory has none of its own and no note; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'What a night'**
  String get neonNight_headline;

  /// Neon Night film (#363): the end card's big line, photos plus videos; shown in lowercase.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} moment} other{{count} moments}}'**
  String neonNight_moments(int count);

  /// Neon Night film (#363): the end card's totals, shown in capitals as '142 PHOTOS · 9 NOTES · 3 TICKS'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} photo} other{{count} photos}}'**
  String neonNight_photos(int count);

  /// Neon Night film (#363): the end card's totals; see neonNight_photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} note} other{{count} notes}}'**
  String neonNight_notes(int count);

  /// Neon Night film (#363): the end card's totals, plan items done; see neonNight_photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} tick} other{{count} ticks}}'**
  String neonNight_ticks(int count);

  /// Neon Night film: under the plan's 5 rows when the night has more planned quests (#363); shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{+{count} more}}'**
  String neonNight_planMore(int count);

  /// Journal timeline (#401): divider before the first item past midnight; uppercased.
  ///
  /// In en, this message translates to:
  /// **'After midnight · {date}'**
  String timeline_afterMidnight(String date);

  /// Journal timeline (#401): rail label and divider for items added after the day was over; uppercased.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get timeline_later;

  /// Journal timeline (#401): chip on a note copied from the old one-note-per-day journal; uppercased.
  ///
  /// In en, this message translates to:
  /// **'Earlier note'**
  String get timeline_earlierNote;

  /// Journal timeline (#401): chip on a note that was just saved; uppercased.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeline_justNow;

  /// Journal timeline (#401): chip on a note written after its day was over; uppercased.
  ///
  /// In en, this message translates to:
  /// **'Written {date}'**
  String timeline_writtenOn(String date);

  /// Journal timeline (#401): footer of an earlier note; {words} is journal_wordCount; uppercased.
  ///
  /// In en, this message translates to:
  /// **'Last edited {time} · {words}'**
  String timeline_lastEdited(String time, String words);

  /// Journal timeline (#401): expands a long note.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get timeline_more;

  /// Journal timeline (#401): collapses an expanded note.
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get timeline_less;

  /// Journal timeline (#401): chip linking a note to its photo; the caption follows after ' · '.
  ///
  /// In en, this message translates to:
  /// **'On photo · {time}'**
  String timeline_onPhoto(String time);

  /// Screen-reader label of a timeline photo set to Don't show (#577).
  ///
  /// In en, this message translates to:
  /// **'{label}, not in the film'**
  String timeline_photoNotInFilm(String label);

  /// Screen-reader name of a timeline photo with no caption (#577).
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get timeline_photoGeneric;

  /// Capture bar action that opens the memory's film (#577).
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get timeline_filmEntry;

  /// The Film action once the film is kept (#577).
  ///
  /// In en, this message translates to:
  /// **'Watch again'**
  String get timeline_filmWatchAgain;

  /// Journal day subtitle (#401).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String timeline_photoCount(int count);

  /// Journal day subtitle (#401).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String timeline_noteCount(int count);

  /// Journal capture button (#401): left half label.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get timeline_capturePhoto;

  /// Journal capture button (#401): right half label.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get timeline_captureNote;

  /// Journal capture button (#401): screen-reader label of the Photo half.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get timeline_addPhotoSemantics;

  /// Journal capture button (#401): screen-reader label of the Note half.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get timeline_addNoteSemantics;

  /// Note actions sheet (#401).
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get timeline_editNote;

  /// Note actions sheet (#401).
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get timeline_deleteNote;

  /// Delete-note confirm sheet (#401); {time} is the note's time.
  ///
  /// In en, this message translates to:
  /// **'Delete the {time} note?'**
  String timeline_deleteTitle(String time);

  /// Delete-note confirm sheet (#401).
  ///
  /// In en, this message translates to:
  /// **'It\'s removed from this day and won\'t appear in your film. Photos stay. This can\'t be undone.'**
  String get timeline_deleteBody;

  /// Delete-note and delete-photo sheets, when the memory's film is kept (#684).
  ///
  /// In en, this message translates to:
  /// **'If it\'s in your film, the film will be updated without it.'**
  String get timeline_deleteUpdatesFilm;

  /// Delete-note confirm sheet (#401): keeps the note.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get timeline_keep;

  /// Toast after editing a note (#401); no star.
  ///
  /// In en, this message translates to:
  /// **'Note updated'**
  String get timeline_noteUpdated;

  /// Toast after deleting a note (#401).
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get timeline_noteDeleted;

  /// Toast after a new note once the day's 3 note-stars are earned (#401).
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get timeline_noteSavedNoStar;

  /// Journal empty day (#401); {weekday} is e.g. 'Saturday', capitalised.
  ///
  /// In en, this message translates to:
  /// **'Nothing written for {weekday} yet'**
  String timeline_emptyTitle(String weekday);

  /// Journal empty day (#401): primary button.
  ///
  /// In en, this message translates to:
  /// **'✎ Write the first note'**
  String get timeline_emptyWrite;

  /// Journal empty day (#401): secondary link.
  ///
  /// In en, this message translates to:
  /// **'or add a photo'**
  String get timeline_emptyOrPhoto;

  /// Journal empty day (#401): faded line on the small notebook page.
  ///
  /// In en, this message translates to:
  /// **'The first line goes here…'**
  String get timeline_emptyLine;

  /// Note page stamp for a new note (#401); uppercased.
  ///
  /// In en, this message translates to:
  /// **'New note · {time}'**
  String note_stampNew(String time);

  /// Note page stamp when editing a note (#401); uppercased.
  ///
  /// In en, this message translates to:
  /// **'Edit note · {time}'**
  String note_stampEdit(String time);

  /// Photo viewer (#402): opens the note page for a note on this photo.
  ///
  /// In en, this message translates to:
  /// **'✎ Add a note to this photo'**
  String get photoNote_add;

  /// Photo viewer (#402): label over the notes written on this photo, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Notes on this photo · {count}'**
  String photoNote_listLabel(int count);

  /// Note page stamp for a note on a photo (#402), uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Photo note · {time}'**
  String note_stampPhoto(String time);

  /// Note page (#402): label beside the photo a note is written on, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'On this photo · {time}'**
  String note_onThisPhoto(String time);

  /// Note page (#402): placeholder for a note on a photo.
  ///
  /// In en, this message translates to:
  /// **'What was happening here? Type, or tap the mic.'**
  String get note_photoHint;

  /// Bottom nav (#424): screen-reader label of the centre balloon button.
  ///
  /// In en, this message translates to:
  /// **'Create a memory'**
  String get nav_createMemory;

  /// Photo actions sheet (#424), from a long-press on a timeline photo.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get timeline_deletePhoto;

  /// Delete-photo confirm sheet (#424).
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get timeline_deletePhotoTitle;

  /// Toast after deleting a photo from the timeline (#424).
  ///
  /// In en, this message translates to:
  /// **'Photo deleted'**
  String get timeline_photoDeleted;

  /// Adding a gallery photo to another Journal day than its capture date (#468); {date} is the capture day.
  ///
  /// In en, this message translates to:
  /// **'This photo was taken on {date}'**
  String photo_movePromptTitle(String date);

  /// Move-photo prompt (#468).
  ///
  /// In en, this message translates to:
  /// **'Add it to {date} instead?'**
  String photo_movePromptBody(String date);

  /// Move-photo prompt for a batch (#468).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 photo was taken on another day} other{{count} photos were taken on other days}}'**
  String photo_moveBatchTitle(int count);

  /// Move-photo prompt for a batch (#468).
  ///
  /// In en, this message translates to:
  /// **'Add them to the days they were taken instead?'**
  String get photo_moveBatchBody;

  /// Move-photo prompt (#468): add it to its capture day.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get photo_moveAction;

  /// Move-photo prompt (#468): keep it on the chosen day.
  ///
  /// In en, this message translates to:
  /// **'Keep here'**
  String get photo_keepHere;

  /// #483: in place of the time of a photo added to a Journal day it wasn't taken on (a friend's photo, a scan added after the trip).
  ///
  /// In en, this message translates to:
  /// **'added later'**
  String get photo_addedLater;

  /// In place of a note's time when it was written long after its day (#468).
  ///
  /// In en, this message translates to:
  /// **'added later'**
  String get timeline_addedLater;

  /// Note actions sheet (#468): set when the note happened.
  ///
  /// In en, this message translates to:
  /// **'Edit time'**
  String get timeline_editTime;

  /// Last Round film (#476): the chalkboard heading over the memory's quests with times; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s specials'**
  String get lastRound_specialsTitle;

  /// Last Round film (#476): the last chalkboard row when more quests than fit; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{+{count} more}}'**
  String lastRound_specialsMore(int count);

  /// Last Round film (#476): the chapter card's chalk title under its number, e.g. 'ROUND ONE'; shown in capitals. number is 1-5.
  ///
  /// In en, this message translates to:
  /// **'{number, select, 1{Round one} 2{Round two} 3{Round three} 4{Round four} 5{Round five} other{Round {number}}}'**
  String lastRound_round(String number);

  /// Last Round film (#476): the receipt tab's first line, 'CH 01/03'; numbers already zero-padded; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Ch {number}/{count}'**
  String lastRound_chapterTag(String number, String count);

  /// Last Round film (#476): the kraft-paper sign over a corkboard of the chapter's photos; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'The wall of shame'**
  String get lastRound_wallOfShame;

  /// Last Round film (#476): the chalk heading of the peak moment, the best prints of the night; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Last orders'**
  String get lastRound_lastOrders;

  /// Last Round film (#476): a small label under a pile of prints, '4 PRINTS · 20:41'; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} print} other{{count} prints}}'**
  String lastRound_prints(int count);

  /// Last Round film (#476): the receipt's heading over the user's note, 'NOTE 04'; number already zero-padded; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Note {number}'**
  String lastRound_noteTag(String number);

  /// Last Round film (#476): the Finale's headline over the balloon of prints when the memory has none of its own; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'One more round'**
  String get lastRound_headline;

  /// Last Round film (#476): the ending receipt's row label for how many places; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get lastRound_receiptPlaces;

  /// Last Round film (#476): the ending receipt's row label for how many photos; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get lastRound_receiptPhotos;

  /// Last Round film (#476): the ending receipt's row label for how many notes; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get lastRound_receiptNotes;

  /// Last Round film (#476): the ending receipt's row label for how many hours the night lasted; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Hours out'**
  String get lastRound_receiptHours;

  /// Last Round film (#476): the ending receipt's last line; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Total: one great night'**
  String get lastRound_receiptTotal;

  /// Field Notes film (#494): the heading over the memory's quests on the notebook page.
  ///
  /// In en, this message translates to:
  /// **'The plan'**
  String get fieldNotes_plan;

  /// Field Notes film (#494): the day stamp on a day transition; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String fieldNotes_day(int day);

  /// Field Notes film (#494): the stamp on a day transition for a group of days; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Days {first}–{last}'**
  String fieldNotes_days(int first, int last);

  /// Field Notes film (#494): the label over the film-roll contact sheet; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Roll 01'**
  String get fieldNotes_roll;

  /// Field Notes film (#494): the field-notes page signature's day, after the place.
  ///
  /// In en, this message translates to:
  /// **'day {day}'**
  String fieldNotes_noteDay(int day);

  /// Field Notes film (#494): a count on the opening and closing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day} other{{count} days}}'**
  String fieldNotes_countDays(int count);

  /// Field Notes film (#494): a count on the closing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} photo} other{{count} photos}}'**
  String fieldNotes_countPhotos(int count);

  /// Field Notes film (#494): a count on the closing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} note} other{{count} notes}}'**
  String fieldNotes_countNotes(int count);

  /// Field Notes film (#494): a count on the opening and closing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} place} other{{count} places}}'**
  String fieldNotes_countPlaces(int count);

  /// Field Notes film (#494): the words around the round ink stamp; the brand, the same in every language; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Storyni · Field notes · '**
  String get fieldNotes_stampRing;

  /// Field Notes film (#494): the closing signature: the user's first name and the memory's month.
  ///
  /// In en, this message translates to:
  /// **'Storyni · {name} · {month}'**
  String fieldNotes_signature(String name, String month);

  /// Field Notes film (#494): the closing signature without a first name.
  ///
  /// In en, this message translates to:
  /// **'Storyni · {month}'**
  String fieldNotes_signatureNoName(String month);

  /// Mono progress label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String createMemory_stepOf(int step, int total);

  /// No description provided for @createMemory_coverTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a cover'**
  String get createMemory_coverTitle;

  /// No description provided for @createMemory_nameError.
  ///
  /// In en, this message translates to:
  /// **'Give it a name — a working title is fine.'**
  String get createMemory_nameError;

  /// No description provided for @createMemory_whereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where is it?'**
  String get createMemory_whereTitle;

  /// No description provided for @createMemory_datesTitle.
  ///
  /// In en, this message translates to:
  /// **'When is it?'**
  String get createMemory_datesTitle;

  /// No description provided for @createMemory_vibesTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s the vibe?'**
  String get createMemory_vibesTitle;

  /// No description provided for @createMemory_next.
  ///
  /// In en, this message translates to:
  /// **'Next →'**
  String get createMemory_next;

  /// No description provided for @createMemory_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip this step'**
  String get createMemory_skip;

  /// Mono field label, uppercased in code.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get createMemory_datesLabel;

  /// The length of the picked range.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String createMemory_daysCount(int count);

  /// No description provided for @createMemory_datesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick the days'**
  String get createMemory_datesEmpty;

  /// No description provided for @createMemory_hintEmpty.
  ///
  /// In en, this message translates to:
  /// **'Press and drag across the days — or tap the first and the last.'**
  String get createMemory_hintEmpty;

  /// No description provided for @createMemory_hintFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Now tap the last day — or {date} again for one day'**
  String createMemory_hintFirstDay(String date);

  /// No description provided for @createMemory_hintSwapped.
  ///
  /// In en, this message translates to:
  /// **'↺ Swapped so it reads forward'**
  String get createMemory_hintSwapped;

  /// No description provided for @createMemory_errorDatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick the days it happened.'**
  String get createMemory_errorDatesEmpty;

  /// No description provided for @createMemory_errorDatesOnlyStart.
  ///
  /// In en, this message translates to:
  /// **'Tap the last day — or {date} again for a one-day memory.'**
  String createMemory_errorDatesOnlyStart(String date);

  /// No description provided for @createMemory_quickToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get createMemory_quickToday;

  /// No description provided for @createMemory_quickWeekend.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get createMemory_quickWeekend;

  /// No description provided for @createMemory_quickWeek.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get createMemory_quickWeek;

  /// No description provided for @createMemory_quickTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get createMemory_quickTwoWeeks;

  /// No description provided for @createMemory_quickMonth.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get createMemory_quickMonth;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', today'**
  String get createMemory_dayToday;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', range start'**
  String get createMemory_dayRangeStart;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', range end'**
  String get createMemory_dayRangeEnd;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', in range'**
  String get createMemory_dayInRange;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', selected, one day'**
  String get createMemory_daySelectedOne;

  /// Appended to a day cell's spoken label.
  ///
  /// In en, this message translates to:
  /// **', first day picked'**
  String get createMemory_dayFirstPicked;

  /// Screen-reader action on the range start.
  ///
  /// In en, this message translates to:
  /// **'Move start one day earlier'**
  String get createMemory_actionStartEarlier;

  /// Screen-reader action on the range start.
  ///
  /// In en, this message translates to:
  /// **'Move start one day later'**
  String get createMemory_actionStartLater;

  /// Screen-reader action on the range end.
  ///
  /// In en, this message translates to:
  /// **'Move end one day earlier'**
  String get createMemory_actionEndEarlier;

  /// Screen-reader action on the range end.
  ///
  /// In en, this message translates to:
  /// **'Move end one day later'**
  String get createMemory_actionEndLater;

  /// No description provided for @createMemory_announceFirstDay.
  ///
  /// In en, this message translates to:
  /// **'First day {date}. Now pick the last day.'**
  String createMemory_announceFirstDay(String date);

  /// No description provided for @createMemory_announceRange.
  ///
  /// In en, this message translates to:
  /// **'Dates {range}, {days}'**
  String createMemory_announceRange(String range, String days);

  /// No description provided for @createMemory_announceStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}, {name}'**
  String createMemory_announceStep(int step, int total, String name);

  /// No description provided for @createMemory_announceOptional.
  ///
  /// In en, this message translates to:
  /// **'{step}, optional'**
  String createMemory_announceOptional(String step);

  /// No description provided for @createMemory_stepCover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get createMemory_stepCover;

  /// No description provided for @createMemory_stepName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get createMemory_stepName;

  /// No description provided for @createMemory_stepWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get createMemory_stepWhere;

  /// No description provided for @createMemory_stepDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get createMemory_stepDates;

  /// No description provided for @createMemory_stepVibes.
  ///
  /// In en, this message translates to:
  /// **'Vibes'**
  String get createMemory_stepVibes;

  /// The star toast when a memory is created; 10 matches the award.
  ///
  /// In en, this message translates to:
  /// **'✦ +10 stars · memory created'**
  String get createMemory_toastCreated;

  /// Header of the edit-dates sheet (shown in mono capitals) and the name of the Manage sheet's dates card.
  ///
  /// In en, this message translates to:
  /// **'Edit dates'**
  String get editDates_title;

  /// Accessibility hint on the Manage sheet's dates card, which opens the edit-dates sheet.
  ///
  /// In en, this message translates to:
  /// **'Change dates'**
  String get editDates_change;

  /// The mono label in the time picker sheet for a quest's time.
  ///
  /// In en, this message translates to:
  /// **'Quest time'**
  String get timePicker_titleQuest;

  /// The mono label in the time picker sheet for a journal note's time.
  ///
  /// In en, this message translates to:
  /// **'Note time'**
  String get timePicker_titleNote;

  /// The mono label in the time picker sheet for a photo's time.
  ///
  /// In en, this message translates to:
  /// **'Photo time'**
  String get timePicker_titlePhoto;

  /// Period line under the big time (shown in mono capitals).
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get timePicker_periodDawn;

  /// Period line under the big time.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get timePicker_periodMorning;

  /// Period line under the big time.
  ///
  /// In en, this message translates to:
  /// **'Midday'**
  String get timePicker_periodMidday;

  /// Period line under the big time.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get timePicker_periodAfternoon;

  /// Period line under the big time.
  ///
  /// In en, this message translates to:
  /// **'Golden hour'**
  String get timePicker_periodGoldenHour;

  /// Period line under the big time.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get timePicker_periodNight;

  /// Period line when the item has no time.
  ///
  /// In en, this message translates to:
  /// **'Untimed'**
  String get timePicker_untimed;

  /// Period line while the hours are being typed.
  ///
  /// In en, this message translates to:
  /// **'Type the hour'**
  String get timePicker_typeHour;

  /// Period line while the minutes are being typed.
  ///
  /// In en, this message translates to:
  /// **'Type the minutes'**
  String get timePicker_typeMinutes;

  /// Shown when a typed hour is clamped on a 24-hour clock.
  ///
  /// In en, this message translates to:
  /// **'Hours go up to 23'**
  String get timePicker_errorHours24;

  /// Shown when a typed hour is clamped on a 12-hour clock.
  ///
  /// In en, this message translates to:
  /// **'Hours go from 1 to 12'**
  String get timePicker_errorHours12;

  /// Shown when typed minutes are clamped.
  ///
  /// In en, this message translates to:
  /// **'Minutes go up to 59'**
  String get timePicker_errorMinutes;

  /// Screen-reader label of the hours button.
  ///
  /// In en, this message translates to:
  /// **'Hours, {value}. Double-tap to type.'**
  String timePicker_hoursLabel(String value);

  /// Screen-reader label of the minutes button.
  ///
  /// In en, this message translates to:
  /// **'Minutes, {value}. Double-tap to type.'**
  String timePicker_minutesLabel(String value);

  /// Screen-reader label of the hours button while untimed.
  ///
  /// In en, this message translates to:
  /// **'Hours, not set. Double-tap to type.'**
  String get timePicker_hoursNotSet;

  /// Screen-reader label of the minutes button while untimed.
  ///
  /// In en, this message translates to:
  /// **'Minutes, not set. Double-tap to type.'**
  String get timePicker_minutesNotSet;

  /// Label of the hours text field while typing.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get timePicker_hoursField;

  /// Label of the minutes text field while typing.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get timePicker_minutesField;

  /// The number pad's backspace key (#537).
  ///
  /// In en, this message translates to:
  /// **'Delete a digit'**
  String get timePicker_padBackspace;

  /// The number pad's check key: typing is done, the dial shows again (#537).
  ///
  /// In en, this message translates to:
  /// **'Close the number pad'**
  String get timePicker_padDone;

  /// Screen-reader label of the − button.
  ///
  /// In en, this message translates to:
  /// **'One minute earlier'**
  String get timePicker_earlier;

  /// Screen-reader label of the + button.
  ///
  /// In en, this message translates to:
  /// **'One minute later'**
  String get timePicker_later;

  /// Screen-reader label of the AM / PM pair.
  ///
  /// In en, this message translates to:
  /// **'AM or PM'**
  String get timePicker_meridiemGroup;

  /// Screen-reader label of the sky dial slider.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get timePicker_dialLabel;

  /// Screen-reader value of the sky dial while untimed.
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get timePicker_dialNoTime;

  /// Screen-reader value of the sky dial, e.g. '21:40, night'.
  ///
  /// In en, this message translates to:
  /// **'{time}, {period}'**
  String timePicker_dialValue(String time, String period);

  /// Hint on the dial while the item is untimed.
  ///
  /// In en, this message translates to:
  /// **'Drag here or pick a time to set one'**
  String get timePicker_untimedHint;

  /// Screen-reader label of the quick pick tiles.
  ///
  /// In en, this message translates to:
  /// **'Quick picks'**
  String get timePicker_quickGroup;

  /// Quick pick: the current time.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get timePicker_quickNow;

  /// Quick pick: 09:00.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get timePicker_quickMorning;

  /// Quick pick: 12:00.
  ///
  /// In en, this message translates to:
  /// **'Noon'**
  String get timePicker_quickNoon;

  /// Quick pick: 19:00.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get timePicker_quickEvening;

  /// Quick pick: 22:00.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get timePicker_quickNight;

  /// Title of the switch that makes a quest untimed.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get timePicker_noTime;

  /// Sub-line of the No time switch.
  ///
  /// In en, this message translates to:
  /// **'The quest sits in the day without a time'**
  String get timePicker_noTimeSub;

  /// Announced when No time is switched on.
  ///
  /// In en, this message translates to:
  /// **'No time. This item stays untimed.'**
  String get timePicker_announceNoTime;

  /// Announced when a time is set (the time, in the phone's format).
  ///
  /// In en, this message translates to:
  /// **'{time}'**
  String timePicker_announceTime(String time);

  /// Film passes (#600): unlock_film found no pass and no Pro.
  ///
  /// In en, this message translates to:
  /// **'You have no Film passes left.'**
  String get error_noFilmPass;

  /// Film passes (#600): the memory has no film yet.
  ///
  /// In en, this message translates to:
  /// **'This memory\'s film isn\'t ready yet. Add a few more photos first.'**
  String get error_filmNotReady;

  /// Film passes (#600): Keep forever on a preview.
  ///
  /// In en, this message translates to:
  /// **'Unlock this film before keeping it forever.'**
  String get error_filmLocked;

  /// The preview's end card headline (#600).
  ///
  /// In en, this message translates to:
  /// **'Watch the whole film'**
  String get filmPreview_headline;

  /// The days still to come after the preview (#600), an en dash between.
  ///
  /// In en, this message translates to:
  /// **'Days {from}–{to}'**
  String filmPreview_days(int from, int to);

  /// One day still to come after the preview (#600).
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String filmPreview_day(int day);

  /// The film's remaining running time after the preview (#600).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} more second} other{{count} more seconds}}'**
  String filmPreview_moreSeconds(int count);

  /// The remaining running time from 60 s up (#600).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} s more'**
  String filmPreview_moreMinutes(int minutes, int seconds);

  /// The end card's data line (#600): days, then the remaining time.
  ///
  /// In en, this message translates to:
  /// **'{days} · {time}'**
  String filmPreview_dataLine(String days, String time);

  /// The end card's primary action when the user has passes (#600).
  ///
  /// In en, this message translates to:
  /// **'Use 1 Film pass'**
  String get filmPreview_usePass;

  /// The end card's primary action with no passes (#600).
  ///
  /// In en, this message translates to:
  /// **'Unlock your full film'**
  String get filmPreview_unlock;

  /// The end card's quiet action (#600): closes the player.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get filmPreview_notNow;

  /// The status pill after unlocking (#600).
  ///
  /// In en, this message translates to:
  /// **'✓ Your full film is unlocked'**
  String get filmPreview_unlocked;

  /// Film passes (#600): Use 1 Film pass while offline; nothing is spent.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to unlock your film.'**
  String get filmPreview_offline;

  /// The options sheet's title from a preview (#600).
  ///
  /// In en, this message translates to:
  /// **'Unlock your film'**
  String get filmOptions_title;

  /// The options sheet's title from Profile (#600).
  ///
  /// In en, this message translates to:
  /// **'Unlock your films'**
  String get filmOptions_titleProfile;

  /// The film line's chapter count; shown upper case (#600).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} chapter} other{{count} chapters}}'**
  String filmOptions_chapters(int count);

  /// Option card 1 (#600).
  ///
  /// In en, this message translates to:
  /// **'Film pass'**
  String get filmOptions_passTitle;

  /// Option card 1's line (#600).
  ///
  /// In en, this message translates to:
  /// **'One film, forever.'**
  String get filmOptions_passLine;

  /// Option card 2 (#600).
  ///
  /// In en, this message translates to:
  /// **'3 Film passes'**
  String get filmOptions_threeTitle;

  /// Option card 2's line (#600).
  ///
  /// In en, this message translates to:
  /// **'Your next three films.'**
  String get filmOptions_threeLine;

  /// Option card 2's badge, computed from the store's prices and hidden at 0 or less; shown upper case (#600, FILM_PASSES.md §1).
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String filmOptions_threeBadge(int percent);

  /// Option card 3 (#600).
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get filmOptions_proTitle;

  /// Option card 3's line (#600).
  ///
  /// In en, this message translates to:
  /// **'Every film.'**
  String get filmOptions_proLine;

  /// Option card 3's badge; shown upper case (#600).
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get filmOptions_proBadge;

  /// Under Pro's price (#600).
  ///
  /// In en, this message translates to:
  /// **'per year'**
  String get filmOptions_perYear;

  /// Primary button, Film pass selected; price from the store (#600).
  ///
  /// In en, this message translates to:
  /// **'Unlock for {price}'**
  String filmOptions_buyPass(String price);

  /// Primary button, 3 Film passes selected (#600).
  ///
  /// In en, this message translates to:
  /// **'Get 3 passes · {price}'**
  String filmOptions_buyThree(String price);

  /// Primary button, Pro selected (#600).
  ///
  /// In en, this message translates to:
  /// **'Go Pro · {price}/yr'**
  String filmOptions_buyPro(String price);

  /// Under the button, 3 Film passes from a preview; shown upper case (#600).
  ///
  /// In en, this message translates to:
  /// **'1 used now · 2 saved'**
  String get filmOptions_threeNote;

  /// Under the button, Pro selected (#600).
  ///
  /// In en, this message translates to:
  /// **'Renews yearly. Cancel anytime.'**
  String get filmOptions_proNote;

  /// Footer link (#600).
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get filmOptions_restore;

  /// Footer link (#600).
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get filmOptions_terms;

  /// Footer link (#600).
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get filmOptions_privacy;

  /// In the button while the store opens (#600).
  ///
  /// In en, this message translates to:
  /// **'Opening the App Store…'**
  String get filmOptions_loading;

  /// Success from a preview (#600).
  ///
  /// In en, this message translates to:
  /// **'Your full film is unlocked'**
  String get filmOptions_unlockedTitle;

  /// Success from a preview (#600).
  ///
  /// In en, this message translates to:
  /// **'Picking up at chapter 2…'**
  String get filmOptions_unlockedLine;

  /// Success, Pro (#600).
  ///
  /// In en, this message translates to:
  /// **'You\'re Pro'**
  String get filmOptions_proDoneTitle;

  /// Success, Pro (#600).
  ///
  /// In en, this message translates to:
  /// **'Every film, unlocked.'**
  String get filmOptions_proDoneLine;

  /// Success from Profile (#600).
  ///
  /// In en, this message translates to:
  /// **'Passes added'**
  String get filmOptions_passesAdded;

  /// Failed or offline (#600).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the App Store'**
  String get filmOptions_failedTitle;

  /// Failed or offline (#600).
  ///
  /// In en, this message translates to:
  /// **'Nothing was charged.'**
  String get filmOptions_failedLine;

  /// Failed: reruns the same option (#600).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filmOptions_tryAgain;

  /// Ask to Buy (#600).
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get filmOptions_pendingTitle;

  /// Ask to Buy (#600).
  ///
  /// In en, this message translates to:
  /// **'Your film unlocks once it\'s approved.'**
  String get filmOptions_pendingLine;

  /// Charged, not credited yet (#600).
  ///
  /// In en, this message translates to:
  /// **'Almost there'**
  String get filmOptions_confirmingTitle;

  /// Charged, not credited yet (#600).
  ///
  /// In en, this message translates to:
  /// **'Your purchase is being confirmed. It shows up in a moment.'**
  String get filmOptions_confirmingLine;

  /// Restore found nothing (#600).
  ///
  /// In en, this message translates to:
  /// **'No purchases found for this Apple ID.'**
  String get filmOptions_restoreNone;

  /// The Film pill on a memory whose film plays as a preview (#600, FILM_PASSES.md §8).
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get timeline_filmPreview;

  /// The Film pill while the film builds in the background, next to a small balloon; a tap reopens the building screen (#618).
  ///
  /// In en, this message translates to:
  /// **'Making…'**
  String get timeline_filmMaking;

  /// Screen-reader label of the Film pill while the film builds (#618).
  ///
  /// In en, this message translates to:
  /// **'Making your film'**
  String get timeline_filmMakingSemantics;

  /// Screen-reader label of the Film pill on a preview (#600).
  ///
  /// In en, this message translates to:
  /// **'Preview film'**
  String get timeline_filmPreviewSemantics;

  /// The once-only card on the second memory's journal (#600, §8).
  ///
  /// In en, this message translates to:
  /// **'Your journal is always free. Next films unlock with a Film pass or Pro.'**
  String get journal_secondMemoryNote;

  /// Dismisses the second-memory card (#600).
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get journal_secondMemoryGotIt;

  /// Profile section label, shown upper case (#600, §7).
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get plan_sectionLabel;

  /// Plan card: the first free film is unused (#600).
  ///
  /// In en, this message translates to:
  /// **'Your first film is on us'**
  String get plan_first;

  /// Plan card: no passes, no Pro (#600).
  ///
  /// In en, this message translates to:
  /// **'Unlock films with a Film pass or Pro'**
  String get plan_free;

  /// Plan card: the pass balance (#600).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} Film pass} other{{count} Film passes}}'**
  String plan_passes(int count);

  /// Plan card: Pro active; date formatted by the app (#600).
  ///
  /// In en, this message translates to:
  /// **'Pro · renews {date}'**
  String plan_proRenews(String date);

  /// Plan card: opens the options sheet (#600).
  ///
  /// In en, this message translates to:
  /// **'See options'**
  String get plan_seeOptions;

  /// Plan card with passes: opens the options sheet (#600).
  ///
  /// In en, this message translates to:
  /// **'Buy more'**
  String get plan_buyMore;

  /// Plan card with Pro: the store's subscription page (#600).
  ///
  /// In en, this message translates to:
  /// **'Manage subscription ↗'**
  String get plan_manage;

  /// Snackbar after Restore found something, on Profile (#600).
  ///
  /// In en, this message translates to:
  /// **'Purchases restored'**
  String get plan_restored;

  /// Plan card: film_plan failed (#600).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your plan'**
  String get plan_loadFailed;

  /// Entry point in the film options sheet and on the film's ending (#617).
  ///
  /// In en, this message translates to:
  /// **'Save video'**
  String get filmSave_video;

  /// The player's ⋯ button: opens the film options sheet (#617).
  ///
  /// In en, this message translates to:
  /// **'Film options'**
  String get filmSave_options;

  /// Film options row while a video saves; pct is a locale-formatted percent (#617).
  ///
  /// In en, this message translates to:
  /// **'Saving · {pct}'**
  String filmSave_inlineSaving(String pct);

  /// Save video sheet headline while saving (#617).
  ///
  /// In en, this message translates to:
  /// **'Saving your film'**
  String get filmSave_headline;

  /// Save video sheet small line while saving (#617).
  ///
  /// In en, this message translates to:
  /// **'{pct} · keep Storyni open'**
  String filmSave_line(String pct);

  /// Save video sheet: stops the save (#617).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get filmSave_cancel;

  /// Save video sheet headline when saved (#617).
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get filmSave_doneHeadline;

  /// Save video sheet, once saved: opens the system share sheet with the video (#617 PR 4).
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get filmSave_share;

  /// Save video sheet: closes it when saved (#617).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get filmSave_done;

  /// Save video sheet: the app went to the background mid-save (#617).
  ///
  /// In en, this message translates to:
  /// **'Paused at {pct}'**
  String filmSave_pausedHeadline(String pct);

  /// Save video sheet: starts the save again (#617).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get filmSave_continue;

  /// Save video sheet: the export failed (#617).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the video'**
  String get filmSave_failHeadline;

  /// Save video sheet: starts the save again (#617).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get filmSave_tryAgain;

  /// Save video sheet: not enough free space (#617).
  ///
  /// In en, this message translates to:
  /// **'Not enough space on your phone'**
  String get filmSave_spaceHeadline;

  /// Save video sheet: how much space to free (#617).
  ///
  /// In en, this message translates to:
  /// **'Free up about {mb} MB and try again.'**
  String filmSave_spaceLine(int mb);

  /// Save video sheet: Photos access is off (#617).
  ///
  /// In en, this message translates to:
  /// **'Storyni can’t save to Photos'**
  String get filmSave_permissionHeadline;

  /// Save video sheet: opens the app's Settings page (#617).
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get filmSave_openSettings;

  /// Spoken at 25, 50 and 75 % while saving (#617).
  ///
  /// In en, this message translates to:
  /// **'Saving your film, {pct}'**
  String filmSave_announceProgress(String pct);

  /// No description provided for @profile_deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profile_deleteAccount;

  /// No description provided for @deleteAccount_title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccount_title;

  /// No description provided for @deleteAccount_body.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account and everything in it, for good: every memory with its photos, notes, quests and expenses, and every film. It can\'t be undone.'**
  String get deleteAccount_body;

  /// No description provided for @deleteAccount_passes.
  ///
  /// In en, this message translates to:
  /// **'Unused Film passes are lost.'**
  String get deleteAccount_passes;

  /// No description provided for @deleteAccount_pro.
  ///
  /// In en, this message translates to:
  /// **'Pro is billed by Apple: deleting your account doesn\'t cancel it. Cancel it in iPhone Settings › your name › Subscriptions.'**
  String get deleteAccount_pro;

  /// No description provided for @deleteAccount_confirm.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteAccount_confirm;

  /// No description provided for @deleteAccount_deleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get deleteAccount_deleting;

  /// No description provided for @deleteAccount_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish deleting your account. Try again.'**
  String get deleteAccount_failed;

  /// Storyni Director (#672): the Turn on sheet's title, opened from the Film button. "Storyni Director" is the name of the AI that makes films.
  ///
  /// In en, this message translates to:
  /// **'Your film needs the Storyni Director'**
  String get director_titleFilm;

  /// What the Storyni Director does.
  ///
  /// In en, this message translates to:
  /// **'It reads your notes and picks your best photos, so your film tells your story.'**
  String get director_sentence;

  /// What is sent to the AI, in short.
  ///
  /// In en, this message translates to:
  /// **'Only small copies of a memory’s photos and its notes are sent, and only to make your film.'**
  String get director_factSent;

  /// Names the AI company; required by App Review 5.1.2(i).
  ///
  /// In en, this message translates to:
  /// **'Powered by Claude, an AI by Anthropic. Turn it off anytime in Profile.'**
  String get director_factProvider;

  /// The link to the list of what is sent, and that sheet's title.
  ///
  /// In en, this message translates to:
  /// **'What exactly is sent'**
  String get director_sentLink;

  /// Turns the Storyni Director on.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get director_turnOn;

  /// Closes the Turn on sheet; nothing changes.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get director_cancel;

  /// Screen reader: a Director sheet's ×.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get director_close;

  /// Lead line over the list of what is sent.
  ///
  /// In en, this message translates to:
  /// **'Each time a film is made, from that memory only:'**
  String get director_sentLead;

  /// Group label, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get director_sentLabel;

  /// Sent: "its" is the memory's.
  ///
  /// In en, this message translates to:
  /// **'Small copies of its photos'**
  String get director_sentPhotos;

  /// Sent.
  ///
  /// In en, this message translates to:
  /// **'Its notes and captions'**
  String get director_sentNotes;

  /// Sent: the memory's name, and the places, dates and times in it.
  ///
  /// In en, this message translates to:
  /// **'Its name, vibes, places, dates and times'**
  String get director_sentMemory;

  /// Sent.
  ///
  /// In en, this message translates to:
  /// **'Its day titles'**
  String get director_sentDayTitles;

  /// Group label, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get director_notSentLabel;

  /// Not sent.
  ///
  /// In en, this message translates to:
  /// **'Your name and email'**
  String get director_notSentName;

  /// Not sent.
  ///
  /// In en, this message translates to:
  /// **'Your contacts'**
  String get director_notSentContacts;

  /// Not sent.
  ///
  /// In en, this message translates to:
  /// **'Your other memories'**
  String get director_notSentMemories;

  /// Closes the list of what is sent.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get director_gotIt;

  /// The sample memory's handwritten note, in the animation.
  ///
  /// In en, this message translates to:
  /// **'Up before sunrise, and the whole sky was balloons.'**
  String get director_sampleNote;

  /// The film title the sample note becomes: part of the note, in quotes.
  ///
  /// In en, this message translates to:
  /// **'“The whole sky was balloons.”'**
  String get director_sampleTitle;

  /// Small label over the sample film page, shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Day 1 · sample'**
  String get director_sampleKicker;

  /// Screen reader: the animation.
  ///
  /// In en, this message translates to:
  /// **'Example: loose photos and a handwritten note come together into a film page, with the note as its title over the best photo.'**
  String get director_a11yStage;

  /// Title of the Turn on sheet opened from the Profile switch.
  ///
  /// In en, this message translates to:
  /// **'Turn on the Storyni Director'**
  String get director_titleProfile;

  /// Small label over the sign-up screen's headline; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'How your films get made'**
  String get director_kicker;

  /// Headline of the sign-up screen, on two lines.
  ///
  /// In en, this message translates to:
  /// **'Meet the\nStoryni Director'**
  String get director_headline;

  /// On the sign-up screen: Anthropic doesn't train on what is sent.
  ///
  /// In en, this message translates to:
  /// **'Never used to train AI.'**
  String get director_factTraining;

  /// The sign-up screen's second answer: the Director stays off.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get director_notNow;

  /// Profile section label; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Films'**
  String get director_profileSection;

  /// Profile row with the on/off switch.
  ///
  /// In en, this message translates to:
  /// **'Storyni Director'**
  String get director_profileTitle;

  /// Under the Profile row's title.
  ///
  /// In en, this message translates to:
  /// **'Your AI film director: makes your films from your notes and best photos. Powered by Claude by Anthropic.'**
  String get director_profileLine;

  /// Title of the turn-off dialog, on two lines.
  ///
  /// In en, this message translates to:
  /// **'Turn off the\nStoryni Director?'**
  String get director_offTitle;

  /// The turn-off dialog's message.
  ///
  /// In en, this message translates to:
  /// **'New films need the Storyni Director. Films you already have keep playing.'**
  String get director_offMessage;

  /// Turn-off dialog: change nothing.
  ///
  /// In en, this message translates to:
  /// **'Keep it on'**
  String get director_offKeep;

  /// Turn-off dialog: confirm.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get director_offTurnOff;

  /// Consent screen after sign-up: headline, two lines.
  ///
  /// In en, this message translates to:
  /// **'Help improve\nStoryni'**
  String get analytics_headline;

  /// Consent screen.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage and crash reports, so we can see what works and fix what breaks.'**
  String get analytics_sentence;

  /// Consent screen.
  ///
  /// In en, this message translates to:
  /// **'Sent: which features you use, any crashes, your app version, language and iPhone model.'**
  String get analytics_factSent;

  /// Consent screen.
  ///
  /// In en, this message translates to:
  /// **'Never sent: your photos, notes, captions, places, name or email.'**
  String get analytics_factNever;

  /// Consent screen. PostHog is a company name.
  ///
  /// In en, this message translates to:
  /// **'Kept by PostHog in the EU, under a random ID. Change it anytime in Profile.'**
  String get analytics_factWhere;

  /// Consent screen button.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get analytics_allow;

  /// Consent screen button.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get analytics_notNow;

  /// Profile settings switch.
  ///
  /// In en, this message translates to:
  /// **'Share usage and crash reports'**
  String get analytics_settingsTitle;

  /// Under the Profile settings switch.
  ///
  /// In en, this message translates to:
  /// **'Anonymous. Helps improve Storyni.'**
  String get analytics_settingsLine;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
