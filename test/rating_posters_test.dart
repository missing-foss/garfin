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
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/models/rating_posters.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/collection_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/providers/rating_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:garfin/screens/rating_posters_screen.dart';
import 'package:garfin/screens/ratings_table_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// *Tune with posters* (T3): which ratings are asked about, the request for a
/// rating's titles, and the screen. Children, films and counts are invented.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('which ratings the posters ask about', () {
    const counts = {'U': 3, '-12': 2, 'NR': 2, 'CH-6': 1, 'AA': 1, 'TP': 5, 'PG': 0};

    test('those in the library, most titles first, a tie by name; none with no title', () {
      expect(posterRatings(counts: counts, answered: const {}, placed: const {}), ['U', '-12', 'NR', 'AA', 'CH-6']);
    });

    test('a rating answered for this child is not asked again, by its normalized name', () {
      expect(posterRatings(counts: counts, answered: const {'u', 'ch-6'}, placed: const {}), ['-12', 'NR', 'AA']);
    });

    test('TP waits while open; placed by the household, it is asked like any rating', () {
      expect(posterRatings(counts: counts, answered: const {}, placed: const {}), isNot(contains('TP')));
      expect(posterRatings(counts: counts, answered: const {}, placed: const {'tp': 0}).first, 'TP');
    });

    test('about ten in a round', () {
      final many = {for (var i = 0; i < 14; i++) 'R$i': 20 - i};
      expect(posterRatings(counts: many, answered: const {}, placed: const {}), hasLength(postersPerRound));
      expect(postersPerRound, 10);
    });
  });

  group('what a TP poster\'s answer does to its film', () {
    test("Yes: the child's age; A bit young: two above; No: no placement; never above 18", () {
      expect(openPosterPlacement(RatingAnswer.yes, 8), 8);
      expect(openPosterPlacement(RatingAnswer.bitYoung, 8), 10);
      expect(openPosterPlacement(RatingAnswer.no, 8), isNull);
      expect(openPosterPlacement(RatingAnswer.bitYoung, 17), 18);
    });

    test('TP is asked only when the caller has an age to place it with', () {
      const counts = {'TP': 5, 'U': 3};
      expect(posterRatings(counts: counts, answered: const {}, placed: const {}), ['U']);
      expect(posterRatings(counts: counts, answered: const {}, placed: const {}, withOpen: true), ['TP', 'U']);
      expect(isOpenPoster('TP', const {}), isTrue);
      expect(isOpenPoster('TP', const {'tp': 0}), isFalse, reason: 'placed as a whole: an ordinary rating');
    });
  });

  group("a rating's titles", () {
    test('asked by the exact rating, across the library; a title of another rating is never shown', () async {
      final server = FakeJellyfinServer();
      server.onQuery(
        '/Items',
        (q) => true,
        json: {
          'Items': [
            {'Id': 'a', 'Name': 'Film A', 'Type': 'Movie', 'OfficialRating': '-12'},
            {'Id': 'b', 'Name': 'Film B', 'Type': 'Movie', 'OfficialRating': 'U'},
            {'Id': 'c', 'Name': 'Film C', 'Type': 'Movie'},
          ],
          'TotalRecordCount': 3,
        },
      );
      final api = JellyfinApiFactory(
        identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
        adapter: server,
      ).create(baseUrl: 'http://host:8096');
      final items = await api.itemsRated(userId: 'admin-1', rating: '-12');
      expect(items.map((i) => i.id), ['a'], reason: 'a server that ignored the filter shows no wrong poster');
      final q = server.requests.single.queryParameters;
      expect(q['OfficialRatings'], '-12');
      expect(q['Recursive'], true);
      expect(q['IncludeItemTypes'], 'Movie,Series');
    });
  });

  group('the screen', () {
    const session = AuthSession(
      serverUrl: 'http://host:8096',
      accessToken: 'token',
      userId: 'admin-1',
      userName: 'Parent',
    );

    JellyfinUser child(String id, String name) => JellyfinUser(
      id: id,
      name: name,
      policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-$id'], maxParentalRating: null),
    );

    final nina = KidFace(user: child('nina', 'Nina'), avatarUrl: null);
    final leo = KidFace(user: child('leo', 'Leo'), avatarUrl: null);

    late SharedPreferences prefs;
    late FakeJellyfinServer server;

    /// 3 U, 2 -12, 2 NR, 1 AA, 1 CH-6 and 2 TP: asked in the order U, -12,
    /// NR, AA, CH-6, with TP left for later.
    const ratings = ['U', 'U', 'U', '-12', '-12', 'NR', 'NR', 'AA', 'CH-6', 'TP', 'TP'];

    void titlesFor(String rating, List<String> names) => server.onQuery(
      '/Items',
      (q) => q['OfficialRatings'] == rating,
      json: {
        'Items': [
          for (final (i, n) in names.indexed)
            {'Id': '$rating-$i', 'Name': n, 'Type': 'Movie', 'OfficialRating': rating},
        ],
        'TotalRecordCount': names.length,
      },
    );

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
            for (final (i, r) in ratings.indexed)
              {'Id': 'f$i', 'Name': 'Film $i', 'Type': 'Movie', 'OfficialRating': r},
          ],
          'TotalRecordCount': ratings.length,
        },
      );
      titlesFor('U', ['The Lighthouse Fox']);
      titlesFor('-12', ['Night Harbour']);
      titlesFor('NR', ['Paper Comets']);
      titlesFor('AA', ['Glass Orchard']);
      titlesFor('CH-6', ['Little Kite']);
    });

    Future<void> pump(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
      Widget? home,
      List<KidFace>? kids,
      SuggestionChoicesStore? store,
      void Function()? suggestionsBuilt,
    }) async {
      await tester.binding.setSurfaceSize(const Size(412, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = JellyfinApiFactory(
        identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
        adapter: server,
      ).create(baseUrl: session.serverUrl);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            if (store != null) suggestionChoicesStoreProvider.overrideWithValue(store),
            if (suggestionsBuilt != null)
              kidSuggestionsProvider.overrideWith((ref, request) async {
                suggestionsBuilt();
                return const <Suggestion>[];
              }),
            libraryApiProvider(session).overrideWith((ref) => api),
            parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
            kidsRosterProvider(
              session,
            ).overrideWith((ref) async => KidsRoster(shortlisted: kids ?? [nina, leo], withoutShortlist: const [])),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: home ?? RatingPostersScreen(session: session, child: nina),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Map<String, RatingAnswer> answers(String id) => SuggestionChoicesStore(prefs).ratingAnswers(id);
    String text(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key(key))).data!;

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets("one poster at a time; each answer is the child's answer for its rating", (tester) async {
      await pump(tester);
      expect(text(tester, 'posters-question'), 'Is this OK for Nina?');
      expect(text(tester, 'posters-progress'), '1 of 5');
      expect(find.text('The Lighthouse Fox'), findsOneWidget);

      await tap(tester, 'posters-yes');
      expect(answers('nina'), {'u': RatingAnswer.yes});
      expect(text(tester, 'posters-progress'), '2 of 5');
      expect(find.text('Night Harbour'), findsOneWidget);

      await tap(tester, 'posters-no');
      await tap(tester, 'posters-young');
      expect(answers('nina'), {'u': RatingAnswer.yes, '-12': RatingAnswer.no, 'nr': RatingAnswer.bitYoung});
      expect(answers('leo'), isEmpty, reason: "one child's answers are not another's");
    });

    testWidgets('a double tap answers once: the next rating is still asked', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('posters-yes')));
      await tester.tap(find.byKey(const Key('posters-yes')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(answers('nina'), {'u': RatingAnswer.yes});
      expect(text(tester, 'posters-progress'), '2 of 5');
      expect(find.text('Night Harbour'), findsOneWidget);
    });

    testWidgets('a second tap during a slow save, as on a phone, is not an answer to the next rating', (tester) async {
      // On a device the write goes over a platform channel and takes a while:
      // the second tap then lands while the first poster is still showing.
      await pump(tester, store: _SlowStore(prefs));
      await tester.tap(find.byKey(const Key('posters-yes')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('The Lighthouse Fox'), findsOneWidget, reason: 'still saving: the same poster');
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('posters-yes'))).onPressed,
        isNull,
        reason: 'the answers wait',
      );
      await tester.tap(find.byKey(const Key('posters-yes')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(answers('nina'), {'u': RatingAnswer.yes});
      expect(text(tester, 'posters-progress'), '2 of 5');
      expect(find.text('Night Harbour'), findsOneWidget);
    });

    testWidgets('a title with a picture is shown before one without', (tester) async {
      server.onQuery(
        '/Items',
        (q) => q['OfficialRatings'] == 'U',
        json: {
          'Items': [
            {'Id': 'u-bare', 'Name': 'No Picture', 'Type': 'Movie', 'OfficialRating': 'U'},
            {
              'Id': 'u-pic',
              'Name': 'With Picture',
              'Type': 'Movie',
              'OfficialRating': 'U',
              'ImageTags': {'Primary': 'tag1'},
            },
          ],
          'TotalRecordCount': 2,
        },
      );
      await pump(tester);
      expect(find.text('With Picture'), findsOneWidget);
      expect(find.byKey(const Key('posters-item-u-pic')), findsOneWidget);
    });

    testWidgets('the rating is hidden until asked for, and hidden again on the next poster', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('posters-rating')), findsNothing);
      expect(find.text('U'), findsNothing);
      await tap(tester, 'posters-show-rating');
      expect(find.descendant(of: find.byKey(const Key('posters-rating')), matching: find.text('U')), findsOneWidget);
      await tap(tester, 'posters-yes');
      expect(find.byKey(const Key('posters-rating')), findsNothing);
      expect(find.byKey(const Key('posters-show-rating')), findsOneWidget);
    });

    testWidgets('a rating with no title to show is passed over, not asked blind', (tester) async {
      titlesFor('-12', []);
      await pump(tester);
      await tap(tester, 'posters-yes');
      expect(text(tester, 'posters-progress'), '3 of 5');
      expect(find.text('Paper Comets'), findsOneWidget);
      expect(answers('nina').keys, ['u'], reason: 'nothing written for -12');
    });

    testWidgets('done after the last; a second round goes on from the ratings not yet answered', (tester) async {
      await pump(tester);
      for (var i = 0; i < 3; i++) {
        await tap(tester, 'posters-yes');
      }

      await pump(
        tester,
        home: RatingPostersScreen(key: UniqueKey(), session: session, child: nina),
      );
      expect(text(tester, 'posters-progress'), '1 of 2');
      expect(find.text('Glass Orchard'), findsOneWidget);
      await tap(tester, 'posters-no');
      await tap(tester, 'posters-no');
      expect(text(tester, 'posters-done'), '2 ratings answered for Nina.');

      await pump(
        tester,
        home: RatingPostersScreen(key: UniqueKey(), session: session, child: nina),
      );
      expect(text(tester, 'posters-done'), 'Every rating in this library already has an answer for Nina.');
    });

    testWidgets('with no age known for the child, TP is not asked about while open, and nothing is written for it', (
      tester,
    ) async {
      titlesFor('TP', ['Harbour Lights']);
      await pump(tester);
      for (var i = 0; i < 5; i++) {
        expect(find.text('Harbour Lights'), findsNothing);
        await tap(tester, 'posters-yes');
      }
      expect(find.byKey(const Key('posters-done')), findsOneWidget);
      expect(answers('nina').containsKey('tp'), isFalse);
      expect(server.requests.where((r) => r.queryParameters['OfficialRatings'] == 'TP'), isEmpty);
    });

    group('TP, an open rating: the poster asks about the film (T3b)', () {
      /// Nina's line at 8; past U, -12 and NR, the fourth poster is TP's.
      Future<void> toTp(WidgetTester tester) async {
        await SuggestionChoicesStore(prefs).setLine('nina', 8);
        titlesFor('TP', ['Harbour Lights', 'Quiet Pier']);
        await pump(tester);
        for (var i = 0; i < 3; i++) {
          await tap(tester, 'posters-yes');
        }
        expect(find.text('Harbour Lights'), findsOneWidget);
      }

      Map<String, int> placedTitles() => SuggestionChoicesStore(prefs).placedTitles();

      testWidgets('it says why, in place of Show its rating, and its hint says the film is placed', (tester) async {
        await toTp(tester);
        expect(find.byKey(const Key('posters-open-banner')), findsOneWidget);
        expect(find.textContaining("Rated TP: no law restricts it"), findsOneWidget);
        expect(find.byKey(const Key('posters-show-rating')), findsNothing);
        expect(text(tester, 'posters-hint'), startsWith('For a TP poster the answer places the film, not TP'));
      });

      testWidgets("Yes places that film at the child's age, for every child; nothing is written for TP", (
        tester,
      ) async {
        await toTp(tester);
        await tap(tester, 'posters-yes');
        expect(placedTitles(), {'TP-0': 8});
        expect(answers('nina').containsKey('tp'), isFalse, reason: 'TP itself is never answered from a poster');
        expect(SuggestionChoicesStore(prefs).placedRatings().containsKey('tp'), isFalse);
        expect(find.text('Glass Orchard'), findsOneWidget, reason: 'on to the next rating');
      });

      testWidgets('A bit young places it two years above', (tester) async {
        await toTp(tester);
        await tap(tester, 'posters-young');
        expect(placedTitles(), {'TP-0': 10});
        expect(answers('nina').containsKey('tp'), isFalse);
      });

      testWidgets("No places nothing: the film is Not for this child, and the child's suggestions are rebuilt", (
        tester,
      ) async {
        var builds = 0;
        await SuggestionChoicesStore(prefs).setLine('nina', 8);
        titlesFor('TP', ['Harbour Lights', 'Quiet Pier']);
        await pump(tester, suggestionsBuilt: () => builds++);
        final container = ProviderScope.containerOf(tester.element(find.byType(RatingPostersScreen)));
        container.listen(
          kidSuggestionsProvider(const ChildLibrariesRequest(session: session, childId: 'nina')),
          (_, _) {},
        );
        await tester.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          await tap(tester, 'posters-yes');
        }
        final before = builds;
        await tap(tester, 'posters-no');
        expect(builds, greaterThan(before), reason: 'a title set aside leaves the card');
        expect(placedTitles(), isEmpty);
        expect(SuggestionChoicesStore(prefs).notFor('nina'), ['TP-0']);
        expect(SuggestionChoicesStore(prefs).notFor('leo'), isEmpty);
        expect(answers('nina').containsKey('tp'), isFalse);
      });

      testWidgets('with every TP film placed, one is asked about again, and Yes replaces its placement', (
        tester,
      ) async {
        await SuggestionChoicesStore(prefs).placeTitle('TP-0', 6);
        await SuggestionChoicesStore(prefs).placeTitle('TP-1', 6);
        await toTp(tester);
        await tap(tester, 'posters-yes');
        expect(placedTitles(), {'TP-0': 8, 'TP-1': 6});
      });

      testWidgets('the next round asks about a film not yet placed, and a placed one once all are', (tester) async {
        await toTp(tester);
        await tap(tester, 'posters-yes');
        expect(placedTitles(), {'TP-0': 8});
        await pump(
          tester,
          home: RatingPostersScreen(key: UniqueKey(), session: session, child: nina),
        );
        expect(find.text('Quiet Pier'), findsOneWidget);
        await tap(tester, 'posters-yes');
        await pump(
          tester,
          home: RatingPostersScreen(key: UniqueKey(), session: session, child: nina),
        );
        expect(
          find.text('Harbour Lights'),
          findsOneWidget,
          reason: 'every TP film placed: a placed one is asked again',
        );
      });

      testWidgets('No on a placed film sets it aside for this child and keeps its placement', (tester) async {
        await SuggestionChoicesStore(prefs).placeTitle('TP-0', 6);
        await SuggestionChoicesStore(prefs).placeTitle('TP-1', 6);
        await toTp(tester);
        await tap(tester, 'posters-no');
        expect(placedTitles(), {'TP-0': 6, 'TP-1': 6});
        expect(SuggestionChoicesStore(prefs).notFor('nina'), ['TP-0']);
      });

      testWidgets('a film already Not for this child is not shown again', (tester) async {
        await SuggestionChoicesStore(prefs).putNotFor('nina', 'TP-0');
        await SuggestionChoicesStore(prefs).setLine('nina', 8);
        titlesFor('TP', ['Harbour Lights', 'Quiet Pier']);
        await pump(tester);
        for (var i = 0; i < 3; i++) {
          await tap(tester, 'posters-yes');
        }
        expect(find.text('Harbour Lights'), findsNothing);
        expect(find.text('Quiet Pier'), findsOneWidget);
      });

      testWidgets('in French', (tester) async {
        await SuggestionChoicesStore(prefs).setLine('nina', 8);
        titlesFor('TP', ['Harbour Lights']);
        await pump(tester, locale: const Locale('fr'));
        for (var i = 0; i < 3; i++) {
          await tap(tester, 'posters-yes');
        }
        expect(find.textContaining('Classé TP : aucune loi ne le restreint'), findsOneWidget);
        expect(text(tester, 'posters-hint'), startsWith('Pour une affiche TP, la réponse place le film, pas TP'));
      });
    });

    testWidgets('opened from How ratings read here: the child is chosen first', (tester) async {
      await pump(tester, home: const RatingsTableScreen(session: session));
      await tap(tester, 'ratings-tune-posters');
      expect(find.text('Tune for which child?'), findsOneWidget);
      await tap(tester, 'posters-child-leo');
      expect(text(tester, 'posters-question'), 'Is this OK for Leo?');
      await tap(tester, 'posters-young');
      expect(answers('leo'), {'u': RatingAnswer.bitYoung});
      expect(answers('nina'), isEmpty);
    });

    testWidgets('with one child, no chooser', (tester) async {
      await pump(
        tester,
        home: const RatingsTableScreen(session: session),
        kids: [nina],
      );
      await tap(tester, 'ratings-tune-posters');
      expect(find.text('Tune for which child?'), findsNothing);
      expect(text(tester, 'posters-question'), 'Is this OK for Nina?');
    });

    testWidgets('in French', (tester) async {
      await pump(tester, locale: const Locale('fr'));
      expect(text(tester, 'posters-question'), 'Est-ce bien pour Nina ?');
      expect(text(tester, 'posters-progress'), '1 sur 5');
      expect(find.text('Voir sa classification'), findsOneWidget);
      expect(find.text('Un peu jeune'), findsOneWidget);
    });
  });

  test("an answer rebuilds the child's suggestions, which read it, and counts as an exception", () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final choices = SuggestionChoicesStore(prefs);
    const session = AuthSession(serverUrl: 'http://host:8096', accessToken: 'token', userId: 'admin-1', userName: 'P');
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: FakeJellyfinServer(),
    ).create(baseUrl: session.serverUrl);
    final repo = _AnswerRecorder(api: api, adminUserId: session.userId, choices: choices);
    final nina = KidSummary(
      user: JellyfinUser(
        id: 'nina',
        name: 'Nina',
        policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: const ['kids-nina']),
      ),
      birthYear: DateTime.now().year - 8,
    );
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
    container.listen(childRatingLineProvider('nina'), (_, _) {});

    await container.read(kidSuggestionsProvider(request).future);
    await container.read(childRatingLineProvider('nina').notifier).answer('-12', RatingAnswer.bitYoung);
    await container.read(kidSuggestionsProvider(request).future);
    expect(repo.seen, [
      <String, RatingAnswer>{},
      {'-12': RatingAnswer.bitYoung},
    ]);
    expect(container.read(childRatingLineProvider('nina')).exceptions, 1);
  });
}

class _AnswerRecorder extends SuggestionsRepository {
  _AnswerRecorder({required super.api, required super.adminUserId, required this.choices}) : super(choices: choices);

  final SuggestionChoicesStore choices;
  final seen = <Map<String, RatingAnswer>>[];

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
    seen.add(choices.ratingAnswers(kid.user.id));
    return const [];
  }
}

/// A store whose answers take 200 ms to save, as a platform channel can.
class _SlowStore extends SuggestionChoicesStore {
  _SlowStore(super.prefs);

  @override
  Future<void> setRatingAnswer(String userId, String rating, RatingAnswer? answer) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await super.setRatingAnswer(userId, rating, answer);
  }
}
