// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/l10n/app_delegates.dart';
import 'package:garfin/l10n/gen/app_localizations.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/collection_set.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/providers/collection_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/screens/settings_screen.dart';
import 'package:garfin/screens/suggestion_order_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// *Order of suggestions* in Settings: the four kinds dragged into a new
/// order, kept on this phone, and put back.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final server = FakeJellyfinServer()..fallback(json: {'Items': <Object>[], 'TotalRecordCount': 0});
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
          kidsRosterProvider(
            session,
          ).overrideWith((ref) async => const KidsRoster(shortlisted: [], withoutShortlist: [])),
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

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('settings-suggestion-order')));
    await tester.pumpAndSettle();
    expect(find.byType(SuggestionOrderScreen), findsOneWidget);
  }

  List<String> shown(WidgetTester tester) {
    final tiles = find.byWidgetPredicate((w) => w is ListTile && '${w.key}'.contains('suggestion-order-'));
    final rows = tiles.evaluate().toList()
      ..sort(
        (a, b) =>
            tester.getTopLeft(find.byWidget(a.widget)).dy.compareTo(tester.getTopLeft(find.byWidget(b.widget)).dy),
      );
    return [for (final e in rows) '${e.widget.key}'.replaceAll(RegExp(r"^\[<'suggestion-order-|'>\]$"), '')];
  }

  Future<void> drag(WidgetTester tester, SuggestionGroup group, int rows) async {
    final tile = find.byKey(Key('suggestion-order-${group.name}'));
    final handle = find.descendant(of: tile, matching: find.byIcon(Icons.drag_handle));
    final height = tester.getSize(tile).height;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, rows * height / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('in the default order until moved; a move up and a move down are each kept', (tester) async {
    await pump(tester);
    expect(find.text('Within their age first'), findsOneWidget);
    await open(tester);
    expect(shown(tester), ['withinAge', 'aboveAge', 'sameGenre', 'unrated']);
    expect(
      tester.widget<TextButton>(find.byKey(const Key('suggestion-order-reset'))).onPressed,
      isNull,
      reason: 'nothing to reset yet',
    );

    await drag(tester, SuggestionGroup.sameGenre, -2);
    expect(shown(tester), ['sameGenre', 'withinAge', 'aboveAge', 'unrated']);
    expect(SuggestionChoicesStore(prefs).suggestionOrder, [
      SuggestionGroup.sameGenre,
      SuggestionGroup.withinAge,
      SuggestionGroup.aboveAge,
      SuggestionGroup.unrated,
    ]);

    await drag(tester, SuggestionGroup.withinAge, 2);
    expect(shown(tester), ['sameGenre', 'aboveAge', 'unrated', 'withinAge']);
    expect(SuggestionChoicesStore(prefs).suggestionOrder.last, SuggestionGroup.withinAge);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Same genre as what they watched first'), findsOneWidget);
  });

  testWidgets('Back to the default order', (tester) async {
    await SuggestionChoicesStore(prefs).setSuggestionOrder(SuggestionGroup.values.reversed.toList());
    await pump(tester);
    await open(tester);
    expect(shown(tester), ['unrated', 'sameGenre', 'aboveAge', 'withinAge']);
    await tester.tap(find.byKey(const Key('suggestion-order-reset')));
    await tester.pumpAndSettle();
    expect(shown(tester), ['withinAge', 'aboveAge', 'sameGenre', 'unrated']);
    expect(SuggestionChoicesStore(prefs).suggestionOrder, defaultSuggestionOrder);
  });

  test("a new order rebuilds a child's suggestions, which read it", () async {
    final choices = SuggestionChoicesStore(prefs);
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: FakeJellyfinServer(),
    ).create(baseUrl: session.serverUrl);
    final repo = _OrderRecorder(api: api, adminUserId: session.userId, choices: choices);
    final nina = KidSummary(
      user: const JellyfinUser(
        id: 'nina',
        name: 'Nina',
        policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-nina']),
      ),
      birthYear: DateTime.now().year - 10,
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

    await container.read(kidSuggestionsProvider(request).future);
    expect(repo.seen, [defaultSuggestionOrder]);

    final reversed = SuggestionGroup.values.reversed.toList();
    await container.read(suggestionOrderProvider.notifier).set(reversed);
    await container.read(kidSuggestionsProvider(request).future);
    expect(repo.seen, [defaultSuggestionOrder, reversed], reason: 'a new batch, built in the new order');
  });

  test('a stored order naming a kind twice falls back to the default', () async {
    final choices = SuggestionChoicesStore(prefs);
    await choices.setSuggestionOrder(const [
      SuggestionGroup.withinAge,
      SuggestionGroup.withinAge,
      SuggestionGroup.aboveAge,
      SuggestionGroup.sameGenre,
    ]);
    expect(choices.suggestionOrder, defaultSuggestionOrder);
  });

  testWidgets('in French', (tester) async {
    await pump(tester, locale: const Locale('fr'));
    expect(find.text("D'abord : Dans leur âge"), findsOneWidget);
    await open(tester);
    expect(find.text('Ordre des suggestions'), findsOneWidget);
    expect(find.text("Même genre que ce qu'ils ont regardé"), findsOneWidget);
  });
}

class _OrderRecorder extends SuggestionsRepository {
  _OrderRecorder({required super.api, required super.adminUserId, required this.choices}) : super(choices: choices);

  final SuggestionChoicesStore choices;
  final seen = <List<SuggestionGroup>>[];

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
    seen.add(choices.suggestionOrder);
    return const [];
  }
}
