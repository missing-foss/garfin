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

/// A rating placed in *How ratings read here* reaches the three places that
/// read ratings: a child's suggestions, the library's age hints and the
/// assign sheet's, without a reload.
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

  test("placing a rating rebuilds a child's suggestions, which read the placement", () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final choices = SuggestionChoicesStore(prefs);
    final api = JellyfinApiFactory(
      identity: identity,
      adapter: FakeJellyfinServer(),
    ).create(baseUrl: session.serverUrl);
    final repo = _PlacementRecorder(api: api, adminUserId: session.userId, choices: choices);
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
    expect(repo.seen, [<String, int>{}]);

    await container.read(placedRatingsProvider.notifier).place('NR', 4);
    await container.read(kidSuggestionsProvider(request).future);
    expect(repo.seen, [
      <String, int>{},
      {'nr': 4},
    ], reason: 'a new batch, built with the placement');
  });

  testWidgets("placing a rating changes a library tile's age hint at once", (tester) async {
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

    await container.read(placedRatingsProvider.notifier).place('NR', 16);
    await tester.pump();
    expect(find.text("Above Leo's age"), findsOneWidget);
  });

  testWidgets("a placed rating gives the assign sheet's row its age hint", (tester) async {
    tester.view.physicalSize = const Size(1280, 2850);
    tester.view.devicePixelRatio = 1280 / 412;
    addTearDown(tester.view.reset);
    const film = LibraryItem(id: 'item-1', name: 'Kite Day', type: 'Movie', tags: <String>[], officialRating: 'NR');
    final row = AssignRow(
      child: kid('kid-1', 'Nina'),
      label: 'kids-kid-1',
      hasLabel: false,
      visibleCount: 24,
      libraryTotal: 400,
    );

    Future<void> open({required bool placed}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{'birth_year_kid-1': DateTime.now().year - 9});
      final prefs = await SharedPreferences.getInstance();
      if (placed) await SuggestionChoicesStore(prefs).placeRating('NR', 16);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            deviceIdentityProvider.overrideWithValue(identity),
            assignRowsProvider(const AssignRequest(session: session, item: film)).overrideWith((ref) async => [row]),
            collectionIndexProvider(session).overrideWith((ref) async => const CollectionIndex.empty()),
            parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAssignSheet(context, session: session, item: film),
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

    await open(placed: false);
    expect(find.text('No age rating'), findsOneWidget, reason: 'the control: NR has no age');
    expect(find.text("Above Nina's age"), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(placed: true);
    expect(find.text("Above Nina's age"), findsOneWidget);
    expect(find.text('No age rating'), findsNothing);
  });
}

/// Records the placements in force each time a batch is built.
class _PlacementRecorder extends SuggestionsRepository {
  _PlacementRecorder({required super.api, required super.adminUserId, required this.choices}) : super(choices: choices);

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
    seen.add(choices.placedRatings());
    return const [];
  }
}
