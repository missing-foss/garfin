// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Garfin';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get serverStepTitle => 'Which server?';

  @override
  String get serverAddressLabel => 'Server address';

  @override
  String get serverAddressHint => 'http://jellyfin.local:8096';

  @override
  String get serverAddressHelp => 'Garfin remembers this, so you only type it once.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get changeServerLabel => 'Change server';

  @override
  String get signInMethodQuickConnect => 'Quick Connect';

  @override
  String get signInMethodPassword => 'Password';

  @override
  String get quickConnectStarting => 'Asking the server for a code…';

  @override
  String get quickConnectHowTo => 'Open Jellyfin on any device, go to Quick Connect, and enter this code.';

  @override
  String get quickConnectWaiting => 'Waiting for the code to be approved…';

  @override
  String get quickConnectNewCode => 'Get a new code';

  @override
  String get usernameLabel => 'Username';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordShowTooltip => 'Show password';

  @override
  String get passwordHideTooltip => 'Hide password';

  @override
  String get signInAction => 'Sign in';

  @override
  String signedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String connectedTo(String server) {
    return 'Connected to $server';
  }

  @override
  String get signOutAction => 'Sign out';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmBody =>
      'This phone forgets your Jellyfin sign-in and asks the server to stop accepting it. To use Garfin again, you\'ll sign in again or pair this phone with Quick Connect.';

  @override
  String get homeNextUpBody => 'Sign-in is done. The Kids and Library screens come next.';

  @override
  String get offlineNotice => 'Garfin can\'t reach the server right now. This is what it already knew.';

  @override
  String get noticeCredentialsDropped =>
      'That address had a username and password in it. Garfin removed them — it can\'t sign in through a server that sits behind its own separate login.';

  @override
  String get errorMalformedServerAddress =>
      'That doesn\'t look like a web address. Try something like http://jellyfin.local:8096';

  @override
  String errorUnreachable(String server) {
    return 'Garfin couldn\'t reach $server. Check the address, and that this phone is on the same network.';
  }

  @override
  String get errorTimeout => 'The server didn\'t answer in time. Try again.';

  @override
  String get errorUntrustedCertificate =>
      'This phone doesn\'t trust the server\'s certificate. On your home network, use its http:// address, or install the server\'s certificate on this phone.';

  @override
  String get errorUnauthorized => 'That username or password didn\'t match.';

  @override
  String get errorForbidden => 'That account isn\'t allowed to do this on the server.';

  @override
  String get errorNotFound => 'Something answered at that address, but it wasn\'t Jellyfin.';

  @override
  String errorMoved(String address) {
    return 'This server has moved to $address. Sign in with that address instead.';
  }

  @override
  String get errorMovedNoAddress => 'This server has moved, but didn\'t say where. Check its address.';

  @override
  String get errorServer => 'The server ran into a problem. Try again in a moment.';

  @override
  String get errorQuickConnectExpired => 'That code ran out. Ask for a new one.';

  @override
  String get errorQuickConnectUnavailable => 'Quick Connect is switched off on this server. Use a password instead.';

  @override
  String errorNotAdministrator(String name) {
    return '$name isn\'t an administrator on this server. Garfin reads and edits every account\'s shortlist, so it needs an admin account. Sign in with one.';
  }

  @override
  String get errorCancelled => 'That was stopped before it finished.';

  @override
  String get unlockPromptReason => 'Unlock Garfin';

  @override
  String get unlockTitle => 'Garfin is locked';

  @override
  String get unlockBody => 'Garfin signs in to Jellyfin as an admin, so it asks who you are before it opens.';

  @override
  String get unlockAction => 'Unlock';

  @override
  String get unlockFailed => 'That didn\'t match. Try again.';

  @override
  String get unlockCancelled => 'That was cancelled. Tap Unlock when you\'re ready.';

  @override
  String get unlockTooManyTries => 'Too many tries. Wait a moment, then try again.';

  @override
  String get unlockUsePinInstead => 'Too many fingerprint tries. Use your device PIN or pattern.';

  @override
  String get unlockError => 'The phone couldn\'t ask for that just now. Try again.';

  @override
  String get unlockCannotEnforce =>
      'This phone has no PIN, pattern or fingerprint set, so Garfin can\'t ask for one. Set one up in the phone\'s settings if you\'d like Garfin to ask.';

  @override
  String get unlockContinue => 'Continue';

  @override
  String get settingsUnlockTitle => 'Unlock';

  @override
  String get settingsUnlockRequire => 'Ask when Garfin opens';

  @override
  String get settingsUnlockRequireSubtitle => 'Garfin holds an admin sign-in to your Jellyfin server.';

  @override
  String get settingsAllowScreenshots => 'Allow screenshots';

  @override
  String get settingsAllowScreenshotsSubtitle =>
      'Off by default: screenshots, screen recording and mirroring are all blocked.';

  @override
  String get settingsAllowScreenshotsCost =>
      'On this version of Android, turning this on also lets the recent-apps preview keep a picture of the screen after Garfin locks.';

  @override
  String get settingsUnlockTimeout => 'Ask again after';

  @override
  String get settingsUnlockTimeoutSubtitle => 'How long Garfin can sit in the background before it asks again.';

  @override
  String get unlockTimeoutImmediate => 'Straight away';

  @override
  String unlockTimeoutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes', one: '1 minute');
    return '$_temp0';
  }

  @override
  String get kidsTitle => 'Kids';

  @override
  String get kidsWelcomeNoneHeading => 'Nobody to look after yet';

  @override
  String get kidsWelcomeNoneBody =>
      'Garfin looks after children who already have a shortlist on your Jellyfin server. Set one up for a child\'s account there, and they will appear here.';

  @override
  String get kidsWelcomeNoneLink => 'How parental controls work in Jellyfin';

  @override
  String get kidsLabelClashHeading => 'Labels worth changing';

  @override
  String kidsLabelClashSame(String names, String labels) {
    return '$names have labels Jellyfin can read as the same one: $labels. While it does, what you give one of them reaches the others. Labels that differ by more than punctuation or an accent keep their lists apart.';
  }

  @override
  String kidsLabelClashCrossing(String names, String labels) {
    return '$names have labels Jellyfin can read as the same one: $labels. One list hands titles out and the other holds them back, so while it does, giving one child a film hides it from the other. Labels that differ by more than punctuation or an accent keep them apart.';
  }

  @override
  String get kidsModeConflictingDetail =>
      'This account has a shortlist and a blocklist at the same time. Sort it out in Jellyfin — Garfin can\'t tell which one you meant.';

  @override
  String kidsAgeYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(years, locale: localeName, other: '$years years old', one: '$years year old');
    return '$_temp0';
  }

  @override
  String get kidsAgeUnknown => 'Add a birth year';

  @override
  String get kidsAgeEditHint => 'Change the birth year';

  @override
  String kidsRatingCap(String rating) {
    return 'Up to $rating';
  }

  @override
  String kidsRatingCapValue(int value) {
    return 'Rating limit $value';
  }

  @override
  String kidsRatingCapPair(int value, int sub) {
    return 'Rating limit $value/$sub';
  }

  @override
  String get kidsRatingCapNone => 'No rating limit';

  @override
  String kidsLibrariesSection(String name) {
    return '$name has access to';
  }

  @override
  String kidsSuggestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions',
      one: '$count suggestion',
    );
    return '$_temp0';
  }

  @override
  String kidsSuggestionsSection(String name) {
    return 'Suggestions for $name';
  }

  @override
  String kidsSuggestionsLead(String name) {
    return 'From your server, within $name\'s rating limit, not shared with $name yet.';
  }

  @override
  String kidsSuggestionsLeadAge(String name) {
    return 'From your server, suitable for $name\'s age, not shared with $name yet.';
  }

  @override
  String get kidsSuggestionsNeedLimit => 'Set an age limit or birth year to get suggestions.';

  @override
  String get kidsSuggestionsFilms => 'Films';

  @override
  String get kidsSuggestionsSeries => 'Series';

  @override
  String get kidsSuggestionsBoth => 'Both';

  @override
  String get kidsSuggestionKindFilm => 'Film';

  @override
  String get kidsSuggestionKindSeries => 'Series';

  @override
  String kidsSuggestionWhyWatched(String title, String name) {
    return 'Same genre as $title, which $name watched';
  }

  @override
  String get kidsSuggestionWhyNew => 'New on the server';

  @override
  String kidsSuggestionWhyRated(String rating) {
    return 'Rated $rating on the server';
  }

  @override
  String kidsSuggestionWhySet(String set, String name) {
    return 'Part of $set, which $name has started';
  }

  @override
  String kidsSuggestionWhyWithinAge(String name) {
    return 'Within $name’s age, not seen yet';
  }

  @override
  String kidsSuggestionWhyAboveAge(String name, int age) {
    return 'A bit above $name’s age ($age+)';
  }

  @override
  String get kidsSuggestionWhyNoRating => 'No age rating: check before adding';

  @override
  String get kidsSuggestionMore => 'Suggest more';

  @override
  String get kidsSuggestionShow => 'Show suggestions';

  @override
  String kidsSuggestionRefresh(String name) {
    return 'New suggestions for $name';
  }

  @override
  String get kidsSuggestionUpdated => 'Suggestions updated';

  @override
  String kidsSuggestionEmptyTitle(String name) {
    return 'Nothing new for $name';
  }

  @override
  String kidsSuggestionEmptyBody(String name) {
    return '$name can already see every title within their age on the server, or it’s set aside.';
  }

  @override
  String kidsSuggestionSetAside(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Set aside: $count');
    return '$_temp0';
  }

  @override
  String get kidsSuggestionAdd => 'Add';

  @override
  String get kidsSuggestionNotNow => 'Not now';

  @override
  String kidsSuggestionNotFor(String name) {
    return 'Not for $name';
  }

  @override
  String kidsSuggestionHidden(String period) {
    return 'Hidden for $period';
  }

  @override
  String kidsSuggestionNever(String name) {
    return 'Won\'t be suggested to $name again';
  }

  @override
  String get suggestionsPeriodThreeMonths => '3 months';

  @override
  String get suggestionsPeriodSixMonths => '6 months';

  @override
  String get suggestionsPeriodOneYear => '1 year';

  @override
  String get kidsLabelsAllow => 'Shortlist based on these labels:';

  @override
  String get kidsLabelsBlock => 'Blocklist based on these labels:';

  @override
  String kidsServerSection(String name) {
    return 'Parental controls for $name';
  }

  @override
  String get kidsServerExplainAction => 'What is set in Jellyfin?';

  @override
  String kidsServerExplainMode(String name) {
    return 'Garfin adds and removes titles from $name\'s list. The list itself — and whether it is a shortlist or a blocklist — is set in Jellyfin.';
  }

  @override
  String kidsServerExplainPolicy(Object name) {
    return 'The rating limit and the hours are $name\'s Jellyfin settings. Garfin reads them and never writes them.';
  }

  @override
  String kidsServerExplainWhere(String name) {
    return 'To change them, open Jellyfin and go to Dashboard → Users → $name → Parental Control.';
  }

  @override
  String kidsServerExplainApps(String name) {
    return 'All of this follows $name into every app signed in as $name, on the TV as on a phone. A TV app\'s own kids mode is a lock, not a filter: turn it on while the app is signed in as $name, never as you. On a TV, keep only $name\'s account in the app, or give the others a PIN.';
  }

  @override
  String get kidsServerExplainBirthYear =>
      'The age above is not one of them. Jellyfin stores no birth year, so Garfin keeps the one you enter on this phone, and it only shapes the hints on the Library screen.';

  @override
  String get kidsBirthYearTitle => 'Birth year';

  @override
  String get kidsBirthYearHelp => 'Jellyfin doesn\'t store this, so Garfin keeps it on this phone. The year is enough.';

  @override
  String kidsBirthYearInvalid(int min, int max) {
    return 'Enter a year between $min and $max.';
  }

  @override
  String get kidsBirthYearClear => 'Remove';

  @override
  String kidsPickThisChild(String name) {
    return 'Pick $name and open the library';
  }

  @override
  String get kidsEmpty => 'No accounts on this server yet.';

  @override
  String get kidsRetry => 'Try again';

  @override
  String get saveAction => 'Save';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get libraryTitle => 'Library';

  @override
  String libraryPickingForName(String name) {
    return 'Picking for $name';
  }

  @override
  String get libraryPickingFor => 'Picking for';

  @override
  String get libraryEveryone => 'Everyone';

  @override
  String libraryNotYetGiven(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles $name hasn\'t got yet',
      one: '$count title $name hasn\'t got yet',
    );
    return '$_temp0';
  }

  @override
  String libraryWithheld(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles kept from $name',
      one: '$count title kept from $name',
    );
    return '$_temp0';
  }

  @override
  String libraryResultByRelevance(String line) {
    return '$line · sorted by relevance';
  }

  @override
  String libraryItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titles', one: '$count title');
    return '$_temp0';
  }

  @override
  String get libraryShowToGive => 'Show what\'s left to give';

  @override
  String libraryNothingGiven(String name) {
    return '$name can\'t see anything here yet.';
  }

  @override
  String get libraryShowShared => 'Show shared';

  @override
  String get libraryHideShared => 'Hide shared';

  @override
  String get libraryEmpty => 'Nothing here yet.';

  @override
  String get libraryNoMatches => 'Nothing here matches these filters.';

  @override
  String libraryNoMatchesFor(String query) {
    return 'Nothing here matches “$query”.';
  }

  @override
  String libraryNothingLeft(String name) {
    return '$name has everything already.';
  }

  @override
  String get libraryBadgeGiven => 'Given';

  @override
  String get libraryBadgeBlocked => 'Blocked';

  @override
  String get libraryBadgeHeldBack => 'Held back';

  @override
  String libraryHeldBackExplanation(String name) {
    return '$name has this, but the server isn\'t showing it to them. Their age limit is the usual reason.';
  }

  @override
  String libraryCollectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titles', one: '$count title');
    return '$_temp0';
  }

  @override
  String libraryEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count episodes', one: '$count episode');
    return '$_temp0';
  }

  @override
  String librarySemanticSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Series, $count episodes',
      one: 'Series, $count episode',
    );
    return '$_temp0';
  }

  @override
  String get librarySemanticSeriesAlone => 'Series';

  @override
  String librarySemanticCollection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collection, $count titles',
      one: 'Collection, $count title',
    );
    return '$_temp0';
  }

  @override
  String get librarySemanticCollectionAlone => 'Collection';

  @override
  String collectionTitleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles in this collection',
      one: '$count title in this collection',
    );
    return '$_temp0';
  }

  @override
  String get collectionGiveWholeSet => 'Give the whole set';

  @override
  String get collectionEmpty => 'Nothing in this collection.';

  @override
  String libraryHolders(String names) {
    return 'Given to $names';
  }

  @override
  String libraryHoldersMore(int count) {
    return '+$count';
  }

  @override
  String get libraryRetry => 'Try again';

  @override
  String libraryHintAboveAge(String name) {
    return 'Above $name\'s age';
  }

  @override
  String get libraryHintUnknownAge => 'No age rating';

  @override
  String get detailCountry => 'Country';

  @override
  String get librarySearchInCollection => 'Contains a match';

  @override
  String get detailRating => 'Rating';

  @override
  String detailRatingWithCountry(String rating, String country) {
    return '$rating ($country)';
  }

  @override
  String get detailAudience => 'Audience';

  @override
  String get detailCritics => 'Critics';

  @override
  String detailGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Genres', one: 'Genre');
    return '$_temp0';
  }

  @override
  String detailStudios(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Studios', one: 'Studio');
    return '$_temp0';
  }

  @override
  String get assignTitle => 'Who gets this?';

  @override
  String get libraryTileAssignHint => 'Choose who gets it';

  @override
  String get libraryTileOpenHint => 'Open the collection';

  @override
  String assignSees(String name, int visible, int total) {
    return '$name sees $visible of $total';
  }

  @override
  String get assignChangesHeading => 'About to change';

  @override
  String assignWillGive(String name) {
    return 'Give to $name';
  }

  @override
  String assignWillTake(String name) {
    return 'Take from $name';
  }

  @override
  String get assignApply => 'Apply';

  @override
  String assignLastItemTitle(String name) {
    return '$name would see nothing';
  }

  @override
  String assignLastItemBody(Object name) {
    return 'This is the last thing labelled for $name. Take it away and their list matches nothing, so they\'ll see an empty library rather than everything.';
  }

  @override
  String get assignLastItemConfirm => 'Take it anyway';

  @override
  String assignResult(String name, int visible, int total) {
    return '$name now sees $visible of $total';
  }

  @override
  String get assignUndo => 'Undo';

  @override
  String get assignUndone => 'Put back';

  @override
  String get assignNoChildren => 'No children have a shortlist set up yet.';

  @override
  String assignCollectionNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Labels land on all $count titles inside, and on the collection itself.',
      one: 'Labels land on the $count title inside, and on the collection itself.',
    );
    return '$_temp0';
  }

  @override
  String assignPartOfSet(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Part of $name — $count titles in the set.',
      one: 'Part of $name — $count title in the set.',
    );
    return '$_temp0';
  }

  @override
  String get assignSetTogetherTitle => 'Keep the set together?';

  @override
  String assignSetTogetherBody(String title, String name) {
    return '$title is part of $name. The rest of the set can go at the same time.';
  }

  @override
  String assignSetTogetherSetAppears(String name) {
    return 'Either way $name appears in their library, holding what you have given from it.';
  }

  @override
  String get assignSetTogetherJustThis => 'Just this one';

  @override
  String assignSetTogetherAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'All $count', one: 'The $count');
    return '$_temp0';
  }

  @override
  String assignBatchPartial(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total titles changed.',
      one: '$done of $total title changed.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count titles changed, but the collection itself didn\'t.',
      one: 'The $count title changed, but the collection itself didn\'t.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncompleteAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count titles are labelled, but the collection itself isn\'t. The films are there; the set isn\'t.',
      one: 'The $count title is labelled, but the collection itself isn\'t. The film is there; the set isn\'t.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncompleteRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'All $count titles are unlabelled, but the collection itself still is. The films are gone; the set is still there, and it will look empty.',
      one:
          'The $count title is unlabelled, but the collection itself still is. The film is gone; the set is still there, and it will look empty.',
    );
    return '$_temp0';
  }

  @override
  String get assignBatchPutBack => 'Put it all back';

  @override
  String get assignBatchFinish => 'Finish the rest';

  @override
  String get assignBatchRemoveAll => 'Remove all';

  @override
  String assignBatchPreflightFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing was changed. $count titles in this set couldn\'t be read, so Garfin left the whole set alone.',
      one: 'Nothing was changed. $count title in this set couldn\'t be read, so Garfin left the whole set alone.',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionServer => 'Server';

  @override
  String get settingsSectionLabels => 'Labels';

  @override
  String get settingsSectionPicking => 'Picking';

  @override
  String get settingsSectionLooks => 'Looks';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsRefreshCache => 'Refresh what Garfin has cached';

  @override
  String get settingsRefreshCacheDone => 'Asking the server again';

  @override
  String get settingsCollectionPrompt => 'When a title belongs to a collection';

  @override
  String get settingsCollectionPromptAsk => 'Ask each time';

  @override
  String get settingsCollectionPromptAlways => 'Hand over the whole set';

  @override
  String get settingsCollectionPromptNever => 'Just the one title';

  @override
  String get settingsRefreshAfterWrite => 'Refresh the title after labelling it';

  @override
  String get settingsRefreshAfterWriteSubtitle => 'Slower. Makes the change show up in Jellyfin straight away.';

  @override
  String get settingsHideShared => 'Hide what a child already has';

  @override
  String get settingsSectionRatings => 'Age ratings';

  @override
  String get ratingsHowRead => 'How ratings read here';

  @override
  String get ratingsNew => 'NEW';

  @override
  String ratingsHouseholdSub(String ratings, String toPlace) {
    return 'Household table · $ratings · $toPlace';
  }

  @override
  String ratingsHouseholdSubPlaced(String ratings) {
    return 'Household table · $ratings';
  }

  @override
  String get ratingsHouseholdSubLoading => 'Household table';

  @override
  String ratingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '1 rating',
      zero: 'no ratings',
    );
    return '$_temp0';
  }

  @override
  String ratingsToPlaceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count to place', one: '1 to place');
    return '$_temp0';
  }

  @override
  String ratingsLineUpTo(int age) {
    return 'Up to $age';
  }

  @override
  String ratingsLineWithExceptions(int age, String exceptions) {
    return 'Up to $age · $exceptions';
  }

  @override
  String ratingsExceptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count exceptions', one: '1 exception');
    return '$_temp0';
  }

  @override
  String get ratingsLineNone => 'No age yet: set a birth year on the child\'s card';

  @override
  String ratingsLinePickTitle(String name) {
    return 'Suggestions for $name: up to';
  }

  @override
  String ratingsLineFromBirthYear(int age) {
    return 'From the birth year (up to $age)';
  }

  @override
  String get ratingsLineFromBirthYearUnset => 'From the birth year (none set yet)';

  @override
  String get ratingsNote =>
      'Only what Garfin suggests. The server\'s limits and labels still decide what a child can open.';

  @override
  String get ratingsTableLead =>
      'How this household reads ratings, set once. It changes only what Garfin suggests: a title the server hides stays hidden.';

  @override
  String get ratingsToPlace => 'To place';

  @override
  String get ratingsPlaced => 'Placed here';

  @override
  String get ratingsSwiss => 'Swiss';

  @override
  String get ratingsFrenchCinema => 'French cinema';

  @override
  String get ratingsFrenchTv => 'French TV';

  @override
  String get ratingsGerman => 'German';

  @override
  String get ratingsBritish => 'British';

  @override
  String get ratingsUsFilm => 'US film';

  @override
  String get ratingsUsTv => 'US TV';

  @override
  String get ratingsFromName => 'Read from the name';

  @override
  String get ratingsFromServer => 'From the server';

  @override
  String get ratingsFromServerSub => 'Used only for a rating this table doesn\'t have';

  @override
  String ratingsTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titles', one: '1 title');
    return '$_temp0';
  }

  @override
  String get ratingsPlace => 'Place';

  @override
  String get ratingsAllAges => 'all ages';

  @override
  String ratingsAgePlus(int age) {
    return '$age+';
  }

  @override
  String ratingsPlaceTitle(String rating) {
    return 'What age is $rating for?';
  }

  @override
  String get ratingsPutBack => 'Put back';

  @override
  String get ratingsLoadError => 'Couldn\'t read the library\'s ratings.';

  @override
  String get ratingsEmpty => 'No title in the library has an age rating yet.';

  @override
  String get ratingsOpenRuler => 'Open the ruler';

  @override
  String get ratingsTunePosters => 'Tune with posters';

  @override
  String get postersWhichChild => 'Tune for which child?';

  @override
  String postersQuestion(String name) {
    return 'Is this OK for $name?';
  }

  @override
  String postersProgress(int position, int total) {
    return '$position of $total';
  }

  @override
  String get postersShowRating => 'Show its rating';

  @override
  String get postersNo => 'No';

  @override
  String get postersBitYoung => 'A bit young';

  @override
  String get postersYes => 'Yes';

  @override
  String get postersHint =>
      'Each answer places a rating, not just this film: the next posters come from other ratings.';

  @override
  String postersOpenBanner(String rating) {
    return 'Rated $rating: no law restricts it, which doesn\'t make it a children\'s film. Your answer counts for this film only.';
  }

  @override
  String postersOpenHint(String rating) {
    return 'For a $rating poster the answer places the film, not $rating: the next poster comes from another rating.';
  }

  @override
  String postersDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings answered for $name.',
      one: '1 rating answered for $name.',
      zero: 'No rating answered for $name.',
    );
    return '$_temp0';
  }

  @override
  String postersNothingLeft(String name) {
    return 'Every rating in this library already has an answer for $name.';
  }

  @override
  String get postersDoneNote =>
      'The ruler shows them all and changes any of them. It changes only what Garfin suggests.';

  @override
  String get postersFinish => 'Done';

  @override
  String get ratingsRulerTitle => 'Ratings on a ruler';

  @override
  String get ratingsRulerLead =>
      'Every rating found in your library, with how many titles carry it. Drag a chip to move it, or tap it.';

  @override
  String ratingsRulerLine(String name, int age) {
    return '$name · up to $age';
  }

  @override
  String get ratingsNotPlaced => 'Not placed yet';

  @override
  String ratingsSuggestable(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles can be suggested for $name',
      one: '1 title can be suggested for $name',
    );
    return '$_temp0';
  }

  @override
  String ratingsRulerNoLine(String name) {
    return '$name has no line yet: set a birth year or an age in Settings';
  }

  @override
  String get settingsSectionSuggestions => 'Suggestions';

  @override
  String get ratingsOpenNote =>
      'TP only says no law restricts a film, not that it is made for children. A TP title is suggested only with a children\'s sign (a children\'s genre or library), until you place TP at an age.';

  @override
  String get titleReadsHere => 'How it reads here';

  @override
  String titleReadsLine(String rating, String reading) {
    return '$rating · $reading';
  }

  @override
  String get titleReadsOpen => 'all ages, only with a children\'s sign';

  @override
  String get titleReadsUnrated => 'offered only with a children\'s sign';

  @override
  String get titleReadsUnknown => 'no age known here: left out of suggestions';

  @override
  String get titleNoRating => 'No rating';

  @override
  String titleReadsPlaced(String age) {
    return 'placed here: $age';
  }

  @override
  String get placeTitle => 'Place this title';

  @override
  String get placeTitleNote =>
      'For this title only, for every child, kept on this phone. The server\'s limits still decide what a child can open.';

  @override
  String placeTitleHeading(String title) {
    return 'What age is $title for?';
  }

  @override
  String get settingsNotNowLasts => '“Not now” lasts';

  @override
  String get settingsNotForList => 'Titles not for a child';

  @override
  String get settingsSuggestionOrder => 'Order of suggestions';

  @override
  String settingsSuggestionOrderSub(String kind) {
    return '$kind first';
  }

  @override
  String get settingsSuggestionOrderLead =>
      'Each child gets five suggestions at a time, taken in this order. Drag a kind to move it. Within a kind, the order stays as it is.';

  @override
  String get settingsSuggestionOrderReset => 'Back to the default order';

  @override
  String get suggestionGroupWithinAge => 'Within their age';

  @override
  String get suggestionGroupAboveAge => 'A bit above their age';

  @override
  String get suggestionGroupSameGenre => 'Same genre as what they watched';

  @override
  String get suggestionGroupUnrated => 'No age rating';

  @override
  String settingsNotForCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles, kept on this phone',
      one: '$count title, kept on this phone',
      zero: 'None yet, kept on this phone',
    );
    return '$_temp0';
  }

  @override
  String get notForTitle => 'Titles not for a child';

  @override
  String get notForLead =>
      'These are never suggested to that child. Undo puts a title back among the suggestions; it doesn\'t give it.';

  @override
  String get notForKeptHere => 'Kept on this phone. Another parent\'s phone has its own list.';

  @override
  String get notForEmpty => 'No titles set aside.';

  @override
  String get notForGone => 'No longer on the server';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'Follow the phone';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsDynamicColour => 'Use the phone\'s colours';

  @override
  String get settingsPosterSize => 'Poster size';

  @override
  String get settingsPosterLarge => 'Large';

  @override
  String get settingsPosterRegular => 'Regular';

  @override
  String get settingsPosterSmall => 'Small';

  @override
  String get settingsLibrarySort => 'Sort library by';

  @override
  String get settingsLibrarySortDateAdded => 'Date added';

  @override
  String get settingsLibrarySortReleaseDate => 'Release date';

  @override
  String get settingsLibrarySortName => 'Name';

  @override
  String get settingsLibrarySortAscending => 'Oldest and A first';

  @override
  String get settingsLibrarySortDescending => 'Newest and Z first';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLicence => 'GPL-3.0-or-later. Garfin is free software, and comes with no warranty.';

  @override
  String get settingsNotAffiliated =>
      'Not affiliated with the Jellyfin project. Jellyfin is a trademark of Jellyfin, Inc.';

  @override
  String get settingsSource => 'Source code';

  @override
  String get aboutOurPackages => 'Packages Garfin uses';

  @override
  String aboutOurPackagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chosen here — the rest come with Flutter',
      one: '$count chosen here — the rest come with Flutter',
    );
    return '$_temp0';
  }

  @override
  String get settingsLicences => 'Open-source licences';

  @override
  String get assignSeriesNote => 'Everything inside the series follows it — seasons and episodes included.';

  @override
  String get filterAll => 'Filters';

  @override
  String get filterReset => 'Reset';

  @override
  String get filterAny => 'Any';

  @override
  String get filterType => 'Type';

  @override
  String get filterTypeMovie => 'Films';

  @override
  String get filterTypeSeries => 'Series';

  @override
  String get filterTypeCollection => 'Collections';

  @override
  String get filterGenre => 'Genre';

  @override
  String get filterDecade => 'Decade';

  @override
  String filterDecadeValue(int decade) {
    final intl.NumberFormat decadeNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String decadeString = decadeNumberFormat.format(decade);

    return '${decadeString}s';
  }

  @override
  String filterWithinCap(String name) {
    return 'Within $name\'s limit';
  }

  @override
  String filterActiveCount(int count) {
    return '$count';
  }

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityEmpty => 'Nothing handed over yet.';

  @override
  String get activityScope =>
      'This is what Garfin did on this phone. Changes made in Jellyfin, or from another phone, aren\'t here.';

  @override
  String activityHandedTo(String name) {
    return 'Handed to $name';
  }

  @override
  String activityTakenFrom(String name) {
    return 'Taken from $name';
  }

  @override
  String get activityJustNow => 'Just now';

  @override
  String activityMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes ago', one: '1 minute ago');
    return '$_temp0';
  }

  @override
  String activityHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hours ago', one: '1 hour ago');
    return '$_temp0';
  }

  @override
  String activityDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days ago', one: 'Yesterday');
    return '$_temp0';
  }

  @override
  String activityWhenCollection(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$when · $count titles',
      one: '$when · $count title',
    );
    return '$_temp0';
  }

  @override
  String get activityUndoUnknown =>
      'That account isn\'t on the shortlist any more, so Garfin can\'t tell what undoing would mean.';

  @override
  String get deviceSignInAction => 'Sign in on a device';

  @override
  String deviceSignInTitle(String name) {
    return 'Sign $name in on a device';
  }

  @override
  String get deviceSignInHow =>
      'On their device, open Jellyfin and choose Quick Connect. Type the six digits it shows here.';

  @override
  String get deviceSignInCodeLabel => 'Six-digit code';

  @override
  String get deviceSignInApprove => 'Approve';

  @override
  String deviceSignInConfirmTitle(String name) {
    return 'Sign $name in?';
  }

  @override
  String deviceSignInConfirmCode(String code) {
    return 'Code $code';
  }

  @override
  String deviceSignInUnverified(String name) {
    return 'Garfin can\'t check which device this code came from. Only approve a code you\'ve just seen on $name\'s own screen.';
  }

  @override
  String deviceSignInDone(Object name) {
    return '$name is signed in on that device.';
  }

  @override
  String get errorQuickConnectRefused =>
      'The server wouldn\'t take that code. If it\'s already been used, ask for a fresh one on their device.';

  @override
  String get errorUnusableUserId =>
      'Garfin doesn\'t have a usable account id for that child, so it hasn\'t approved anything. Refresh what Garfin has cached, in Settings, and try again.';

  @override
  String get kidsScheduleNone => 'Can watch at any time of day.';

  @override
  String kidsScheduleServerTime(String windows) {
    return '$windows — the server\'s hours';
  }

  @override
  String kidsScheduleWindow(String day, String start, String end) {
    return '$day $start–$end';
  }

  @override
  String get kidsScheduleEveryday => 'Every day';

  @override
  String get kidsScheduleWeekday => 'Weekdays';

  @override
  String get kidsScheduleWeekend => 'Weekends';

  @override
  String deviceSignInOutsideHours(String name) {
    return '$name has set hours. Approving outside them works, but their device won\'t until their hours start.';
  }

  @override
  String get sessionsHeading => 'Signed in now';

  @override
  String sessionsOn(String device) {
    return 'on $device';
  }

  @override
  String sessionsWatching(String title) {
    return 'Watching $title';
  }

  @override
  String sessionsPaused(String title) {
    return 'Paused — $title';
  }

  @override
  String get sessionsNotPlaying => 'Nothing playing';

  @override
  String get sessionsMessage => 'Send a message';

  @override
  String get sessionsMessageHint => 'Ten more minutes';

  @override
  String get sessionsMessageSend => 'Send';

  @override
  String sessionsMessageSent(String device) {
    return 'Sent to $device.';
  }

  @override
  String get sessionsStop => 'Stop playback';

  @override
  String sessionsStopConfirm(String name) {
    return 'Stop what $name is watching?';
  }

  @override
  String sessionsStopSent(Object device) {
    return 'Asked $device to stop.';
  }

  @override
  String sessionsStopStopped(String device) {
    return '$device stopped playing.';
  }

  @override
  String sessionsStopIgnored(String device) {
    return 'Asked $device to stop, but it\'s still playing.';
  }

  @override
  String get sessionsEnd => 'End session';

  @override
  String sessionsEndConfirm(String name, String device) {
    return 'Sign $name out of $device?';
  }

  @override
  String get sessionsEndExplain =>
      'Garfin asks the device to stop playing, then signs it out. A device that ignores the request keeps playing, and one that kept its sign-in details can sign itself back in.';

  @override
  String get sessionsEndExplainUncontrollable =>
      'This device doesn\'t accept remote commands, so signing it out will not stop the film. It keeps playing, and a device that kept its sign-in details can sign itself back in.';

  @override
  String sessionsEnded(String device) {
    return '$device is signed out.';
  }

  @override
  String sessionsEndReturned(String device) {
    return '$device signed out, then signed straight back in.';
  }

  @override
  String sessionsEndStoppedAndOut(String device) {
    return '$device stopped playing and is signed out.';
  }

  @override
  String sessionsEndOutStillPlaying(String device) {
    return '$device is signed out, but it\'s still playing.';
  }

  @override
  String sessionsEndStoppedThenReturned(String device) {
    return '$device stopped playing, then signed straight back in.';
  }

  @override
  String sessionsEndReturnedStillPlaying(String device) {
    return '$device signed straight back in, and it\'s still playing.';
  }

  @override
  String get sessionsUncontrollable =>
      'This device says it doesn\'t accept remote commands. Signing it out won\'t stop what\'s playing.';

  @override
  String get librarySearchHint => 'Search titles';

  @override
  String get librarySearchScope => 'What to search';

  @override
  String get librarySearchScopeTitle => 'Title';

  @override
  String get librarySearchScopeCastAndCrew => 'Cast & crew';

  @override
  String get librarySearchScopeStudio => 'Studio';

  @override
  String get librarySearchHintCastAndCrew => 'Search cast & crew';

  @override
  String get librarySearchHintStudio => 'Search studios';

  @override
  String get librarySearchClear => 'Clear search';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutCheckUpdates => 'Check for updates';

  @override
  String aboutUpdateAvailable(Object tag) {
    return '$tag is available';
  }

  @override
  String get aboutUpdateUpToDate => 'Garfin is up to date';

  @override
  String get aboutUpdateNone => 'No releases published yet';

  @override
  String get aboutUpdateRateLimited => 'GitHub is rate-limiting this connection. Try again in a while.';

  @override
  String get aboutUpdateOffline => 'Couldn\'t reach GitHub.';

  @override
  String get aboutUpdateFailed => 'Couldn\'t read GitHub\'s answer.';

  @override
  String get aboutOpenRelease => 'Open';

  @override
  String get aboutSectionLinks => 'Links';

  @override
  String get aboutSectionLicences => 'Licences';

  @override
  String get aboutDocs => 'Documentation';

  @override
  String get aboutIssues => 'Report an issue';

  @override
  String get aboutReleases => 'Releases';

  @override
  String get aboutSupport => 'Support on Ko-fi';

  @override
  String get aboutSupportPays =>
      'Support pays for test devices, infrastructure and Claude. Mostly, it buys a good coffee and keeps the motivation going for the next projects.';

  @override
  String supportCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Garfin has saved $count tag changes for you. If it\'s useful, a coffee helps.',
      one: 'Garfin has saved $count tag change for you. If it\'s useful, a coffee helps.',
    );
    return '$_temp0';
  }

  @override
  String get supportCardLater => 'Not now';

  @override
  String get aboutOpenFailed => 'Couldn\'t open that link.';

  @override
  String get settingsAbout => 'About Garfin';

  @override
  String get unlockChoiceTitle => 'Ask for your fingerprint before opening Garfin?';

  @override
  String get unlockChoiceBody =>
      'Garfin stays signed in to your server as an administrator. This is the phone you hand to your children, so it can ask who you are before it opens.';

  @override
  String get unlockChoiceChangeable => 'You can change this any time in Settings.';

  @override
  String get unlockChoiceAsk => 'Ask every time';

  @override
  String get unlockChoiceNotNow => 'Not now';

  @override
  String assignDonePendingAdded(Object name) {
    return 'Shared with $name';
  }

  @override
  String assignDonePendingRemoved(Object name) {
    return 'Taken back from $name';
  }

  @override
  String get assignDonePendingMixed => 'Changes applied';

  @override
  String get assignPanelEmpty => 'Pick a title, and what giving it would change appears here.';

  @override
  String collectionRepairLoose(String name) {
    return '$name has titles from this collection, but not the collection itself — so it does not appear in their library and those titles arrive loose.';
  }

  @override
  String get collectionRepairAction => 'Show them the collection';

  @override
  String collectionGivenNone(String name) {
    return 'Nothing here is $name\'s yet';
  }

  @override
  String collectionGivenSome(int given, int total, String name) {
    return '$given of $total given to $name';
  }

  @override
  String collectionGivenFraction(int given, int total) {
    return '$given/$total';
  }

  @override
  String collectionGivenAll(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'All $total given to $name',
      one: 'The $total title given to $name',
    );
    return '$_temp0';
  }

  @override
  String collectionKeptNone(String name) {
    return 'Nothing here is kept from $name';
  }

  @override
  String collectionKeptSome(int kept, int total, String name) {
    return '$kept of $total kept from $name';
  }

  @override
  String collectionKeptAll(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'All $total kept from $name',
      one: 'The $total title kept from $name',
    );
    return '$_temp0';
  }
}
