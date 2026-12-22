// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('fr')];

  /// The app's name. A proper noun — left untranslated in every locale.
  ///
  /// In en, this message translates to:
  /// **'Garfin'**
  String get appTitle;

  /// Title of the sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// Heading for the first sign-in step, where the Jellyfin server address is typed.
  ///
  /// In en, this message translates to:
  /// **'Which server?'**
  String get serverStepTitle;

  /// Label on the text field for the Jellyfin server URL.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddressLabel;

  /// Placeholder inside the server address field. An example URL rather than a sentence — leave it as-is unless the example itself should differ in this locale.
  ///
  /// In en, this message translates to:
  /// **'http://jellyfin.local:8096'**
  String get serverAddressHint;

  /// Helper text under the server address field.
  ///
  /// In en, this message translates to:
  /// **'Garfin remembers this, so you only type it once.'**
  String get serverAddressHelp;

  /// Button that accepts the typed server address and moves on to the sign-in method.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// Button that goes back to the server address step.
  ///
  /// In en, this message translates to:
  /// **'Change server'**
  String get changeServerLabel;

  /// Tab label. Quick Connect is Jellyfin's own feature name — keep it untranslated so it matches what the user sees inside Jellyfin.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect'**
  String get signInMethodQuickConnect;

  /// Tab label for the username-and-password fallback.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInMethodPassword;

  /// Shown between opening the Quick Connect tab and the six-digit code arriving.
  ///
  /// In en, this message translates to:
  /// **'Asking the server for a code…'**
  String get quickConnectStarting;

  /// Instructions shown above the six-digit Quick Connect code.
  ///
  /// In en, this message translates to:
  /// **'Open Jellyfin on any device, go to Quick Connect, and enter this code.'**
  String get quickConnectHowTo;

  /// Shown beside the indeterminate progress bar while Garfin polls for approval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the code to be approved…'**
  String get quickConnectWaiting;

  /// Button that starts a fresh Quick Connect pairing after one expired or failed.
  ///
  /// In en, this message translates to:
  /// **'Get a new code'**
  String get quickConnectNewCode;

  /// Label on the username field of the password sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// Label on the password field of the password sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Tooltip, and screen-reader label, of the eye button that reveals the typed password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get passwordShowTooltip;

  /// Tooltip, and screen-reader label, of the eye button that hides the password again.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get passwordHideTooltip;

  /// Button that submits the username and password.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Names the Jellyfin account Garfin is using.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String signedInAs(String name);

  /// Names the Jellyfin server address Garfin is talking to.
  ///
  /// In en, this message translates to:
  /// **'Connected to {server}'**
  String connectedTo(String server);

  /// Button that forgets the account and the access token.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutAction;

  /// Title of the confirmation before signing out from Settings. Signing out is destructive: getting back in may mean pairing the phone again with Quick Connect.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

  /// Body of the sign-out confirmation. 'Asks' on purpose: with no network the server is not reached, and the phone still forgets the sign-in.
  ///
  /// In en, this message translates to:
  /// **'This phone forgets your Jellyfin sign-in and asks the server to stop accepting it. To use Garfin again, you\'ll sign in again or pair this phone with Quick Connect.'**
  String get signOutConfirmBody;

  /// Body of the temporary home screen shown after signing in, until the Library screen exists.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is done. The Kids and Library screens come next.'**
  String get homeNextUpBody;

  /// Banner shown when a stored session could not be confirmed because the server is unreachable. The app stays usable with what it has cached.
  ///
  /// In en, this message translates to:
  /// **'Garfin can\'t reach the server right now. This is what it already knew.'**
  String get offlineNotice;

  /// Shown when the typed server address contained user:password@. The credentials are dropped rather than stored, because they would otherwise be written to preferences in clear and shown on screen — and Jellyfin offers no way to pass its own identity while the Authorization header is taken by a proxy. Says what happened rather than failing silently.
  ///
  /// In en, this message translates to:
  /// **'That address had a username and password in it. Garfin removed them — it can\'t sign in through a server that sits behind its own separate login.'**
  String get noticeCredentialsDropped;

  /// Shown when the typed server address cannot be parsed at all, so nothing was sent anywhere.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like a web address. Try something like http://jellyfin.local:8096'**
  String get errorMalformedServerAddress;

  /// Shown when no answer came back from the server at all.
  ///
  /// In en, this message translates to:
  /// **'Garfin couldn\'t reach {server}. Check the address, and that this phone is on the same network.'**
  String errorUnreachable(String server);

  /// Shown when a request timed out.
  ///
  /// In en, this message translates to:
  /// **'The server didn\'t answer in time. Try again.'**
  String get errorTimeout;

  /// HTTPS with a certificate the phone does not trust, usually self-signed. Garfin deliberately has no option to accept it anyway.
  ///
  /// In en, this message translates to:
  /// **'This phone doesn\'t trust the server\'s certificate. On your home network, use its http:// address, or install the server\'s certificate on this phone.'**
  String get errorUntrustedCertificate;

  /// Shown for HTTP 401 during sign-in.
  ///
  /// In en, this message translates to:
  /// **'That username or password didn\'t match.'**
  String get errorUnauthorized;

  /// Shown for HTTP 403.
  ///
  /// In en, this message translates to:
  /// **'That account isn\'t allowed to do this on the server.'**
  String get errorForbidden;

  /// Shown for HTTP 404 — usually a URL pointing at some other service.
  ///
  /// In en, this message translates to:
  /// **'Something answered at that address, but it wasn\'t Jellyfin.'**
  String get errorNotFound;

  /// The server answered with a redirect. Garfin does not follow redirects, because a redirect to another origin drops the sign-in. {address} is the new address, scheme and host, with no query.
  ///
  /// In en, this message translates to:
  /// **'This server has moved to {address}. Sign in with that address instead.'**
  String errorMoved(String address);

  /// A redirect with no Location header.
  ///
  /// In en, this message translates to:
  /// **'This server has moved, but didn\'t say where. Check its address.'**
  String get errorMovedNoAddress;

  /// Shown for HTTP 5xx, or a response that could not be read.
  ///
  /// In en, this message translates to:
  /// **'The server ran into a problem. Try again in a moment.'**
  String get errorServer;

  /// Shown when a Quick Connect code was never approved inside the polling window.
  ///
  /// In en, this message translates to:
  /// **'That code ran out. Ask for a new one.'**
  String get errorQuickConnectExpired;

  /// Shown when the server reports Quick Connect as disabled.
  ///
  /// In en, this message translates to:
  /// **'Quick Connect is switched off on this server. Use a password instead.'**
  String get errorQuickConnectUnavailable;

  /// Shown when an account authenticated but is not a Jellyfin administrator. Ground rule 7 — the refusal happens at sign-in, and the wording says which account was refused and what to do instead.
  ///
  /// In en, this message translates to:
  /// **'{name} isn\'t an administrator on this server. Garfin reads and edits every account\'s shortlist, so it needs an admin account. Sign in with one.'**
  String errorNotAdministrator(String name);

  /// Shown when a request was cancelled — the screen was closed, or the user backed out.
  ///
  /// In en, this message translates to:
  /// **'That was stopped before it finished.'**
  String get errorCancelled;

  /// Shown by the phone's own biometric/PIN dialog, not by Garfin. Keep it very short — the system gives it one line.
  ///
  /// In en, this message translates to:
  /// **'Unlock Garfin'**
  String get unlockPromptReason;

  /// Heading on the lock screen.
  ///
  /// In en, this message translates to:
  /// **'Garfin is locked'**
  String get unlockTitle;

  /// Says why the lock exists, in one sentence. Claims nothing about what it prevents — see docs/DECISIONS.md § Voice and SECURITY.md.
  ///
  /// In en, this message translates to:
  /// **'Garfin signs in to Jellyfin as an admin, so it asks who you are before it opens.'**
  String get unlockBody;

  /// Button that asks the phone for a fingerprint or a PIN.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockAction;

  /// Shown when the fingerprint or PIN was wrong.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t match. Try again.'**
  String get unlockFailed;

  /// Shown when the user dismissed the phone's unlock dialog, or the system took it away.
  ///
  /// In en, this message translates to:
  /// **'That was cancelled. Tap Unlock when you\'re ready.'**
  String get unlockCancelled;

  /// Shown when the device has rate-limited unlock attempts and waiting clears it.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a moment, then try again.'**
  String get unlockTooManyTries;

  /// Shown when biometrics are locked until a device credential is used.
  ///
  /// In en, this message translates to:
  /// **'Too many fingerprint tries. Use your device PIN or pattern.'**
  String get unlockUsePinInstead;

  /// Shown when the unlock attempt failed for a device-level reason that is nothing the user did.
  ///
  /// In en, this message translates to:
  /// **'The phone couldn\'t ask for that just now. Try again.'**
  String get unlockError;

  /// Shown when the device has no credential at all. Garfin cannot enforce a lock the phone does not have, and must not turn that into a lock-out — so this explains and lets the user through.
  ///
  /// In en, this message translates to:
  /// **'This phone has no PIN, pattern or fingerprint set, so Garfin can\'t ask for one. Set one up in the phone\'s settings if you\'d like Garfin to ask.'**
  String get unlockCannotEnforce;

  /// Button that dismisses the 'this phone has no PIN' notice and opens the app.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get unlockContinue;

  /// Title of the Unlock section of Settings.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get settingsUnlockTitle;

  /// Switch that turns the unlock gate on and off.
  ///
  /// In en, this message translates to:
  /// **'Ask when Garfin opens'**
  String get settingsUnlockRequire;

  /// Why the switch is on by default. States a fact rather than making a promise.
  ///
  /// In en, this message translates to:
  /// **'Garfin holds an admin sign-in to your Jellyfin server.'**
  String get settingsUnlockRequireSubtitle;

  /// Switch letting the window be captured.
  ///
  /// In en, this message translates to:
  /// **'Allow screenshots'**
  String get settingsAllowScreenshots;

  /// What the switch costs, in a parent's terms.
  ///
  /// In en, this message translates to:
  /// **'Off by default: screenshots, screen recording and mirroring are all blocked.'**
  String get settingsAllowScreenshotsSubtitle;

  /// Shown below Android 13, where allowing capture also uncovers the recents thumbnail.
  ///
  /// In en, this message translates to:
  /// **'On this version of Android, turning this on also lets the recent-apps preview keep a picture of the screen after Garfin locks.'**
  String get settingsAllowScreenshotsCost;

  /// Heading for the idle-timeout choices.
  ///
  /// In en, this message translates to:
  /// **'Ask again after'**
  String get settingsUnlockTimeout;

  /// Explains what the idle timeout measures.
  ///
  /// In en, this message translates to:
  /// **'How long Garfin can sit in the background before it asks again.'**
  String get settingsUnlockTimeoutSubtitle;

  /// The zero-length idle timeout: ask every time Garfin comes back to the foreground.
  ///
  /// In en, this message translates to:
  /// **'Straight away'**
  String get unlockTimeoutImmediate;

  /// An idle timeout of a whole number of minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String unlockTimeoutMinutes(int count);

  /// Title of the Kids screen, which lists children and their shortlists.
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get kidsTitle;

  /// Shown on the landing screen when the server has accounts but none of them has a shortlist, which is the ordinary first run. Not an error and not a to-do list Garfin can finish -- ground rule 8 means it cannot give a child their first label.
  ///
  /// In en, this message translates to:
  /// **'Nobody to look after yet'**
  String get kidsWelcomeNoneHeading;

  /// Says where the work happens and why it is not here. Deliberately not an instruction Garfin could carry out itself.
  ///
  /// In en, this message translates to:
  /// **'Garfin looks after children who already have a shortlist on your Jellyfin server. Set one up for a child\'s account there, and they will appear here.'**
  String get kidsWelcomeNoneBody;

  /// Opens Jellyfin's own documentation. Their words rather than a summary here, because the setting names and the screens are theirs and would go stale if restated.
  ///
  /// In en, this message translates to:
  /// **'How parental controls work in Jellyfin'**
  String get kidsWelcomeNoneLink;

  /// Heading over the label-clash notice on the Kids screen. Shown only when there is at least one clash. Not alarming: nothing is broken today on every server version, and the parent is being told early.
  ///
  /// In en, this message translates to:
  /// **'Labels worth changing'**
  String get kidsLabelClashHeading;

  /// Children under the same verb whose labels fold together. Says Jellyfin CAN read them as one rather than that it DOES, and that is not hedging: the folding rule differs by server version, and a pair differing only by punctuation collides on 12.0 but on neither path of 10.11.11. Asserting the consequence outright would be false on current stable. The conditional 'while it does' then carries it. Never says they see each other's films for the same reason.
  ///
  /// In en, this message translates to:
  /// **'{names} have labels Jellyfin can read as the same one: {labels}. While it does, what you give one of them reaches the others. Labels that differ by more than punctuation or an accent keep their lists apart.'**
  String kidsLabelClashSame(String names, String labels);

  /// The same clash across opposite verbs — one child's allow-list against another's block-list. A separate sentence rather than a stronger one, because the consequence inverts: here giving a title TAKES IT AWAY from the other child. One sentence cannot be true of both cases, which is why there are two.
  ///
  /// In en, this message translates to:
  /// **'{names} have labels Jellyfin can read as the same one: {labels}. One list hands titles out and the other holds them back, so while it does, giving one child a film hides it from the other. Labels that differ by more than punctuation or an accent keep them apart.'**
  String kidsLabelClashCrossing(String names, String labels);

  /// Explains the conflicting-lists state and what to do about it.
  ///
  /// In en, this message translates to:
  /// **'This account has a shortlist and a blocklist at the same time. Sort it out in Jellyfin — Garfin can\'t tell which one you meant.'**
  String get kidsModeConflictingDetail;

  /// Age on a child's card, worked out from the birth year the parent entered.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, one{{years} year old} other{{years} years old}}'**
  String kidsAgeYears(int years);

  /// Shown in place of an age when no birth year has been entered. Jellyfin does not store one.
  ///
  /// In en, this message translates to:
  /// **'Add a birth year'**
  String get kidsAgeUnknown;

  /// Screen-reader hint on the age line of a child's card, which opens the birth-year dialog when tapped.
  ///
  /// In en, this message translates to:
  /// **'Change the birth year'**
  String get kidsAgeEditHint;

  /// The child's parental rating cap, named from the server's own rating list.
  ///
  /// In en, this message translates to:
  /// **'Up to {rating}'**
  String kidsRatingCap(String rating);

  /// Fallback when the server's rating list has no entry for the child's cap, and the cap's sub-level is 0 or absent -- the cases where the score alone genuinely is the cap. Shows the raw number rather than guessing a nearby name. See kidsRatingCapPair for the other half.
  ///
  /// In en, this message translates to:
  /// **'Rating limit {value}'**
  String kidsRatingCapValue(int value);

  /// The same fallback when the cap carries a non-zero sub-level. The cap is a pair and the server enforces both halves, so 10/0 and 10/1 are different caps -- printing the score alone would render them identically. The second number appears only when it changes what the child can watch; an absent sub-level behaves as 0. See UserPolicy.maxParentalSubRating for the measurement.
  ///
  /// In en, this message translates to:
  /// **'Rating limit {value}/{sub}'**
  String kidsRatingCapPair(int value, int sub);

  /// Shown when a child's account has no parental rating cap set.
  ///
  /// In en, this message translates to:
  /// **'No rating limit'**
  String get kidsRatingCapNone;

  /// Heading on the card listing what a child can see in each library.
  ///
  /// In en, this message translates to:
  /// **'{name} has access to'**
  String kidsLibrariesSection(String name);

  /// On a child's card at rest, under their age, when they have suggestions. Not shown at all when there are none: nothing is drawn rather than '0 suggestions'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} suggestion} other{{count} suggestions}}'**
  String kidsSuggestionCount(int count);

  /// Heading of the card of titles the parent could give this child.
  ///
  /// In en, this message translates to:
  /// **'Suggestions for {name}'**
  String kidsSuggestionsSection(String name);

  /// Under the heading: where the titles come from and why each is offered at all.
  ///
  /// In en, this message translates to:
  /// **'From your server, within {name}\'s rating limit, not shared with {name} yet.'**
  String kidsSuggestionsLead(String name);

  /// The lead line for a child with no rating limit, whose suggestions are bounded by the age from their birth year instead.
  ///
  /// In en, this message translates to:
  /// **'From your server, suitable for {name}\'s age, not shared with {name} yet.'**
  String kidsSuggestionsLeadAge(String name);

  /// In place of suggestions for a child with neither a rating limit nor a birth year: nothing could keep a suggestion within their age, so none are made, and this says why.
  ///
  /// In en, this message translates to:
  /// **'Set an age limit or birth year to get suggestions.'**
  String get kidsSuggestionsNeedLimit;

  /// Segment: suggest films only.
  ///
  /// In en, this message translates to:
  /// **'Films'**
  String get kidsSuggestionsFilms;

  /// Segment: suggest series only.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get kidsSuggestionsSeries;

  /// Segment: suggest films and series.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get kidsSuggestionsBoth;

  /// Under a suggestion's title: it is a film.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get kidsSuggestionKindFilm;

  /// Under a suggestion's title: it is a series, suggested whole.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get kidsSuggestionKindSeries;

  /// Why this title is suggested: rule 1. {title} is a title the child watched or marked as a favourite.
  ///
  /// In en, this message translates to:
  /// **'Same genre as {title}, which {name} watched'**
  String kidsSuggestionWhyWatched(String title, String name);

  /// Why this title is suggested: rule 2, added in the last 30 days.
  ///
  /// In en, this message translates to:
  /// **'New on the server'**
  String get kidsSuggestionWhyNew;

  /// Why this title is suggested: rule 3. {rating} is the community rating out of ten, formatted for the locale (8.1, 8,1).
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} on the server'**
  String kidsSuggestionWhyRated(String rating);

  /// Why this title is suggested: rule 4. {set} is a collection the child has watched something from.
  ///
  /// In en, this message translates to:
  /// **'Part of {set}, which {name} has started'**
  String kidsSuggestionWhySet(String set, String name);

  /// Why this title is suggested: rule 5, the last resort, for a title no other rule names.
  ///
  /// In en, this message translates to:
  /// **'Within {name}’s age, not seen yet'**
  String kidsSuggestionWhyWithinAge(String name);

  /// Why this title is suggested: rated up to two years above the child's age, never above their limit. {age} is the age the title is rated for.
  ///
  /// In en, this message translates to:
  /// **'A bit above {name}’s age ({age}+)'**
  String kidsSuggestionWhyAboveAge(String name, int age);

  /// Why this title is suggested: it has no age rating but looks like a children's title (genre or library). At most two per batch, always last.
  ///
  /// In en, this message translates to:
  /// **'No age rating: check before adding'**
  String get kidsSuggestionWhyNoRating;

  /// Under the batch: a new batch that skips every title shown on this card since Kids opened. Skipped titles can come back next time.
  ///
  /// In en, this message translates to:
  /// **'Suggest more'**
  String get kidsSuggestionMore;

  /// When the card has nothing to show: try again, searching deeper.
  ///
  /// In en, this message translates to:
  /// **'Show suggestions'**
  String get kidsSuggestionShow;

  /// Tooltip of the ↻ in the card's header: asks this child's batch again without reloading Kids.
  ///
  /// In en, this message translates to:
  /// **'New suggestions for {name}'**
  String kidsSuggestionRefresh(String name);

  /// Toast after ↻.
  ///
  /// In en, this message translates to:
  /// **'Suggestions updated'**
  String get kidsSuggestionUpdated;

  /// The card when even the deeper search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing new for {name}'**
  String kidsSuggestionEmptyTitle(String name);

  /// Under the empty title: why there is nothing.
  ///
  /// In en, this message translates to:
  /// **'{name} can already see every title within their age on the server, or it’s set aside.'**
  String kidsSuggestionEmptyBody(String name);

  /// Opens Titles not for a child in Settings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Set aside: {count}}}'**
  String kidsSuggestionSetAside(int count);

  /// Opens the same assign sheet as giving from the Library, with this child already switched on.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get kidsSuggestionAdd;

  /// Sets the title aside for the period chosen in Settings.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get kidsSuggestionNotNow;

  /// In the row's menu: never suggest this title to this child. Kept off the row so it is not tapped by mistake.
  ///
  /// In en, this message translates to:
  /// **'Not for {name}'**
  String kidsSuggestionNotFor(String name);

  /// Toast after Not now, with Undo. {period} is one of the period strings, such as '3 months'.
  ///
  /// In en, this message translates to:
  /// **'Hidden for {period}'**
  String kidsSuggestionHidden(String period);

  /// Toast after Not for this child, with Undo.
  ///
  /// In en, this message translates to:
  /// **'Won\'t be suggested to {name} again'**
  String kidsSuggestionNever(String name);

  /// How long Not now lasts; the default.
  ///
  /// In en, this message translates to:
  /// **'3 months'**
  String get suggestionsPeriodThreeMonths;

  /// How long Not now lasts.
  ///
  /// In en, this message translates to:
  /// **'6 months'**
  String get suggestionsPeriodSixMonths;

  /// How long Not now lasts.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get suggestionsPeriodOneYear;

  /// Introduces the labels an allow-list child's access is built from.
  ///
  /// In en, this message translates to:
  /// **'Shortlist based on these labels:'**
  String get kidsLabelsAllow;

  /// The opposite verb, for a block-list account. Ground rule 3.
  ///
  /// In en, this message translates to:
  /// **'Blocklist based on these labels:'**
  String get kidsLabelsBlock;

  /// Heading above the two lines on a kid's card that come from the child's Jellyfin account rather than from Garfin — the rating limit and the access hours. It exists because those sit directly under the birth year, which IS editable here and is stored on this phone, and nothing said the three came from three different places.
  ///
  /// In en, this message translates to:
  /// **'Parental controls for {name}'**
  String kidsServerSection(String name);

  /// Tooltip and screen-reader label for the button beside that heading, which opens the explanation.
  ///
  /// In en, this message translates to:
  /// **'What is set in Jellyfin?'**
  String get kidsServerExplainAction;

  /// First paragraph of the explanation sheet. Answers the question the mode label provokes: what does 'Shortlist' mean and can I change it here.
  ///
  /// In en, this message translates to:
  /// **'Garfin adds and removes titles from {name}\'s list. The list itself — and whether it is a shortlist or a blocklist — is set in Jellyfin.'**
  String kidsServerExplainMode(String name);

  /// Second paragraph. States the read-only boundary plainly — it is ground rule 8, and without saying so the two lines read as a missing feature rather than a deliberate limit.
  ///
  /// In en, this message translates to:
  /// **'The rating limit and the hours are {name}\'s Jellyfin settings. Garfin reads them and never writes them.'**
  String kidsServerExplainPolicy(Object name);

  /// Where to go. TRANSLATORS: the three menu names are Jellyfin's own UI labels, not free-form prose — translate them to whatever Jellyfin's own client calls them in your locale, and verify against that locale's strings in the shipped web client rather than translating the English. A path is a per-locale claim: checking en proves nothing about fr. The English was read out of the 10.11.11 client (Dashboard, Users, Parental Control), and the French out of the same client's fr bundle (Tableau de bord, Utilisateurs, Contrôle parental). A wrong path is worse than none.
  ///
  /// In en, this message translates to:
  /// **'To change them, open Jellyfin and go to Dashboard → Users → {name} → Parental Control.'**
  String kidsServerExplainWhere(String name);

  /// Fourth paragraph. The rating limit and the hours are enforced by the server, so they hold in every Jellyfin app; a TV app's own kids mode only locks that app's menus and adds its own lists, it does not filter by the child's Jellyfin settings. It names no app on purpose. The last sentence: such a lock still lets the child switch to another account saved in the app, unless that account needs a sign-in PIN. 'PIN' is the app's sign-in PIN, not the kids-mode PIN.
  ///
  /// In en, this message translates to:
  /// **'All of this follows {name} into every app signed in as {name}, on the TV as on a phone. A TV app\'s own kids mode is a lock, not a filter: turn it on while the app is signed in as {name}, never as you. On a TV, keep only {name}\'s account in the app, or give the others a PIN.'**
  String kidsServerExplainApps(String name);

  /// Third paragraph. The birth year sits one line above the rating limit and sounds like it should drive it; it does not.
  ///
  /// In en, this message translates to:
  /// **'The age above is not one of them. Jellyfin stores no birth year, so Garfin keeps the one you enter on this phone, and it only shapes the hints on the Library screen.'**
  String get kidsServerExplainBirthYear;

  /// Title of the dialog where the parent types a child's birth year.
  ///
  /// In en, this message translates to:
  /// **'Birth year'**
  String get kidsBirthYearTitle;

  /// Explains why the birth year is asked for and that it stays on the device.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin doesn\'t store this, so Garfin keeps it on this phone. The year is enough.'**
  String get kidsBirthYearHelp;

  /// Validation message for the birth year field.
  ///
  /// In en, this message translates to:
  /// **'Enter a year between {min} and {max}.'**
  String kidsBirthYearInvalid(int min, int max);

  /// Button that forgets a stored birth year.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get kidsBirthYearClear;

  /// Screen-reader label for the child's picture on the landing screen. The picture is its own tap target and means *pick this child*: it sets the same selection the Library's own "Picking for" row sets, then goes there. Says what happens rather than what it is, because a picture that navigates is not announced by its image.
  ///
  /// In en, this message translates to:
  /// **'Pick {name} and open the library'**
  String kidsPickThisChild(String name);

  /// Shown when the server reports no users at all.
  ///
  /// In en, this message translates to:
  /// **'No accounts on this server yet.'**
  String get kidsEmpty;

  /// Button that reloads the Kids screen after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get kidsRetry;

  /// Confirms a dialog.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// Dismisses a dialog without changing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// Title of the library grid screen.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// The app bar avatar's label and tooltip when a child is selected.
  ///
  /// In en, this message translates to:
  /// **'Picking for {name}'**
  String libraryPickingForName(String name);

  /// Label above the row of child avatars at the top of the library.
  ///
  /// In en, this message translates to:
  /// **'Picking for'**
  String get libraryPickingFor;

  /// The option in the picking-for row that clears the child selection.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get libraryEveryone;

  /// Result line when a child is selected. Says what has not been handed over, NOT what the child can see — the second is the server's answer and includes the rating cap.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} title {name} hasn\'t got yet} other{{count} titles {name} hasn\'t got yet}}'**
  String libraryNotYetGiven(int count, String name);

  /// Result line when the selected child is on a block-list, where a label takes a title away rather than handing it over. The mirror of libraryNotYetGiven, and the same caution applies: it counts labels, not what the child can see.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} title kept from {name}} other{{count} titles kept from {name}}}'**
  String libraryWithheld(int count, String name);

  /// The result line while a search is active. The server orders a search by its own relevance and ignores the sort chosen in Settings, so the line says so. {line} is the ordinary result line, e.g. '12 things'.
  ///
  /// In en, this message translates to:
  /// **'{line} · sorted by relevance'**
  String libraryResultByRelevance(String line);

  /// Result line when no child is selected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} title} other{{count} titles}}'**
  String libraryItemCount(int count);

  /// Leaves the what-a-child-can-see view for the giving grid.
  ///
  /// In en, this message translates to:
  /// **'Show what\'s left to give'**
  String get libraryShowToGive;

  /// Empty state when showing what a child can see and there is none of it.
  ///
  /// In en, this message translates to:
  /// **'{name} can\'t see anything here yet.'**
  String libraryNothingGiven(String name);

  /// Button revealing items already given to the selected child.
  ///
  /// In en, this message translates to:
  /// **'Show shared'**
  String get libraryShowShared;

  /// Button hiding items already given to the selected child.
  ///
  /// In en, this message translates to:
  /// **'Hide shared'**
  String get libraryHideShared;

  /// Shown when the library query returns no items at all.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get libraryEmpty;

  /// The grid is empty because the active filters matched nothing. Not a claim about the library or the child.
  ///
  /// In en, this message translates to:
  /// **'Nothing here matches these filters.'**
  String get libraryNoMatches;

  /// The grid is empty because the search matched nothing. {query} is what the parent typed.
  ///
  /// In en, this message translates to:
  /// **'Nothing here matches “{query}”.'**
  String libraryNoMatchesFor(String query);

  /// Shown when hiding shared items leaves nothing to give.
  ///
  /// In en, this message translates to:
  /// **'{name} has everything already.'**
  String libraryNothingLeft(String name);

  /// Badge on a tile the selected child has been given and can reach.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get libraryBadgeGiven;

  /// Badge on a tile taken away from a block-list child.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get libraryBadgeBlocked;

  /// Badge for an item the child has been given but the server still does not show them. Deliberately does not name a cause — the server does not say why.
  ///
  /// In en, this message translates to:
  /// **'Held back'**
  String get libraryBadgeHeldBack;

  /// Explains a held-back item. Offers the likely reason rather than asserting it: the server does not say why it hid something, and a folder permission looks identical.
  ///
  /// In en, this message translates to:
  /// **'{name} has this, but the server isn\'t showing it to them. Their age limit is the usual reason.'**
  String libraryHeldBackExplanation(String name);

  /// Badge on a collection tile saying how many items it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} title} other{{count} titles}}'**
  String libraryCollectionCount(int count);

  /// Badge on a series tile saying how many episodes it holds. A separate string from libraryCollectionCount because the noun is not interchangeable: a collection holds titles, a series holds episodes, and 'titles' on a show reads as a count of something else. Measured on 10.11.11: this is RecursiveItemCount, the episodes, NOT ChildCount, which for a series is the seasons — a two-season five-episode show reports ChildCount 2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} episode} other{{count} episodes}}'**
  String libraryEpisodeCount(int count);

  /// Spoken by a screen reader for a series tile, so a show is distinguishable from a film. Says the NOUN as well as the number, for the same reason librarySemanticCollection does: the bare count is what the visual badge already is. Only spoken when the server sent a recursive count — see librarySemanticSeriesAlone for when it did not.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Series, {count} episode} other{Series, {count} episodes}}'**
  String librarySemanticSeries(int count);

  /// The same, for a series whose episode count the server did not send. RecursiveItemCount is absent unless Fields asks for it, and a tile in that state renders no badge either, so the spoken label degrades the same way rather than saying 'nought episodes'.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get librarySemanticSeriesAlone;

  /// Spoken by a screen reader for a collection tile, so a box set is distinguishable from a film. Says the NOUN as well as the number: the bare count is what the visual badge already is, and 'seven titles' alone does not tell you what the thing is. Only spoken when the server sent a count — see librarySemanticCollectionAlone for when it did not. Unlike the state badge this is not a claim about any child, so it is spoken whatever the selection is.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Collection, {count} title} other{Collection, {count} titles}}'**
  String librarySemanticCollection(int count);

  /// The same, for a collection whose size the server did not send. ChildCount is absent unless Fields=ChildCount is asked for, and a tile in that state renders no count badge either — so the spoken label degrades the same way rather than saying 'nought titles'.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get librarySemanticCollectionAlone;

  /// Header on the screen showing what is inside one collection. A fact about the library, not about the selected child, so unlike the grid's result line it does not change when the selection does.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} title in this collection} other{{count} titles in this collection}}'**
  String collectionTitleCount(int count);

  /// Button on the collection screen. This is the action that tapping a collection tile used to perform on its own; it opens the same write preview, which still shows the diff and writes nothing until Apply. Disabled until a child is picked, because the preview is for a child.
  ///
  /// In en, this message translates to:
  /// **'Give the whole set'**
  String get collectionGiveWholeSet;

  /// Shown when a collection has no members. Rare but real: a set can be emptied on the server while Garfin is looking at it.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this collection.'**
  String get collectionEmpty;

  /// Spoken by a screen reader for a tile whose title has already been given to one or more children, listing all of them except the child currently selected — the badge has just named that one. Says GIVEN — the label is on the item — and deliberately not 'can watch', which is the server's answer and depends on the child's age limit as well as the label. TRANSLATORS: the grid carries films, series and collections, so any past participle here must not agree with the item. The French names the noun ('Titre donné à …') so that it agrees with 'titre' and stays correct for every type.
  ///
  /// In en, this message translates to:
  /// **'Given to {names}'**
  String libraryHolders(String names);

  /// Chip after the avatars on a tile, for the children who did not fit in the row. Shown as +2.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String libraryHoldersMore(int count);

  /// Button that reloads the library grid after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get libraryRetry;

  /// Hint on a tile whose rating is above the child's age. A suggestion for the parent, not a restriction — nothing is enforced by it.
  ///
  /// In en, this message translates to:
  /// **'Above {name}\'s age'**
  String libraryHintAboveAge(String name);

  /// Shown when Garfin cannot tell whether a title suits the child: the item has no rating, its rating is not on the server's list, no birth year is set, or the value is not an age. Must read as 'not known', never as 'fine'.
  ///
  /// In en, this message translates to:
  /// **'No age rating'**
  String get libraryHintUnknownAge;

  /// Label for where the item was made, in the assign sheet's detail card.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get detailCountry;

  /// Under a collection's title in search results, when the collection is there because one of the films inside it matched what was typed.
  ///
  /// In en, this message translates to:
  /// **'Contains a match'**
  String get librarySearchInCollection;

  /// Label for the item's age rating in the assign sheet's detail card.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get detailRating;

  /// An age rating that names the certification system it belongs to, e.g. 12 (FR). The country is only shown when the rating itself names one.
  ///
  /// In en, this message translates to:
  /// **'{rating} ({country})'**
  String detailRatingWithCountry(String rating, String country);

  /// Label for the audience score out of ten, e.g. 8.3/10, in the item sheet's detail card. No word like 'score' is added: the value explains itself.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get detailAudience;

  /// Label for the critics score as a percentage, e.g. 89%, in the item sheet's detail card.
  ///
  /// In en, this message translates to:
  /// **'Critics'**
  String get detailCritics;

  /// Label for the item's genres in the detail card; the value is the genre names joined with commas.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Genre} other{Genres}}'**
  String detailGenres(int count);

  /// Label for the item's studios in the detail card; the value is the studio names joined with commas, never cut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Studio} other{Studios}}'**
  String detailStudios(int count);

  /// Title of the assign sheet, opened by tapping a title in the library.
  ///
  /// In en, this message translates to:
  /// **'Who gets this?'**
  String get assignTitle;

  /// Screen-reader hint on a film or show tile in the library grid: a tap opens the 'Who gets this?' sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose who gets it'**
  String get libraryTileAssignHint;

  /// Screen-reader hint on a collection tile in the library grid: a tap opens the collection rather than assigning it.
  ///
  /// In en, this message translates to:
  /// **'Open the collection'**
  String get libraryTileOpenHint;

  /// A child's current visible count on their row. Fetched from the server, never predicted.
  ///
  /// In en, this message translates to:
  /// **'{name} sees {visible} of {total}'**
  String assignSees(String name, int visible, int total);

  /// Heading above the preview of exactly what will be written.
  ///
  /// In en, this message translates to:
  /// **'About to change'**
  String get assignChangesHeading;

  /// A line in the change preview: this child gains access.
  ///
  /// In en, this message translates to:
  /// **'Give to {name}'**
  String assignWillGive(String name);

  /// A line in the change preview: this child loses access.
  ///
  /// In en, this message translates to:
  /// **'Take from {name}'**
  String assignWillTake(String name);

  /// Writes the previewed changes.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get assignApply;

  /// Title of the hard warning shown when a removal would take a child's label off the last item carrying it.
  ///
  /// In en, this message translates to:
  /// **'{name} would see nothing'**
  String assignLastItemTitle(String name);

  /// Explains the last-item case. The important part is that the child sees NOTHING, not everything — the opposite of what a parent might assume.
  ///
  /// In en, this message translates to:
  /// **'This is the last thing labelled for {name}. Take it away and their list matches nothing, so they\'ll see an empty library rather than everything.'**
  String assignLastItemBody(Object name);

  /// Confirms the removal despite the last-item warning.
  ///
  /// In en, this message translates to:
  /// **'Take it anyway'**
  String get assignLastItemConfirm;

  /// Reported after a write, using the count re-fetched from the server. This is also what explains a share the rating cap swallowed.
  ///
  /// In en, this message translates to:
  /// **'{name} now sees {visible} of {total}'**
  String assignResult(String name, int visible, int total);

  /// Reverses the change just made. A fresh forward write, not a restore.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get assignUndo;

  /// Confirms the undo completed.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get assignUndone;

  /// Shown on the assign sheet when no account is under shortlist control.
  ///
  /// In en, this message translates to:
  /// **'No children have a shortlist set up yet.'**
  String get assignNoChildren;

  /// Shown when the item is a collection. Measured: labelling only the container gives the child an empty collection, and labelling only the members hands over the films without the set, so both are written.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Labels land on the {count} title inside, and on the collection itself.} other{Labels land on all {count} titles inside, and on the collection itself.}}'**
  String assignCollectionNote(int count);

  /// Shown when a single film belongs to a collection. A film can be in several sets, so this line can appear more than once.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Part of {name} — {count} title in the set.} other{Part of {name} — {count} titles in the set.}}'**
  String assignPartOfSet(String name, int count);

  /// Title of the dialog asked once when a film being given away belongs to a collection. Additions only — removing a label never cascades.
  ///
  /// In en, this message translates to:
  /// **'Keep the set together?'**
  String get assignSetTogetherTitle;

  /// Body of the keep-the-set-together dialog, above a list of the other titles and their ratings.
  ///
  /// In en, this message translates to:
  /// **'{title} is part of {name}. The rest of the set can go at the same time.'**
  String assignSetTogetherBody(String title, String name);

  /// Stated, never asked. Answering 'just this one' also labels the collection itself, because a set the child has no label for is invisible to them and the film would arrive loose. The prompt says so rather than offering a second permission question the parent did not ask for.
  ///
  /// In en, this message translates to:
  /// **'Either way {name} appears in their library, holding what you have given from it.'**
  String assignSetTogetherSetAppears(String name);

  /// Declines the cascade: write the single film only.
  ///
  /// In en, this message translates to:
  /// **'Just this one'**
  String get assignSetTogetherJustThis;

  /// Accepts the cascade: write every title in the set.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The {count}} other{All {count}}}'**
  String assignSetTogetherAll(int count);

  /// Ground rule 5's exact state after a collection write partly failed — the rule's own example is '7 of 12 tagged'. Worded for what changed rather than for tagging, because the same notice reports a partly-failed removal, and the change preview directly above already says which direction it went. Nothing that succeeded is undone; the parent chooses what happens next.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, one{{done} of {total} title changed.} other{{done} of {total} titles changed.}}'**
  String assignBatchPartial(int done, int total);

  /// The other half-done state: every member took the change and the container did not. Used when the diff went both ways at once, so nothing directional can be said about what the child now sees. The two directional versions below carry the consequence.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The {count} title changed, but the collection itself didn\'t.} other{All {count} titles changed, but the collection itself didn\'t.}}'**
  String assignBatchSetIncomplete(int count);

  /// Labels went on to every title and not to the container. Measured — the child gets the films while the collection stays absent from their library, so this is not finished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The {count} title is labelled, but the collection itself isn\'t. The film is there; the set isn\'t.} other{All {count} titles are labelled, but the collection itself isn\'t. The films are there; the set isn\'t.}}'**
  String assignBatchSetIncompleteAdded(int count);

  /// The mirror image, and it must not be described as the one above. Labels came off every title and not off the container, so — measured — the child keeps the collection and finds nothing inside it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The {count} title is unlabelled, but the collection itself still is. The film is gone; the set is still there, and it will look empty.} other{All {count} titles are unlabelled, but the collection itself still is. The films are gone; the set is still there, and it will look empty.}}'**
  String assignBatchSetIncompleteRemoved(int count);

  /// The reversing button when the change was a removal, or went both ways: reversing it puts labels back on. Saying 'Remove all' there would name the opposite of what the button does.
  ///
  /// In en, this message translates to:
  /// **'Put it all back'**
  String get assignBatchPutBack;

  /// Retries the titles that failed. Tag writes are idempotent, so this is safe to press twice.
  ///
  /// In en, this message translates to:
  /// **'Finish the rest'**
  String get assignBatchFinish;

  /// Takes the change back off the whole set, as a forward write. Not a rollback — see ground rule 5.
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get assignBatchRemoveAll;

  /// Ground rule 5's pre-flight: every member is read before anything is written, and one unreadable member cancels the write.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Nothing was changed. {count} title in this set couldn\'t be read, so Garfin left the whole set alone.} other{Nothing was changed. {count} titles in this set couldn\'t be read, so Garfin left the whole set alone.}}'**
  String assignBatchPreflightFailed(int count);

  /// The fourth navigation destination, and the title of its screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings section: which Jellyfin, signed in as whom.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsSectionServer;

  /// Settings section: how writing labels behaves.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get settingsSectionLabels;

  /// Settings section: how the Library opens.
  ///
  /// In en, this message translates to:
  /// **'Picking'**
  String get settingsSectionPicking;

  /// Settings section: theme, colour and poster size.
  ///
  /// In en, this message translates to:
  /// **'Looks'**
  String get settingsSectionLooks;

  /// Settings section: version, licence, source.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// Throws away the loaded library, children and collections so everything is asked for again.
  ///
  /// In en, this message translates to:
  /// **'Refresh what Garfin has cached'**
  String get settingsRefreshCache;

  /// Confirms the cache was dropped.
  ///
  /// In en, this message translates to:
  /// **'Asking the server again'**
  String get settingsRefreshCacheDone;

  /// Setting for the keep-the-set-together question. Additions only — removing a label never cascades.
  ///
  /// In en, this message translates to:
  /// **'When a title belongs to a collection'**
  String get settingsCollectionPrompt;

  /// The default. Jurassic Park and Jurassic Park III are not the same decision.
  ///
  /// In en, this message translates to:
  /// **'Ask each time'**
  String get settingsCollectionPromptAsk;

  /// Answers the question once, here, in favour of the set.
  ///
  /// In en, this message translates to:
  /// **'Hand over the whole set'**
  String get settingsCollectionPromptAlways;

  /// Answers it in favour of the single title. Never cascades.
  ///
  /// In en, this message translates to:
  /// **'Just the one title'**
  String get settingsCollectionPromptNever;

  /// Asks Jellyfin to re-read the item's metadata after a write.
  ///
  /// In en, this message translates to:
  /// **'Refresh the title after labelling it'**
  String get settingsRefreshAfterWrite;

  /// The cost of the setting above, stated plainly. One extra server round-trip per title.
  ///
  /// In en, this message translates to:
  /// **'Slower. Makes the change show up in Jellyfin straight away.'**
  String get settingsRefreshAfterWriteSubtitle;

  /// The stored default for the Library's Show/Hide shared button, which turns the grid into a to-do list.
  ///
  /// In en, this message translates to:
  /// **'Hide what a child already has'**
  String get settingsHideShared;

  /// Settings section heading: how age ratings are read, for suggestions only.
  ///
  /// In en, this message translates to:
  /// **'Age ratings'**
  String get settingsSectionRatings;

  /// Settings row and page title: how this household reads age ratings.
  ///
  /// In en, this message translates to:
  /// **'How ratings read here'**
  String get ratingsHowRead;

  /// Small tag beside a new Settings row, until it is first opened.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get ratingsNew;

  /// Under 'How ratings read here'. {ratings} is ratingsCount, {toPlace} is ratingsToPlaceCount.
  ///
  /// In en, this message translates to:
  /// **'Household table · {ratings} · {toPlace}'**
  String ratingsHouseholdSub(String ratings, String toPlace);

  /// Under 'How ratings read here' when every rating has an age. {ratings} is ratingsCount.
  ///
  /// In en, this message translates to:
  /// **'Household table · {ratings}'**
  String ratingsHouseholdSubPlaced(String ratings);

  /// Under 'How ratings read here' while the library's ratings are read, or when they couldn't be.
  ///
  /// In en, this message translates to:
  /// **'Household table'**
  String get ratingsHouseholdSubLoading;

  /// How many different age ratings the library has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no ratings} one{1 rating} other{{count} ratings}}'**
  String ratingsCount(int count);

  /// How many ratings have no age yet and wait for the parent to place them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 to place} other{{count} to place}}'**
  String ratingsToPlaceCount(int count);

  /// Under a child's name: the age their suggestions stay within.
  ///
  /// In en, this message translates to:
  /// **'Up to {age}'**
  String ratingsLineUpTo(int age);

  /// Under a child's name, with the ratings answered for this child. {exceptions} is ratingsExceptionCount.
  ///
  /// In en, this message translates to:
  /// **'Up to {age} · {exceptions}'**
  String ratingsLineWithExceptions(int age, String exceptions);

  /// How many ratings a parent answered for this child.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 exception} other{{count} exceptions}}'**
  String ratingsExceptionCount(int count);

  /// Under a child's name when neither a line nor a birth year is set.
  ///
  /// In en, this message translates to:
  /// **'No age yet: set a birth year on the child\'s card'**
  String get ratingsLineNone;

  /// Title of the dialog that sets the age a child's suggestions stay within.
  ///
  /// In en, this message translates to:
  /// **'Suggestions for {name}: up to'**
  String ratingsLinePickTitle(String name);

  /// Option in that dialog: follow the child's birth year.
  ///
  /// In en, this message translates to:
  /// **'From the birth year (up to {age})'**
  String ratingsLineFromBirthYear(int age);

  /// Option in that dialog when the child has no birth year.
  ///
  /// In en, this message translates to:
  /// **'From the birth year (none set yet)'**
  String get ratingsLineFromBirthYearUnset;

  /// Under the Age ratings section in Settings.
  ///
  /// In en, this message translates to:
  /// **'Only what Garfin suggests. The server\'s limits and labels still decide what a child can open.'**
  String get ratingsNote;

  /// At the top of 'How ratings read here'.
  ///
  /// In en, this message translates to:
  /// **'How this household reads ratings, set once. It changes only what Garfin suggests: a title the server hides stays hidden.'**
  String get ratingsTableLead;

  /// Group heading: ratings with no age, for the parent to place.
  ///
  /// In en, this message translates to:
  /// **'To place'**
  String get ratingsToPlace;

  /// Group heading: ratings this household placed itself.
  ///
  /// In en, this message translates to:
  /// **'Placed here'**
  String get ratingsPlaced;

  /// Group heading: Swiss ratings (CH-x).
  ///
  /// In en, this message translates to:
  /// **'Swiss'**
  String get ratingsSwiss;

  /// Group heading: French film ratings.
  ///
  /// In en, this message translates to:
  /// **'French cinema'**
  String get ratingsFrenchCinema;

  /// Group heading: French television ratings.
  ///
  /// In en, this message translates to:
  /// **'French TV'**
  String get ratingsFrenchTv;

  /// Group heading: German (FSK) ratings.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get ratingsGerman;

  /// Group heading: British (BBFC) ratings.
  ///
  /// In en, this message translates to:
  /// **'British'**
  String get ratingsBritish;

  /// Group heading: US film ratings.
  ///
  /// In en, this message translates to:
  /// **'US film'**
  String get ratingsUsFilm;

  /// Group heading: US television ratings.
  ///
  /// In en, this message translates to:
  /// **'US TV'**
  String get ratingsUsTv;

  /// Group heading: ratings whose age is the number in their name.
  ///
  /// In en, this message translates to:
  /// **'Read from the name'**
  String get ratingsFromName;

  /// Group heading: ratings only the server's ladder knows.
  ///
  /// In en, this message translates to:
  /// **'From the server'**
  String get ratingsFromServer;

  /// Under 'From the server'.
  ///
  /// In en, this message translates to:
  /// **'Used only for a rating this table doesn\'t have'**
  String get ratingsFromServerSub;

  /// Beside a rating to place: how many titles carry it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 title} other{{count} titles}}'**
  String ratingsTitles(int count);

  /// Button beside a rating to place: give it an age.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get ratingsPlace;

  /// A rating's age when it is for everyone.
  ///
  /// In en, this message translates to:
  /// **'all ages'**
  String get ratingsAllAges;

  /// A rating's age: from this age up.
  ///
  /// In en, this message translates to:
  /// **'{age}+'**
  String ratingsAgePlus(int age);

  /// Title of the dialog that places a rating. {rating} is its code, such as NR.
  ///
  /// In en, this message translates to:
  /// **'What age is {rating} for?'**
  String ratingsPlaceTitle(String rating);

  /// In the placing dialog of a rating this household placed: take the placement away.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get ratingsPutBack;

  /// On 'How ratings read here' when the library couldn't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the library\'s ratings.'**
  String get ratingsLoadError;

  /// On 'How ratings read here' when no title carries a rating.
  ///
  /// In en, this message translates to:
  /// **'No title in the library has an age rating yet.'**
  String get ratingsEmpty;

  /// At the foot of 'How ratings read here': opens the ruler.
  ///
  /// In en, this message translates to:
  /// **'Open the ruler'**
  String get ratingsOpenRuler;

  /// On 'How ratings read here': opens the rating posters.
  ///
  /// In en, this message translates to:
  /// **'Tune with posters'**
  String get ratingsTunePosters;

  /// Title of the child chooser before the rating posters.
  ///
  /// In en, this message translates to:
  /// **'Tune for which child?'**
  String get postersWhichChild;

  /// Over each rating poster.
  ///
  /// In en, this message translates to:
  /// **'Is this OK for {name}?'**
  String postersQuestion(String name);

  /// Under the posters' progress bar.
  ///
  /// In en, this message translates to:
  /// **'{position} of {total}'**
  String postersProgress(int position, int total);

  /// On a rating poster: shows the poster's rating, hidden until asked.
  ///
  /// In en, this message translates to:
  /// **'Show its rating'**
  String get postersShowRating;

  /// A rating poster's answer: never suggest this rating to the child.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get postersNo;

  /// A rating poster's answer: suggest this rating with the child's 'a bit above' line.
  ///
  /// In en, this message translates to:
  /// **'A bit young'**
  String get postersBitYoung;

  /// A rating poster's answer: within the child's line.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get postersYes;

  /// Under the rating poster's answers.
  ///
  /// In en, this message translates to:
  /// **'Each answer places a rating, not just this film: the next posters come from other ratings.'**
  String get postersHint;

  /// On a poster with an open rating (TP): why the answer is for this film alone.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating}: no law restricts it, which doesn\'t make it a children\'s film. Your answer counts for this film only.'**
  String postersOpenBanner(String rating);

  /// Under an open rating's poster, in place of the usual hint.
  ///
  /// In en, this message translates to:
  /// **'For a {rating} poster the answer places the film, not {rating}: the next poster comes from another rating.'**
  String postersOpenHint(String rating);

  /// When the rating posters run out.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No rating answered for {name}.} one{1 rating answered for {name}.} other{{count} ratings answered for {name}.}}'**
  String postersDone(int count, String name);

  /// On the rating posters when no rating is left to ask about.
  ///
  /// In en, this message translates to:
  /// **'Every rating in this library already has an answer for {name}.'**
  String postersNothingLeft(String name);

  /// Under the posters' last page.
  ///
  /// In en, this message translates to:
  /// **'The ruler shows them all and changes any of them. It changes only what Garfin suggests.'**
  String get postersDoneNote;

  /// Closes the rating posters.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get postersFinish;

  /// Title of the ruler page.
  ///
  /// In en, this message translates to:
  /// **'Ratings on a ruler'**
  String get ratingsRulerTitle;

  /// At the top of the ruler page.
  ///
  /// In en, this message translates to:
  /// **'Every rating found in your library, with how many titles carry it. Drag a chip to move it, or tap it.'**
  String get ratingsRulerLead;

  /// On the ruler, the label of a child's line.
  ///
  /// In en, this message translates to:
  /// **'{name} · up to {age}'**
  String ratingsRulerLine(String name, int age);

  /// On the ruler: heading over the ratings with no age.
  ///
  /// In en, this message translates to:
  /// **'Not placed yet'**
  String get ratingsNotPlaced;

  /// Under the ruler: how many titles in the library can be suggested to the child shown. Only suggested: nothing is given.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 title can be suggested for {name}} other{{count} titles can be suggested for {name}}}'**
  String ratingsSuggestable(int count, String name);

  /// Under the ruler, for a child with no line and no cap: nothing can be suggested yet.
  ///
  /// In en, this message translates to:
  /// **'{name} has no line yet: set a birth year or an age in Settings'**
  String ratingsRulerNoLine(String name);

  /// Settings section for the suggestions shown on each child's card on Kids.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get settingsSectionSuggestions;

  /// No description provided for @ratingsOpenNote.
  ///
  /// In en, this message translates to:
  /// **'TP only says no law restricts a film, not that it is made for children. A TP title is suggested only with a children\'s sign (a children\'s genre or library), until you place TP at an age.'**
  String get ratingsOpenNote;

  /// No description provided for @titleReadsHere.
  ///
  /// In en, this message translates to:
  /// **'How it reads here'**
  String get titleReadsHere;

  /// No description provided for @titleReadsLine.
  ///
  /// In en, this message translates to:
  /// **'{rating} · {reading}'**
  String titleReadsLine(String rating, String reading);

  /// No description provided for @titleReadsOpen.
  ///
  /// In en, this message translates to:
  /// **'all ages, only with a children\'s sign'**
  String get titleReadsOpen;

  /// No description provided for @titleReadsUnrated.
  ///
  /// In en, this message translates to:
  /// **'offered only with a children\'s sign'**
  String get titleReadsUnrated;

  /// No description provided for @titleReadsUnknown.
  ///
  /// In en, this message translates to:
  /// **'no age known here: left out of suggestions'**
  String get titleReadsUnknown;

  /// No description provided for @titleNoRating.
  ///
  /// In en, this message translates to:
  /// **'No rating'**
  String get titleNoRating;

  /// No description provided for @titleReadsPlaced.
  ///
  /// In en, this message translates to:
  /// **'placed here: {age}'**
  String titleReadsPlaced(String age);

  /// No description provided for @placeTitle.
  ///
  /// In en, this message translates to:
  /// **'Place this title'**
  String get placeTitle;

  /// No description provided for @placeTitleNote.
  ///
  /// In en, this message translates to:
  /// **'For this title only, for every child, kept on this phone. The server\'s limits still decide what a child can open.'**
  String get placeTitleNote;

  /// No description provided for @placeTitleHeading.
  ///
  /// In en, this message translates to:
  /// **'What age is {title} for?'**
  String placeTitleHeading(String title);

  /// How long a title set aside with Not now stays out of a child's suggestions. Opens a choice of 3 months, 6 months or 1 year.
  ///
  /// In en, this message translates to:
  /// **'“Not now” lasts'**
  String get settingsNotNowLasts;

  /// Opens the list of titles set aside for good, per child.
  ///
  /// In en, this message translates to:
  /// **'Titles not for a child'**
  String get settingsNotForList;

  /// Settings row, under Suggestions: opens the order of the kinds of suggestion.
  ///
  /// In en, this message translates to:
  /// **'Order of suggestions'**
  String get settingsSuggestionOrder;

  /// Under 'Order of suggestions' in Settings: the kind listed first.
  ///
  /// In en, this message translates to:
  /// **'{kind} first'**
  String settingsSuggestionOrderSub(String kind);

  /// At the top of 'Order of suggestions'.
  ///
  /// In en, this message translates to:
  /// **'Each child gets five suggestions at a time, taken in this order. Drag a kind to move it. Within a kind, the order stays as it is.'**
  String get settingsSuggestionOrderLead;

  /// On 'Order of suggestions': puts the kinds back in their first order.
  ///
  /// In en, this message translates to:
  /// **'Back to the default order'**
  String get settingsSuggestionOrderReset;

  /// A kind of suggestion: titles within the child's age.
  ///
  /// In en, this message translates to:
  /// **'Within their age'**
  String get suggestionGroupWithinAge;

  /// A kind of suggestion: titles up to two years above the child's age.
  ///
  /// In en, this message translates to:
  /// **'A bit above their age'**
  String get suggestionGroupAboveAge;

  /// A kind of suggestion: titles sharing a genre with one the child watched.
  ///
  /// In en, this message translates to:
  /// **'Same genre as what they watched'**
  String get suggestionGroupSameGenre;

  /// A kind of suggestion: titles with no age rating, with a children's sign.
  ///
  /// In en, this message translates to:
  /// **'No age rating'**
  String get suggestionGroupUnrated;

  /// Under 'Titles not for a child': how many, and where they are kept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None yet, kept on this phone} one{{count} title, kept on this phone} other{{count} titles, kept on this phone}}'**
  String settingsNotForCount(int count);

  /// Title of the page listing titles never suggested to a child.
  ///
  /// In en, this message translates to:
  /// **'Titles not for a child'**
  String get notForTitle;

  /// Explains the page, and that Undo is not giving.
  ///
  /// In en, this message translates to:
  /// **'These are never suggested to that child. Undo puts a title back among the suggestions; it doesn\'t give it.'**
  String get notForLead;

  /// Where these lists live: on this phone only, by design.
  ///
  /// In en, this message translates to:
  /// **'Kept on this phone. Another parent\'s phone has its own list.'**
  String get notForKeptHere;

  /// The page when every list is empty.
  ///
  /// In en, this message translates to:
  /// **'No titles set aside.'**
  String get notForEmpty;

  /// In place of a title the server no longer has.
  ///
  /// In en, this message translates to:
  /// **'No longer on the server'**
  String get notForGone;

  /// Light, dark or follow the phone.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Theme option: whatever the system is set to.
  ///
  /// In en, this message translates to:
  /// **'Follow the phone'**
  String get settingsThemeSystem;

  /// Theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Theme option, and the default.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Material You. Off means Garfin's own purple.
  ///
  /// In en, this message translates to:
  /// **'Use the phone\'s colours'**
  String get settingsDynamicColour;

  /// How many posters fit across the Library grid.
  ///
  /// In en, this message translates to:
  /// **'Poster size'**
  String get settingsPosterSize;

  /// Poster size option: fewest per row.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get settingsPosterLarge;

  /// Poster size option, and the default.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get settingsPosterRegular;

  /// Poster size option: most per row.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get settingsPosterSmall;

  /// The library grid's order: the setting's own row label.
  ///
  /// In en, this message translates to:
  /// **'Sort library by'**
  String get settingsLibrarySort;

  /// Sort option: when the title arrived in the library.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get settingsLibrarySortDateAdded;

  /// Sort option: when the title came out.
  ///
  /// In en, this message translates to:
  /// **'Release date'**
  String get settingsLibrarySortReleaseDate;

  /// Sort option: alphabetical, and what the app did before this setting existed.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsLibrarySortName;

  /// Spoken and shown for the direction arrow when the order is ascending.
  ///
  /// In en, this message translates to:
  /// **'Oldest and A first'**
  String get settingsLibrarySortAscending;

  /// Spoken and shown for the direction arrow when the order is descending.
  ///
  /// In en, this message translates to:
  /// **'Newest and Z first'**
  String get settingsLibrarySortDescending;

  /// The app version, on the About section.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// The licence line. Stays plain — docs/DECISIONS.md § Voice.
  ///
  /// In en, this message translates to:
  /// **'GPL-3.0-or-later. Garfin is free software, and comes with no warranty.'**
  String get settingsLicence;

  /// The non-affiliation line, required by BRANDING.md and kept plain.
  ///
  /// In en, this message translates to:
  /// **'Not affiliated with the Jellyfin project. Jellyfin is a trademark of Jellyfin, Inc.'**
  String get settingsNotAffiliated;

  /// Label for the repository address.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get settingsSource;

  /// Opens the short list: the packages this app chose to depend on, read from pubspec rather than guessed. The full built-in list stays one row below and is still the authoritative one.
  ///
  /// In en, this message translates to:
  /// **'Packages Garfin uses'**
  String get aboutOurPackages;

  /// Subtitle under the short list. Measured on the 0.2.0 release build: the full page lists 201 packages, almost all of it the Flutter engine's vendored C++. This says which of those were decisions anyone made.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} chosen here — the rest come with Flutter} other{{count} chosen here — the rest come with Flutter}}'**
  String aboutOurPackagesCount(int count);

  /// Opens Flutter's licence page, which lists every bundled package.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get settingsLicences;

  /// Shown when the item is a series. Measured on 10.11.11 (#53): the policy filter inherits from the series, so labelling it is enough for the child to reach every episode. Says what happens rather than promising anything, because it is a statement about the server's behaviour on a measured version.
  ///
  /// In en, this message translates to:
  /// **'Everything inside the series follows it — seasons and episodes included.'**
  String get assignSeriesNote;

  /// The tune button's tooltip, and the title of the sheet that opens every filter group at once.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filterAll;

  /// Clears every filter. Disabled when none is set.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// The unset option inside a filter group — no restriction on this one.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// Filter chip: film, series or collection. Shows this word when unset.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get filterType;

  /// Type filter value.
  ///
  /// In en, this message translates to:
  /// **'Films'**
  String get filterTypeMovie;

  /// Type filter value.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get filterTypeSeries;

  /// Type filter value.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get filterTypeCollection;

  /// Filter chip: the genre, from the server's own list. Hidden when the server indexes none.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get filterGenre;

  /// Filter chip: which ten years. Hidden when the server lists no production years.
  ///
  /// In en, this message translates to:
  /// **'Decade'**
  String get filterDecade;

  /// A decade as a label — 1990 becomes 1990s.
  ///
  /// In en, this message translates to:
  /// **'{decade}s'**
  String filterDecadeValue(int decade);

  /// The rating filter, shown only when a child with a rating cap is selected. Deliberately NOT 'what they can see': the server applies this as maxOfficialRating over the administrator's view, and measured, an unrated title passes every cap here while a child whose policy blocks unrated items cannot see it. Ground rule 4.
  ///
  /// In en, this message translates to:
  /// **'Within {name}\'s limit'**
  String filterWithinCap(String name);

  /// The number on the tune button's badge — how many filters are set. A string of nothing but the placeholder on purpose: it is a number, and numbers are formatted per locale, so it goes through the catalogue rather than through string interpolation.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String filterActiveCount(int count);

  /// The third navigation destination: what Garfin has written.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// Shown when Garfin has not written anything on this phone.
  ///
  /// In en, this message translates to:
  /// **'Nothing handed over yet.'**
  String get activityEmpty;

  /// The honesty note. Measured: Jellyfin records nothing for a metadata edit, so there is no history to read back — a log that looked complete would be worse than no log.
  ///
  /// In en, this message translates to:
  /// **'This is what Garfin did on this phone. Changes made in Jellyfin, or from another phone, aren\'t here.'**
  String get activityScope;

  /// An entry where the child gained access. By what it did to the child, never by what it did to the tag — ground rule 3.
  ///
  /// In en, this message translates to:
  /// **'Handed to {name}'**
  String activityHandedTo(String name);

  /// An entry where the child lost access.
  ///
  /// In en, this message translates to:
  /// **'Taken from {name}'**
  String activityTakenFrom(String name);

  /// Relative time, under a minute.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get activityJustNow;

  /// Relative time in minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String activityMinutesAgo(int count);

  /// Relative time in hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String activityHoursAgo(int count);

  /// Relative time in days, up to a week; older entries show a date.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Yesterday} other{{count} days ago}}'**
  String activityDaysAgo(int count);

  /// A collection entry: when it happened, and how many titles it covered. One entry per action, not per title.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{when} · {count} title} other{{when} · {count} titles}}'**
  String activityWhenCollection(String when, int count);

  /// Shown when the entry's child no longer has a shortlist Garfin can interpret. Ground rule 3 forbids guessing a verb, so the undo is refused rather than attempted.
  ///
  /// In en, this message translates to:
  /// **'That account isn\'t on the shortlist any more, so Garfin can\'t tell what undoing would mean.'**
  String get activityUndoUnknown;

  /// On a child's card: approve the Quick Connect code their device is showing, so they can sign in without ever knowing a password.
  ///
  /// In en, this message translates to:
  /// **'Sign in on a device'**
  String get deviceSignInAction;

  /// Title of the sheet that approves a Quick Connect code for this child.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} in on a device'**
  String deviceSignInTitle(String name);

  /// How to get a code. Plain instructions, no jargon about secrets or tokens.
  ///
  /// In en, this message translates to:
  /// **'On their device, open Jellyfin and choose Quick Connect. Type the six digits it shows here.'**
  String get deviceSignInHow;

  /// Label of the code field.
  ///
  /// In en, this message translates to:
  /// **'Six-digit code'**
  String get deviceSignInCodeLabel;

  /// Performs the approval, and confirms it in the dialog.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get deviceSignInApprove;

  /// Confirmation before approving — ground rule 6, because this mints a session on a device.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} in?'**
  String deviceSignInConfirmTitle(String name);

  /// Reads the code back before approving. A mistyped digit is the mistake most likely here, and the only one Garfin can help with.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String deviceSignInConfirmCode(String code);

  /// Measured: only the requesting device holds the secret, and no endpoint turns a code into device details. So this says plainly that nothing was verified, rather than implying Garfin checked.
  ///
  /// In en, this message translates to:
  /// **'Garfin can\'t check which device this code came from. Only approve a code you\'ve just seen on {name}\'s own screen.'**
  String deviceSignInUnverified(String name);

  /// Confirms the approval went through.
  ///
  /// In en, this message translates to:
  /// **'{name} is signed in on that device.'**
  String deviceSignInDone(Object name);

  /// Measured: a reused code and a userId that no longer exists both answer 500, so 'already used' is offered as the likely reason rather than asserted as fact.
  ///
  /// In en, this message translates to:
  /// **'The server wouldn\'t take that code. If it\'s already been used, ask for a fresh one on their device.'**
  String get errorQuickConnectRefused;

  /// Garfin's own refusal, not the server's. Measured: POST /QuickConnect/Authorize with an empty or all-zero userId answers 200 and signs the device in as the approving administrator — so an unusable id must stop the request rather than be sent.
  ///
  /// In en, this message translates to:
  /// **'Garfin doesn\'t have a usable account id for that child, so it hasn\'t approved anything. Refresh what Garfin has cached, in Settings, and try again.'**
  String get errorUnusableUserId;

  /// Shown when a child has no access schedule. Stated rather than left blank: no schedule means unrestricted hours, and a blank line would read as the opposite.
  ///
  /// In en, this message translates to:
  /// **'Can watch at any time of day.'**
  String get kidsScheduleNone;

  /// Wraps the windows with whose clock they are on. Measured: the API exposes the server's UTC instant and nothing about its offset, so Garfin cannot convert these into the phone's time and must not imply it has.
  ///
  /// In en, this message translates to:
  /// **'{windows} — the server\'s hours'**
  String kidsScheduleServerTime(String windows);

  /// One access window: the day or group of days, and the hours. Hours are 24-hour because they carry no date and no zone to hang an am/pm on.
  ///
  /// In en, this message translates to:
  /// **'{day} {start}–{end}'**
  String kidsScheduleWindow(String day, String start, String end);

  /// Jellyfin's `Everyday` — one of three convenience values beside the seven days, and the one a parent most often picks.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get kidsScheduleEveryday;

  /// Jellyfin's `Weekday` convenience value.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get kidsScheduleWeekday;

  /// Jellyfin's `Weekend` convenience value.
  ///
  /// In en, this message translates to:
  /// **'Weekends'**
  String get kidsScheduleWeekend;

  /// Measured: outside the window the approval and the exchange both succeed, and the session then answers 403 on every request until the hours begin. Garfin cannot tell whether now is inside the window — the server's offset is not exposed — so this says what happens rather than predicting which case applies.
  ///
  /// In en, this message translates to:
  /// **'{name} has set hours. Approving outside them works, but their device won\'t until their hours start.'**
  String deviceSignInOutsideHours(String name);

  /// Heading above the live sessions on the Kids screen. Shown only when there are any.
  ///
  /// In en, this message translates to:
  /// **'Signed in now'**
  String get sessionsHeading;

  /// Which device a child is signed in on.
  ///
  /// In en, this message translates to:
  /// **'on {device}'**
  String sessionsOn(String device);

  /// What is playing on that session.
  ///
  /// In en, this message translates to:
  /// **'Watching {title}'**
  String sessionsWatching(String title);

  /// Playback is paused. A distinct fact from watching, and the server reports it.
  ///
  /// In en, this message translates to:
  /// **'Paused — {title}'**
  String sessionsPaused(String title);

  /// Signed in but not watching anything — the ordinary case, and NowPlayingItem is simply absent.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get sessionsNotPlaying;

  /// The kindest first move: put a line of text on the child's screen.
  ///
  /// In en, this message translates to:
  /// **'Send a message'**
  String get sessionsMessage;

  /// Placeholder in the message field — an example, not a default.
  ///
  /// In en, this message translates to:
  /// **'Ten more minutes'**
  String get sessionsMessageHint;

  /// Sends the typed message.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sessionsMessageSend;

  /// Deliberately 'sent', not 'shown'. Measured: the server answers 204 even for a session that cannot display anything, so acceptance is all Garfin can honestly report.
  ///
  /// In en, this message translates to:
  /// **'Sent to {device}.'**
  String sessionsMessageSent(String device);

  /// Stops the film and leaves them signed in.
  ///
  /// In en, this message translates to:
  /// **'Stop playback'**
  String get sessionsStop;

  /// Ground rule 6: disruptive, so it is confirmed.
  ///
  /// In en, this message translates to:
  /// **'Stop what {name} is watching?'**
  String sessionsStopConfirm(String name);

  /// 'Asked', for the same reason as sent: a 204 is the server accepting the command, not the client obeying it. Since #70 this is what the toast says while the read-back is in flight, replaced by sessionsStopStopped or sessionsStopIgnored once /Sessions has been asked.
  ///
  /// In en, this message translates to:
  /// **'Asked {device} to stop.'**
  String sessionsStopSent(Object device);

  /// Read back from /Sessions a few seconds later (#70): the session is there and nothing is playing on it, or the session is gone. The one thing the old copy could never say.
  ///
  /// In en, this message translates to:
  /// **'{device} stopped playing.'**
  String sessionsStopStopped(String device);

  /// Read back from /Sessions a few seconds later (#70): the command was accepted and the client did not act on it. Says the fact rather than blaming the client, because a session that moved to a different title reaches this branch too. No advice attached — there is nothing over this API that would make it obey.
  ///
  /// In en, this message translates to:
  /// **'Asked {device} to stop, but it\'s still playing.'**
  String sessionsStopIgnored(String device);

  /// Revokes the device's token, signing that device out.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get sessionsEnd;

  /// Ground rule 6. Names the device as well as the child, because a child may have several.
  ///
  /// In en, this message translates to:
  /// **'Sign {name} out of {device}?'**
  String sessionsEndConfirm(String name, String device);

  /// What ending a session does, in the order it does it: the stop command first, then the revoke. Both limits are measured and neither is softened into 'may' -- a client that does not honour remote commands keeps playing, and the media path is not token-gated so the revoke cannot interrupt it; and a client holding saved credentials re-authenticates on its own. See docs/JELLYFIN-API.md.
  ///
  /// In en, this message translates to:
  /// **'Garfin asks the device to stop playing, then signs it out. A device that ignores the request keeps playing, and one that kept its sign-in details can sign itself back in.'**
  String get sessionsEndExplain;

  /// The confirmation body when SupportsRemoteControl is false. End is still offered because the revoke genuinely works, but it must not promise the film stops -- the stop command would not be honoured and the stream is not token-gated.
  ///
  /// In en, this message translates to:
  /// **'This device doesn\'t accept remote commands, so signing it out will not stop the film. It keeps playing, and a device that kept its sign-in details can sign itself back in.'**
  String get sessionsEndExplainUncontrollable;

  /// Confirms the revoke, which unlike the other two commands the server really did do — the token stops working. Since #70 it is also the sentence that stays when the read-back finds no session for that device, which is the ordinary case.
  ///
  /// In en, this message translates to:
  /// **'{device} is signed out.'**
  String sessionsEnded(String device);

  /// Read back from /Sessions a few seconds later (#70): a client holding saved credentials re-authenticates, and because sessions are keyed by device the new one wears the same name. Without this the list looks unchanged and the parent concludes the button did nothing.
  ///
  /// In en, this message translates to:
  /// **'{device} signed out, then signed straight back in.'**
  String sessionsEndReturned(String device);

  /// Both halves of what End is for, confirmed by two read-backs. Only said when the stop was verified, never inferred from the command being accepted.
  ///
  /// In en, this message translates to:
  /// **'{device} stopped playing and is signed out.'**
  String sessionsEndStoppedAndOut(String device);

  /// The revoke held and the client ignored the stop. The important one: without it the parent reads a vanished card as a stopped film.
  ///
  /// In en, this message translates to:
  /// **'{device} is signed out, but it\'s still playing.'**
  String sessionsEndOutStillPlaying(String device);

  /// The stop was honoured but the device re-authenticated with saved credentials, so the Quick Connect requirement did not hold.
  ///
  /// In en, this message translates to:
  /// **'{device} stopped playing, then signed straight back in.'**
  String sessionsEndStoppedThenReturned(String device);

  /// Neither half achieved. Said plainly rather than left to the parent to notice from a card that looks unchanged.
  ///
  /// In en, this message translates to:
  /// **'{device} signed straight back in, and it\'s still playing.'**
  String sessionsEndReturnedStillPlaying(String device);

  /// Shown when SupportsRemoteControl is false. Worded as the device's own claim, because that is what the flag is: Stop stays offered beside it, and the read-back says whether a command was obeyed. Measured: the message and stop commands answer 204 anyway, so without this the parent would be told something was sent to a device that may not act on it. It does not offer End as the way round, because the revoke does not stop playback either.
  ///
  /// In en, this message translates to:
  /// **'This device says it doesn\'t accept remote commands. Signing it out won\'t stop what\'s playing.'**
  String get sessionsUncontrollable;

  /// Placeholder in the library search field (#73). 'Titles' rather than 'library', because the server matches the title and nothing else — measured: not the overview, the cast, tags or genres.
  ///
  /// In en, this message translates to:
  /// **'Search titles'**
  String get librarySearchHint;

  /// Tooltip on the selector at the left of the library search field, which chooses which field the typed term is matched against.
  ///
  /// In en, this message translates to:
  /// **'What to search'**
  String get librarySearchScope;

  /// Search-scope option: match the film's title. The default, so a parent who never opens this menu gets the behaviour that existed before the menu did.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get librarySearchScopeTitle;

  /// Search-scope option: match anyone credited. Named for what the server does rather than what a parent hoped for — bare person= matches every credit, and narrowing it to actors works only on Jellyfin 12.0.0, so 'Actor' would mean two different things depending on the server.
  ///
  /// In en, this message translates to:
  /// **'Cast & crew'**
  String get librarySearchScopeCastAndCrew;

  /// Search-scope option: match the production studio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get librarySearchScopeStudio;

  /// Placeholder in the library search field while the Cast & crew scope is selected.
  ///
  /// In en, this message translates to:
  /// **'Search cast & crew'**
  String get librarySearchHintCastAndCrew;

  /// Placeholder in the library search field while the Studio scope is selected.
  ///
  /// In en, this message translates to:
  /// **'Search studios'**
  String get librarySearchHintStudio;

  /// Tooltip on the x inside the search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get librarySearchClear;

  /// Top bar of the About screen (#66), reached from Settings.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// Button. One call to GitHub per press, never automatic — the copy says 'check', not 'checking automatically', because the distinction is the point.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get aboutCheckUpdates;

  /// Result: a newer release exists. Shows GitHub's own tag verbatim so it matches the releases page.
  ///
  /// In en, this message translates to:
  /// **'{tag} is available'**
  String aboutUpdateAvailable(Object tag);

  /// Result: asked, answered, nothing newer.
  ///
  /// In en, this message translates to:
  /// **'Garfin is up to date'**
  String get aboutUpdateUpToDate;

  /// Result: the repository has releases turned on but nothing published. True of Garfin itself until the first one ships, so it is not phrased as a failure.
  ///
  /// In en, this message translates to:
  /// **'No releases published yet'**
  String get aboutUpdateNone;

  /// Result: 60 anonymous requests an hour per address, measured. A parent pressing a button will not see this; a shared connection might.
  ///
  /// In en, this message translates to:
  /// **'GitHub is rate-limiting this connection. Try again in a while.'**
  String get aboutUpdateRateLimited;

  /// Result: the request never arrived. Distinct from a bad answer, because the fix is different — this one is the network.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach GitHub.'**
  String get aboutUpdateOffline;

  /// Result: it arrived and made no sense. Says what happened rather than blaming the network.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read GitHub\'s answer.'**
  String get aboutUpdateFailed;

  /// Action on the update-available notice: opens that release's page.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get aboutOpenRelease;

  /// Section heading on the About screen.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get aboutSectionLinks;

  /// Section heading on the About screen.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get aboutSectionLicences;

  /// Link to the docs/ folder in the repository.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get aboutDocs;

  /// Link to the issue tracker.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get aboutIssues;

  /// Link to the releases page, where the APKs are.
  ///
  /// In en, this message translates to:
  /// **'Releases'**
  String get aboutReleases;

  /// Link to the project's Ko-fi page, where people can support its development. Ko-fi is a name: keep it.
  ///
  /// In en, this message translates to:
  /// **'Support on Ko-fi'**
  String get aboutSupport;

  /// Under the Ko-fi link on About: what support pays for. The maintainer's own wording; Claude is the name of an AI assistant, keep it.
  ///
  /// In en, this message translates to:
  /// **'Support pays for test devices, infrastructure and Claude. Mostly, it buys a good coffee and keeps the motivation going for the next projects.'**
  String get aboutSupportPays;

  /// The one-time thank-you card on the Kids screen, shown once after the parent's 50th change. A tag change is one title given to or taken from one child.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Garfin has saved {count} tag change for you. If it\'s useful, a coffee helps.} other{Garfin has saved {count} tag changes for you. If it\'s useful, a coffee helps.}}'**
  String supportCardBody(int count);

  /// Closes the one-time support card. It does not come back.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get supportCardLater;

  /// Shown when no app on the phone would take an https intent, which is rare but not impossible.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that link.'**
  String get aboutOpenFailed;

  /// Settings tile that opens the About screen. Replaces the four tiles that used to be the About section.
  ///
  /// In en, this message translates to:
  /// **'About Garfin'**
  String get settingsAbout;

  /// The one-time unlock question, asked right after the first sign-in (#69) — the first moment at which Garfin holds anything worth asking about.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint before opening Garfin?'**
  String get unlockChoiceTitle;

  /// Why the gate exists, in the present tense, at the moment it becomes true. Says what the app holds rather than making a promise about safety — docs/DECISIONS.md § Voice bans 'safe', 'protected' and 'secure'.
  ///
  /// In en, this message translates to:
  /// **'Garfin stays signed in to your server as an administrator. This is the phone you hand to your children, so it can ask who you are before it opens.'**
  String get unlockChoiceBody;

  /// The setting has always existed; before this it lived behind the prompt it controls.
  ///
  /// In en, this message translates to:
  /// **'You can change this any time in Settings.'**
  String get unlockChoiceChangeable;

  /// Turns the gate on. The default, and the first button.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get unlockChoiceAsk;

  /// Turns the gate off. Not 'never': Settings can turn it back on, and the wording should not imply the choice is final.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get unlockChoiceNotNow;

  /// The assign toast before the verified count lands (#68). The write is done in ~18ms; the count takes as long as the child's visible library is large. True on its own, not a placeholder.
  ///
  /// In en, this message translates to:
  /// **'Shared with {name}'**
  String assignDonePendingAdded(Object name);

  /// The same moment, for a removal. Separate string because 'Shared with' is a lie about a removal and both directions reach this toast.
  ///
  /// In en, this message translates to:
  /// **'Taken back from {name}'**
  String assignDonePendingRemoved(Object name);

  /// A diff that gives to one child and takes from another — DiffDirection.mixed. No name, because there is more than one and nothing directional can be said.
  ///
  /// In en, this message translates to:
  /// **'Changes applied'**
  String get assignDonePendingMixed;

  /// The two-pane library's panel before anything is picked (#95). The panel is always on screen at tablet widths so that picking a title does not re-flow the grid, which means it needs something to say when it is empty. Describes what the space is for rather than instructing — and says 'would change', because ground rule 1 means nothing is written until Apply.
  ///
  /// In en, this message translates to:
  /// **'Pick a title, and what giving it would change appears here.'**
  String get assignPanelEmpty;

  /// Shown when a set holds given members while the container is not in the openable state. Offered, never applied automatically: it is a write, and ground rule 5 says a write is the parent's to make.
  ///
  /// In en, this message translates to:
  /// **'{name} has titles from this collection, but not the collection itself — so it does not appear in their library and those titles arrive loose.'**
  String collectionRepairLoose(String name);

  /// One tap, idempotent. Writes only the container, never the members.
  ///
  /// In en, this message translates to:
  /// **'Show them the collection'**
  String get collectionRepairAction;

  /// A set's state for an allow-list child, on the collection screen and on each row of a set's write preview (#107). Says the set is untouched for them without claiming anything about what they can see — that is the server's answer, and ground rule 4 forbids computing it here.
  ///
  /// In en, this message translates to:
  /// **'Nothing here is {name}\'s yet'**
  String collectionGivenNone(String name);

  /// The state #107 exists for: part of a set handed over, which nothing on any screen used to say. A count of *labels*, never of what the child can see — a rating cap can hide a labelled title, so this sentence and 'sees N of M' are different facts and never share a line.
  ///
  /// In en, this message translates to:
  /// **'{given} of {total} given to {name}'**
  String collectionGivenSome(int given, int total, String name);

  /// The short count beside a collection's title: titles given to this child out of the whole set, e.g. 3/5.
  ///
  /// In en, this message translates to:
  /// **'{given}/{total}'**
  String collectionGivenFraction(int given, int total);

  /// The whole set. Its own string rather than a plural of the partial one, because 'All 8' is the sentence a parent is looking for and '8 of 8' reads like a coincidence.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, one{The {total} title given to {name}} other{All {total} given to {name}}}'**
  String collectionGivenAll(int total, String name);

  /// The same three states for a block-list child, where the identical label means the opposite (ground rule 3). One count with one verb would be exactly backwards for every child in that mode, and nothing on screen would look wrong.
  ///
  /// In en, this message translates to:
  /// **'Nothing here is kept from {name}'**
  String collectionKeptNone(String name);

  /// Block mode: the label withholds rather than gives. Same count, opposite verb.
  ///
  /// In en, this message translates to:
  /// **'{kept} of {total} kept from {name}'**
  String collectionKeptSome(int kept, int total, String name);

  /// Block mode, whole set.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, one{The {total} title kept from {name}} other{All {total} kept from {name}}}'**
  String collectionKeptAll(int total, String name);
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
