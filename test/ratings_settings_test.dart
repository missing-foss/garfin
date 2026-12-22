// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/l10n/app_delegates.dart';
import 'package:garfin/l10n/gen/app_localizations.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/repositories/birth_year_store.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/screens/ratings_table_screen.dart';
import 'package:garfin/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// Settings' *Age ratings* section (T1) and *How ratings read here* (T2),
/// against a library with invented titles and counts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );

  JellyfinUser child(String id, String name) => JellyfinUser(
    id: id,
    name: name,
    policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-$id']),
  );

  late SharedPreferences prefs;
  late FakeJellyfinServer server;

  /// 3 TP, 2 -12, 2 NR (no age anywhere), 1 AA (no age), 1 unrated.
  const ratings = ['TP', 'TP', 'TP', '-12', '-12', 'NR', 'NR', 'AA', null];

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    server = FakeJellyfinServer();
    server.fallback(json: {'Items': <Object>[], 'TotalRecordCount': 0});
    server.onQuery(
      '/Items',
      (q) => q['Fields'] == 'OfficialRating',
      json: {
        'Items': [
          for (final (i, r) in ratings.indexed) {'Id': 'f$i', 'Name': 'Film $i', 'Type': 'Movie', 'OfficialRating': ?r},
        ],
        'TotalRecordCount': ratings.length,
      },
    );
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: server,
    ).create(baseUrl: session.serverUrl);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          libraryApiProvider(session).overrideWith((ref) => api),
          parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
          kidsRosterProvider(session).overrideWith(
            (ref) async => KidsRoster(
              shortlisted: [
                KidFace(user: child('nina', 'Nina'), avatarUrl: null),
                KidFace(user: child('leo', 'Leo'), avatarUrl: null),
              ],
              withoutShortlist: const [],
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SettingsScreen(session: session)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('T1: the table row counts ratings and those to place, NEW until opened', (tester) async {
    await pump(tester);
    expect(find.text('Age ratings'), findsOneWidget);
    expect(find.text('Household table · 4 ratings · 2 to place'), findsOneWidget);
    expect(find.byKey(const Key('settings-ratings-new')), findsOneWidget);
    expect(find.byKey(const Key('settings-ratings-note')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Age ratings')).dy,
      lessThan(tester.getTopLeft(find.text('Suggestions')).dy),
      reason: 'above Suggestions (design §5.7)',
    );

    await tester.tap(find.byKey(const Key('settings-ratings-table')));
    await tester.pumpAndSettle();
    expect(find.byType(RatingsTableScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-ratings-new')), findsNothing);
    expect(prefs.getBool('ratings_table_seen'), isTrue);
  });

  testWidgets("T1: a child's line from the birth year, set by hand, and back", (tester) async {
    await BirthYearStore(prefs).write('nina', DateTime.now().year - 10);
    await SuggestionChoicesStore(prefs).setRatingAnswer('nina', 'NR', RatingAnswer.no);
    await pump(tester);
    expect(find.text('Up to 9 · 1 exception'), findsOneWidget);
    expect(find.text("No age yet: set a birth year on the child's card"), findsOneWidget, reason: 'Leo');

    await tester.tap(find.byKey(const Key('settings-ratings-line-nina')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('line-7')));
    await tester.pumpAndSettle();
    expect(find.text('Up to 7 · 1 exception'), findsOneWidget);
    expect(SuggestionChoicesStore(prefs).lineFor('nina'), 7);

    await tester.tap(find.byKey(const Key('settings-ratings-line-nina')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('line-from-birth-year')));
    await tester.pumpAndSettle();
    expect(SuggestionChoicesStore(prefs).lineFor('nina'), isNull);
    expect(find.text('Up to 9 · 1 exception'), findsOneWidget);
  });

  testWidgets('T2: to place first; Place moves a rating to Placed here, Put back returns it', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('settings-ratings-table')));
    await tester.pumpAndSettle();
    final y = {
      for (final g in ['toPlace', 'frenchCinema']) g: tester.getTopLeft(find.byKey(Key('ratings-group-$g'))).dy,
    };
    expect(y['toPlace']!, lessThan(y['frenchCinema']!));
    expect(find.text('2 titles'), findsNWidgets(2), reason: 'NR and -12');
    expect(find.text('12+'), findsOneWidget);
    expect(find.text('all ages'), findsOneWidget);

    await tester.tap(find.byKey(const Key('rating-place-NR')));
    await tester.pumpAndSettle();
    expect(find.text('What age is NR for?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('place-age-4')));
    await tester.pumpAndSettle();
    expect(SuggestionChoicesStore(prefs).placedRatings(), {'nr': 4});
    expect(find.byKey(const Key('ratings-group-placed')), findsOneWidget);
    expect(find.text('4+'), findsOneWidget);
    expect(find.byKey(const Key('rating-place-NR')), findsNothing);

    await tester.tap(find.byKey(const Key('rating-NR')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('place-put-back')));
    await tester.pumpAndSettle();
    expect(SuggestionChoicesStore(prefs).placedRatings(), isEmpty);
    expect(find.byKey(const Key('rating-place-NR')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Household table · 4 ratings · 2 to place'), findsOneWidget);
  });

  testWidgets('on a 1280 dp screen the Place dialog keeps to a dialog width', (tester) async {
    await pump(tester);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-ratings-table')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rating-place-NR')));
    await tester.pumpAndSettle();
    final width = tester
        .getSize(find.descendant(of: find.byType(AlertDialog), matching: find.byType(Material)).first)
        .width;
    expect(width, lessThanOrEqualTo(placeDialogMaxWidth));
    expect(width, greaterThan(400), reason: 'capped, not collapsed');
  });

  testWidgets('T2 reads the same in French', (tester) async {
    await pump(tester, locale: const Locale('fr'));
    expect(find.text('Table du foyer · 4 classifications · 2 à placer'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-ratings-table')));
    await tester.pumpAndSettle();
    expect(find.text('À placer'), findsOneWidget);
    expect(find.text('tous âges'), findsOneWidget);
  });
}
