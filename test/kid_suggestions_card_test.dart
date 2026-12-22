// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/l10n/app_delegates.dart';
import 'package:garfin/l10n/gen/app_localizations.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/tag_diff.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/assign_providers.dart';
import 'package:garfin/providers/assign_sheet_controller.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/widgets/assign_sheet.dart';
import 'package:garfin/widgets/kid_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The *Suggestions* card on a child's row, as approved in the mock (K1–K6).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );

  final emma = KidSummary(
    user: const JellyfinUser(
      id: 'kid-1',
      name: 'Emma',
      policy: UserPolicy(
        isAdministrator: false,
        isDisabled: false,
        allowedTags: ['kids-emma'],
        blockedTags: [],
        maxParentalRating: 10,
      ),
    ),
    birthYear: 2016,
  );

  Suggestion s(
    String id,
    SuggestionReason reason, {
    String type = 'Movie',
    String? related,
    double? rating,
    int? age,
  }) => Suggestion(
    item: LibraryItem(id: id, name: id, type: type, tags: const [], communityRating: rating),
    reason: reason,
    relatedName: related,
    ratedAge: age,
  );

  final both = [
    s('Kite Day', SuggestionReason.watchedAlike, related: 'Paper Boats'),
    s('Fox Hill', SuggestionReason.newOnServer, type: 'Series'),
    s('High Comedy', SuggestionReason.rated, rating: 8.1),
  ];
  final films = [s('Only Films', SuggestionReason.newOnServer)];

  late SharedPreferences prefs;
  late int asked;
  late List<Suggestion> Function(SuggestionKinds kinds, int ask) answer;
  late List<Suggestion> Function(Set<String> shown) more;
  late List<Set<String>> moreAsked;
  bool Function()? moreCancelled;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    asked = 0;
    answer = (kinds, _) => kinds == SuggestionKinds.films ? films : both;
    moreAsked = [];
    moreCancelled = null;
    more = (_) => const [];
  });

  Future<ProviderContainer> pump(WidgetTester tester, {bool open = true, Locale locale = const Locale('en')}) async {
    await tester.binding.setSurfaceSize(const Size(412, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          deviceIdentityProvider.overrideWithValue(const DeviceIdentity(deviceId: 'd', deviceName: 't')),
          childLibraryCountsProvider(
            const ChildLibrariesRequest(session: session, childId: 'kid-1'),
          ).overrideWith((ref) async => const []),
          kidSuggestionsProvider.overrideWith((ref, request) async {
            final kinds = ref.watch(suggestionKindsProvider(request.childId));
            return answer(kinds, asked++);
          }),
          deeperSuggestionsProvider.overrideWithValue((request, shown, {cancelled}) async {
            moreAsked.add(shown);
            moreCancelled = cancelled;
            return more(shown);
          }),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: KidCard(kid: emma, session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (open) {
      await tester.tap(find.text('Emma'));
      await tester.pumpAndSettle();
    }
    return ProviderScope.containerOf(tester.element(find.byType(KidCard)));
  }

  testWidgets('at rest: the count under the age; nothing when there are none (K1)', (tester) async {
    await pump(tester, open: false);
    expect(find.text('3 suggestions'), findsOneWidget);
    expect(find.byKey(const Key('kid-suggestions')), findsNothing, reason: 'the card waits behind the tap');

    answer = (_, _) => const [];
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.byKey(const Key('kid-suggestion-count')), findsNothing, reason: 'not "0 suggestions"');
    // None: the card stays, with Show suggestions to look deeper.
    expect(find.byKey(const Key('kid-suggestions-show')), findsOneWidget);
    expect(
      find.byKey(const Key('kid-suggestions-empty')),
      findsNothing,
      reason: 'not "nothing new" before a deeper look',
    );
  });

  testWidgets('M1, M2: Suggest more asks for a new batch without every title shown so far', (tester) async {
    more = (shown) => [s('Old Drama', SuggestionReason.withinAge)];
    await pump(tester);
    await tester.tap(find.byKey(const Key('kid-suggestions-more')));
    await tester.pumpAndSettle();
    expect(moreAsked.single, {'Kite Day', 'Fox Hill', 'High Comedy'});
    expect(find.byKey(const Key('suggestion-Old Drama')), findsOneWidget);
    expect(find.text('Within Emma’s age, not seen yet'), findsOneWidget, reason: 'the fifth rule shows its line');
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    // Again: the first batch and the second are both left out.
    await tester.tap(find.byKey(const Key('kid-suggestions-more')));
    await tester.pumpAndSettle();
    expect(moreAsked.last, {'Kite Day', 'Fox Hill', 'High Comedy', 'Old Drama'});
  });

  testWidgets('Suggest more stops reading once the card is gone', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('kid-suggestions-more')));
    await tester.pumpAndSettle();
    expect(moreCancelled, isNotNull);
    expect(moreCancelled!(), isFalse, reason: 'the card is still there');
    await tester.pumpWidget(const SizedBox());
    expect(moreCancelled!(), isTrue, reason: 'the card has gone');
  });

  testWidgets('M3: the refresh asks the batch again from the top, says so, and forgets what was shown', (tester) async {
    more = (shown) => [s('Old Drama', SuggestionReason.withinAge)];
    await pump(tester);
    await tester.tap(find.byKey(const Key('kid-suggestions-more')));
    await tester.pumpAndSettle();
    final before = asked;
    await tester.tap(find.byKey(const Key('kid-suggestions-refresh')));
    await tester.pumpAndSettle();
    expect(asked, before + 1, reason: 'the batch was asked again');
    expect(find.text('Suggestions updated'), findsOneWidget);
    expect(find.byKey(const Key('suggestion-Kite Day')), findsOneWidget, reason: 'titles shown before can come back');
    await tester.tap(find.byKey(const Key('kid-suggestions-more')));
    await tester.pumpAndSettle();
    expect(moreAsked.last, {
      'Kite Day',
      'Fox Hill',
      'High Comedy',
    }, reason: 'what was shown before the refresh is forgotten');
  });

  testWidgets('M4: after a deeper search finds nothing, why, Show suggestions again, and the titles set aside', (
    tester,
  ) async {
    await SuggestionChoicesStore(prefs).putNotFor('kid-1', 'Grey Tower');
    answer = (_, _) => const [];
    await pump(tester);
    await tester.tap(find.byKey(const Key('kid-suggestions-show')));
    await tester.pumpAndSettle();
    expect(moreAsked, hasLength(1));
    expect(find.text('Nothing new for Emma'), findsOneWidget);
    expect(
      find.text('Emma can already see every title within their age on the server, or it’s set aside.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('kid-suggestions-show')), findsOneWidget, reason: 'it can be asked again later');
    expect(find.text('Set aside: 1'), findsOneWidget);
  });

  testWidgets('open: each row says why, by its first rule (K2)', (tester) async {
    await pump(tester);
    expect(find.text('Suggestions for Emma'), findsOneWidget);
    expect(find.text('Same genre as Paper Boats, which Emma watched'), findsOneWidget);
    expect(find.text('New on the server'), findsOneWidget);
    expect(find.text('Rated 8.1 on the server'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('suggestion-Fox Hill')), matching: find.text('Series')),
      findsOneWidget,
    );
  });

  testWidgets('in French, the rating takes a comma', (tester) async {
    await pump(tester, locale: const Locale('fr'));
    expect(find.text('Noté 8,1 sur le serveur'), findsOneWidget);
    expect(find.text('Suggestions pour Emma'), findsOneWidget);
  });

  for (final (locale, above, unrated) in [
    (const Locale('en'), 'A bit above Emma’s age (11+)', 'No age rating: check before adding'),
    (const Locale('fr'), 'Un peu au-dessus de son âge (11+)', 'Sans classification d’âge : à vérifier'),
  ]) {
    testWidgets('R1 in ${locale.languageCode}: a title a bit above the age, and one with no rating', (tester) async {
      answer = (_, _) => [s('Kite Day', SuggestionReason.aboveAge, age: 11), s('Fox Hill', SuggestionReason.noRating)];
      await pump(tester, locale: locale);
      expect(find.text(above), findsOneWidget);
      expect(find.text(unrated), findsOneWidget);
    });
  }

  testWidgets('Not now: the row leaves, the toast says for how long, Undo brings it back (K6)', (tester) async {
    await pump(tester);
    await tester.tap(find.descendant(of: find.byKey(const Key('suggestion-Kite Day')), matching: find.text('Not now')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    expect(find.text('2 suggestions'), findsOneWidget);
    expect(find.text('Hidden for 3 months'), findsOneWidget);
    final store = SuggestionChoicesStore(prefs);
    expect(store.notNow('kid-1', now: DateTime.now()).keys, ['Kite Day']);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion-Kite Day')), findsOneWidget);
    expect(store.notNow('kid-1', now: DateTime.now()), isEmpty);
  });

  testWidgets('Not for Emma is in the menu, and lasting (K3)', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('suggestion-menu-High Comedy')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not for Emma'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion-High Comedy')), findsNothing);
    expect(find.text("Won't be suggested to Emma again"), findsOneWidget);
    expect(SuggestionChoicesStore(prefs).notFor('kid-1'), ['High Comedy']);
  });

  testWidgets('a new batch after a write does not top the card up (K5)', (tester) async {
    answer = (kinds, ask) => [...both, if (ask > 0) s('Arrived Later', SuggestionReason.newOnServer)];
    final container = await pump(tester);
    await tester.tap(find.descendant(of: find.byKey(const Key('suggestion-Kite Day')), matching: find.text('Not now')));
    await tester.pumpAndSettle();

    // What a write does: the overview is refreshed, and the batch asked again.
    container.invalidate(kidSuggestionsProvider);
    await tester.pumpAndSettle();
    expect(asked, greaterThan(1), reason: 'control: the batch really was asked again');
    expect(find.byKey(const Key('suggestion-Arrived Later')), findsNothing);
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    expect(find.text('2 suggestions'), findsOneWidget);
  });

  testWidgets('Films narrows the batch, is kept, and the card stays to undo it', (tester) async {
    answer = (kinds, _) => kinds == SuggestionKinds.films ? const [] : both;
    await pump(tester);
    await tester.tap(find.text('Films'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    expect(find.byKey(const Key('kid-suggestions')), findsOneWidget, reason: 'or the choice could not be undone');
    expect(SuggestionChoicesStore(prefs).kinds('kid-1'), SuggestionKinds.films);
  });

  testWidgets('Add opens the assign sheet with Emma already switched on (K4)', (tester) async {
    await pump(tester);
    await tester.tap(find.descendant(of: find.byKey(const Key('suggestion-Kite Day')), matching: find.text('Add')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final view = tester.widget<AssignView>(find.byType(AssignView));
    expect(view.item.id, 'Kite Day');
    expect(view.preselectChildId, 'kid-1');
    // Nothing was applied, so the row stays.
    expect(find.byKey(const Key('suggestion-Kite Day'), skipOffstage: false), findsOneWidget);
  });

  for (final part in ['open', 'title']) {
    testWidgets('a suggestion\'s ${part == 'open' ? 'poster' : 'title'}, tapped, opens the title as the Library does', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byType(AssignView), findsNothing, reason: 'control: no sheet before the tap');
      await tester.tap(find.byKey(Key('suggestion-$part-Kite Day')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final view = tester.widget<AssignView>(find.byType(AssignView));
      expect(view.item.id, 'Kite Day');
      expect(view.preselectChildId, isNull, reason: 'looking is not adding: nothing is switched on');
      expect(find.byKey(const Key('suggestion-Kite Day'), skipOffstage: false), findsOneWidget);
    });
  }

  testWidgets('the poster tapped, then Apply in its sheet: the row leaves, as after Add', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('suggestion-open-Kite Day')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AssignView>(find.byType(AssignView)).preselectChildId,
      isNull,
      reason: 'control: the tap sheet',
    );
    final host = tester.state(find.byType(AssignView)) as AssignSheetHost;
    host.reportAndClose(
      diff: TagDiff([TagChange(child: emma.user, label: 'kids-emma', adding: true)]),
      counts: Future.value(const {'kid-1': 1}),
      libraryTotal: 10,
      undo: () async {},
      touching: const {'kid-1'},
    );
    await tester.pumpAndSettle();
    expect(find.byType(AssignView), findsNothing, reason: 'control: the sheet closed');
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    expect(find.text('2 suggestions'), findsOneWidget);
  });

  testWidgets('the sheet opened that way has the child switched on, and nobody else', (tester) async {
    const item = LibraryItem(id: 'Kite Day', name: 'Kite Day', type: 'Movie', tags: []);
    const request = AssignRequest(session: session, item: item);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          // Rows that never arrive: what is asserted is the pending toggle,
          // which the sheet holds whether its rows have loaded or not.
          assignRowsProvider(request).overrideWith((ref) => Completer<List<AssignRow>>().future),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AssignView(session: session, item: item, preselectChildId: 'kid-1', onClose: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(AssignView)));
    expect(container.read(assignSheetControllerProvider(request)).pending, {'kid-1': true});
  });

  testWidgets('neither a rating limit nor a birth year: the card says why there are none', (tester) async {
    answer = (_, _) => const [];
    final unlimited = KidSummary(
      user: const JellyfinUser(
        id: 'kid-2',
        name: 'Leo',
        policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-leo']),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(412, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          childLibraryCountsProvider(
            const ChildLibrariesRequest(session: session, childId: 'kid-2'),
          ).overrideWith((ref) async => const []),
          kidSuggestionsProvider.overrideWith((ref, request) async => const <Suggestion>[]),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: KidCard(kid: unlimited, session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leo'));
    await tester.pumpAndSettle();
    expect(find.text('Set an age limit or birth year to get suggestions.'), findsOneWidget);
    expect(find.byKey(const Key('kid-suggestions')), findsNothing);
  });

  testWidgets('with a birth year, no such line', (tester) async {
    answer = (_, _) => const [];
    await pump(tester);
    expect(find.byKey(const Key('kid-suggestions-need-limit')), findsNothing);
  });

  testWidgets('Add, then Apply in the sheet: the row leaves (K5)', (tester) async {
    await pump(tester);
    await tester.tap(find.descendant(of: find.byKey(const Key('suggestion-Kite Day')), matching: find.text('Add')));
    await tester.pumpAndSettle();
    // The sheet's own success path: what the controller calls once a write
    // has gone through, with the counts the server would confirm.
    final host = tester.state(find.byType(AssignView)) as AssignSheetHost;
    host.reportAndClose(
      diff: TagDiff([TagChange(child: emma.user, label: 'kids-emma', adding: true)]),
      counts: Future.value(const {'kid-1': 1}),
      libraryTotal: 10,
      undo: () async {},
      touching: const {'kid-1'},
    );
    await tester.pumpAndSettle();
    expect(find.byType(AssignView), findsNothing, reason: 'control: the sheet closed');
    expect(find.byKey(const Key('suggestion-Kite Day')), findsNothing);
    expect(find.text('2 suggestions'), findsOneWidget);
  });

  testWidgets('Add, then the sheet closed without applying: the row stays', (tester) async {
    await pump(tester);
    await tester.tap(find.descendant(of: find.byKey(const Key('suggestion-Kite Day')), matching: find.text('Add')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(AssignView))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(AssignView), findsNothing, reason: 'control: the sheet closed');
    expect(find.byKey(const Key('suggestion-Kite Day')), findsOneWidget);
    expect(find.text('3 suggestions'), findsOneWidget);
  });

  testWidgets("a rating limit: the lead says so; age only: it says the child's age", (tester) async {
    await pump(tester);
    expect(find.text("From your server, within Emma's rating limit, not shared with Emma yet."), findsOneWidget);

    final byAge = KidSummary(
      user: const JellyfinUser(
        id: 'kid-1',
        name: 'Emma',
        policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-emma']),
      ),
      birthYear: 2016,
    );
    // A new scope, not the first one re-pumped with other overrides.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          childLibraryCountsProvider(
            const ChildLibrariesRequest(session: session, childId: 'kid-1'),
          ).overrideWith((ref) async => const []),
          kidSuggestionsProvider.overrideWith((ref, request) async => both),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: KidCard(kid: byAge, session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (find.byKey(const Key('kid-suggestions')).evaluate().isEmpty) {
      await tester.tap(find.text('Emma'));
      await tester.pumpAndSettle();
    }
    expect(find.text("From your server, suitable for Emma's age, not shared with Emma yet."), findsOneWidget);
    expect(find.text("From your server, within Emma's rating limit, not shared with Emma yet."), findsNothing);
  });
}
