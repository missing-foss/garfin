// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/l10n/app_delegates.dart';
import 'package:garfin/l10n/gen/app_localizations.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/collection_set.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/library_filters.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/age_suitability.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/models/tag_diff.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/assign_providers.dart';
import 'package:garfin/providers/collection_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/providers/rating_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:garfin/screens/library_screen.dart';
import 'package:garfin/widgets/assign_sheet.dart';
import 'package:garfin/widgets/library_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';
import 'support/roster_from_overview.dart';

/// A single title placed on its sheet (design §2b, T5): what the sheet says it
/// reads as, the dialog, and where the placement reaches. Titles and children
/// are invented.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );
  const identity = DeviceIdentity(deviceId: 'd', deviceName: 't');

  JellyfinUser kid(String id, String name) => JellyfinUser(
    id: id,
    name: name,
    policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-$id'], blockedTags: const []),
  );

  group('the store', () {
    test('placed and put back by id; forgotten with the server, unlike placed ratings', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = SuggestionChoicesStore(await SharedPreferences.getInstance());
      await store.placeTitle('item-1', 9);
      await store.placeTitle('item-2', 0);
      await store.placeRating('TP', 6);
      expect(store.placedTitles(), {'item-1': 9, 'item-2': 0});
      await store.unplaceTitle('item-2');
      expect(store.placedTitles(), {'item-1': 9});
      await store.clearAll();
      expect(store.placedTitles(), isEmpty, reason: 'item ids are a server\'s');
      expect(store.placedRatings(), {'tp': 6}, reason: 'the control: ratings are the phone\'s');
    });
  });

  group('the read order', () {
    const ladder = ParentalRatingLadder([]);
    const film = LibraryItem(id: 'item-1', name: 'Kite Day', type: 'Movie', tags: <String>[], officialRating: '-12');

    test('a placed title first, then a placed rating, then the table', () {
      expect(ratedAgeOf(film, ladder), 12);
      expect(ratedAgeOf(film, ladder, placed: {'-12': 10}), 10);
      expect(ratedAgeOf(film, ladder, placed: {'-12': 10}, titles: {'item-1': 6}), 6);
      expect(ratedAgeOf(film, ladder, titles: {'other': 6}), 12, reason: 'another title\'s placement');
      expect(suitabilityFor(item: film, ladder: ladder, childAge: 8, titles: {'item-1': 6}), AgeSuitability.suitsAge);
    });

    group('in the suggestions', () {
      RatedFit? fit(String rating, int title, {int? cap, int? age = 7, Map<String, RatingAnswer> answers = const {}}) =>
          ratedFit(
            rating: rating,
            answers: answers,
            placed: const {},
            ladder: ladder,
            cap: cap,
            age: age,
            titleAge: title,
          );

      test('within the line, or up to two years above it, whatever the rating says', () {
        expect(fit('-16', 6)?.above, isNull);
        expect(fit('-16', 6), isNotNull);
        expect(fit('U', 9)?.above, 9);
        expect(fit('U', 10), isNull);
      });

      test('an open rating placed as a title needs no sign; an unrated one is read too', () {
        expect(fit('TP', 4), isNotNull);
        expect(fit('', 4), isNotNull);
      });

      test('never above the cap, by either reading; the child\'s No still first', () {
        expect(fit('U', 6, cap: 5), isNull, reason: 'the title as placed is above the cap');
        expect(fit('-16', 6, cap: 12), isNull, reason: 'the rating as read is above the cap');
        expect(fit('-12', 6, cap: 12), isNotNull, reason: 'the control: neither is');
        expect(fit('U', 4, answers: {'u': RatingAnswer.no}), isNull);
      });
    });
  });

  group('on the sheet', () {
    LibraryItem film(String? rating, {String type = 'Movie'}) =>
        LibraryItem(id: 'item-1', name: 'Kite Day', type: type, tags: const <String>[], officialRating: rating);
    final row = AssignRow(
      child: kid('kid-1', 'Nina'),
      label: 'kids-kid-1',
      hasLabel: false,
      visibleCount: 24,
      libraryTotal: 400,
    );
    late SharedPreferences prefs;

    Future<void> open(WidgetTester tester, LibraryItem item, {Locale locale = const Locale('en')}) async {
      tester.view.physicalSize = const Size(1280, 2850);
      tester.view.devicePixelRatio = 1280 / 412;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            deviceIdentityProvider.overrideWithValue(identity),
            assignRowsProvider(AssignRequest(session: session, item: item)).overrideWith((ref) async => [row]),
            collectionIndexProvider(session).overrideWith((ref) async => const CollectionIndex.empty()),
            parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAssignSheet(context, session: session, item: item),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    String reads(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('title-reads'))).data!;

    Future<void> place(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(const Key('place-title')));
      await tester.tap(find.byKey(const Key('place-title')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    setUp(() async {
      // Nina is eight.
      SharedPreferences.setMockInitialValues(<String, Object>{'birth_year_kid-1': DateTime.now().year - 9});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets('placed at 9: the sheet, the row\'s hint and the store say so; put back, as before', (tester) async {
      await open(tester, film('TP'));
      expect(reads(tester), "TP · all ages, only with a children's sign");
      expect(find.text("Above Nina's age"), findsNothing, reason: 'the control: TP reads as all ages');

      await tester.ensureVisible(find.byKey(const Key('place-title')));
      await tester.tap(find.byKey(const Key('place-title')));
      await tester.pumpAndSettle();
      expect(find.text('What age is Kite Day for?'), findsOneWidget);
      expect(find.byKey(const Key('place-put-back')), findsNothing, reason: 'nothing to put back yet');
      await tester.tap(find.byKey(const Key('place-age-9')));
      await tester.pumpAndSettle();

      expect(reads(tester), 'TP · placed here: 9+');
      expect(find.text("Above Nina's age"), findsOneWidget);
      expect(SuggestionChoicesStore(prefs).placedTitles(), {'item-1': 9});
      expect(SuggestionChoicesStore(prefs).placedRatings(), isEmpty, reason: 'this title only, not TP');

      await place(tester, 'place-put-back');
      expect(reads(tester), "TP · all ages, only with a children's sign");
      expect(SuggestionChoicesStore(prefs).placedTitles(), isEmpty);
    });

    testWidgets('each reading: a rating\'s age, a rating with none, no rating', (tester) async {
      await open(tester, film('-12'));
      expect(reads(tester), '-12 · 12+');
      await tester.pumpWidget(const SizedBox());
      await open(tester, film('NR'));
      expect(reads(tester), 'NR · no age known here: left out of suggestions');
      await tester.pumpWidget(const SizedBox());
      await open(tester, film(null));
      expect(reads(tester), "No rating · offered only with a children's sign");
    });

    testWidgets('in French', (tester) async {
      await open(tester, film('TP'), locale: const Locale('fr'));
      expect(reads(tester), 'TP · tous âges, seulement avec un signe « enfants »');
      await place(tester, 'place-age-0');
      expect(reads(tester), 'TP · placé ici : tous âges');
    });

    testWidgets('a set has no rating of its own: no section', (tester) async {
      await open(tester, film(null, type: 'BoxSet'));
      expect(find.byKey(const Key('place-title')), findsNothing);
      expect(find.text('Nina'), findsOneWidget, reason: 'the control: the sheet is open');
    });
  });

  testWidgets("placing a title changes its library tile's age hint at once", (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final leo = kid('leo', 'Leo');
    // Eight, so a rating placed at 16 is above his age.
    SharedPreferences.setMockInitialValues(<String, Object>{'birth_year_leo': DateTime.now().year - 9});
    final prefs = await SharedPreferences.getInstance();
    final server = FakeJellyfinServer()
      ..onQuery(
        '/Items',
        (q) => q['StartIndex'] == 0,
        json: {
          'TotalRecordCount': 1,
          'Items': [
            <String, dynamic>{
              'Id': 'item-1',
              'Name': 'Kite Day',
              'Type': 'Movie',
              'Tags': <String>[],
              'OfficialRating': 'NR',
            },
          ],
        },
      )
      ..fallback(json: {'Items': <Object>[], 'TotalRecordCount': 0});
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceIdentityProvider.overrideWithValue(identity),
        jellyfinApiFactoryProvider.overrideWithValue(JellyfinApiFactory(identity: identity, adapter: server)),
        rosterFromOverview(session),
        kidsOverviewProvider(session).overrideWith(
          (ref) async => KidsOverview(
            shortlisted: [KidSummary(user: leo)],
            withoutShortlist: const [],
          ),
        ),
        // NR on no rung: the server's ladder gives it no age, as measured on
        // 12.4.0.
        parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
      ],
    );
    addTearDown(container.dispose);
    await container.read(kidsOverviewProvider(session).future);
    container.read(pickingForProvider.notifier).select(leo.id);
    container.read(libraryViewProvider.notifier).set(LibraryView.all);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: LibraryScreen(session: session)),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byType(LibraryTile), findsOneWidget, reason: 'the control: the tile is there');
    expect(find.text("Above Leo's age"), findsNothing, reason: 'NR has no age yet');

    await container.read(placedTitlesProvider.notifier).place('item-1', 16);
    await tester.pump();
    expect(find.text("Above Leo's age"), findsOneWidget);
  });

  test("placing a title rebuilds a child's suggestions, which read it", () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final choices = SuggestionChoicesStore(prefs);
    final api = JellyfinApiFactory(
      identity: identity,
      adapter: FakeJellyfinServer(),
    ).create(baseUrl: session.serverUrl);
    final repo = _TitleRecorder(api: api, adminUserId: session.userId, choices: choices);
    final nina = KidSummary(user: kid('nina', 'Nina'), birthYear: DateTime.now().year - 10);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        suggestionChoicesStoreProvider.overrideWithValue(choices),
        suggestionsRepositoryProvider(session).overrideWithValue(repo),
        kidsOverviewProvider(
          session,
        ).overrideWith((ref) async => KidsOverview(shortlisted: [nina], withoutShortlist: const [])),
        collectionIndexProvider(session).overrideWith((ref) async => const CollectionIndex.empty()),
        parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
      ],
    );
    addTearDown(container.dispose);
    const request = ChildLibrariesRequest(session: session, childId: 'nina');
    container.listen(kidSuggestionsProvider(request), (_, _) {});

    await container.read(kidSuggestionsProvider(request).future);
    await container.read(placedTitlesProvider.notifier).place('item-1', 4);
    await container.read(kidSuggestionsProvider(request).future);
    expect(repo.seen, [
      <String, int>{},
      {'item-1': 4},
    ]);
  });
}

class _TitleRecorder extends SuggestionsRepository {
  _TitleRecorder({required super.api, required super.adminUserId, required this.choices}) : super(choices: choices);

  final SuggestionChoicesStore choices;
  final seen = <Map<String, int>>[];

  @override
  Future<List<Suggestion>> batchFor({
    required KidSummary kid,
    required SuggestionKinds kinds,
    required CollectionIndex collections,
    required ParentalRatingLadder ladder,
    SuggestionDepth? depth,
    Set<String> skip = const {},
    bool deeper = false,
    bool Function()? cancelled,
  }) async {
    seen.add(choices.placedTitles());
    return const [];
  }
}
