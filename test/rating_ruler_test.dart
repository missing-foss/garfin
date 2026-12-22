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
import 'package:garfin/models/rating_ruler.dart';
import 'package:garfin/models/rating_table.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/repositories/birth_year_store.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:garfin/screens/ratings_ruler_screen.dart';
import 'package:garfin/screens/ratings_table_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// *Ratings on a ruler* (T4): the layout, the live count, and placing a
/// rating by tapping or dragging its chip. Children and counts are invented.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the count under the ruler', () {
    const counts = {'U': 3, '-12': 2, 'CH-6': 1, 'NR': 2, 'AA': 1};
    const ladder = ParentalRatingLadder([]);
    int n({Map<String, RatingAnswer> answers = const {}, Map<String, int> placed = const {}, int? cap, int? age = 7}) =>
        suggestableTitles(counts: counts, answers: answers, placed: placed, ladder: ladder, cap: cap, age: age);

    test('titles within the line or the two years above it; a rating with no age is not counted', () {
      expect(n(), 4, reason: 'U (all ages) 3 and CH-6 1; -12 is past 7 + 2; NR and AA have no age');
      expect(n(age: 10), 6, reason: '-12 now in the band above the line');
      expect(n(placed: {'nr': 4}), 6, reason: 'NR placed at 4');
    });

    test("the child's answers come first, and no line and no cap means nothing", () {
      expect(n(answers: {'-12': RatingAnswer.yes}), 6);
      expect(n(answers: {'u': RatingAnswer.no}), 1, reason: 'answers are kept by the normalized name');
      expect(n(age: null), 0);
    });
  });

  group('TP, an open rating (design §2b)', () {
    const ladder = ParentalRatingLadder([]);
    int n({Map<String, RatingAnswer> answers = const {}, Map<String, int> placed = const {}}) => suggestableTitles(
      counts: const {'TP': 3, 'U': 2},
      answers: answers,
      placed: placed,
      ladder: ladder,
      cap: null,
      age: 7,
    );

    test('not counted until placed or answered: whether a TP title shows a children\'s sign is the title\'s', () {
      expect(n(), 2, reason: 'U only');
      expect(n(placed: {'tp': 0}), 5, reason: 'placed: the household has said what TP means here');
      expect(n(placed: {'tp': 12}), 2, reason: 'placed above the line');
      expect(n(answers: {'tp': RatingAnswer.yes}), 5, reason: "the child's Yes");
    });

    test('only TP is open: FSK 0, U and G say a film suits all ages', () {
      expect(
        [
          for (final r in ['TP', 'Tous publics', 'tous  public']) needsChildrensSign(r, const {}),
        ],
        [true, true, true],
      );
      expect([
        for (final r in ['FSK 0', 'U', 'G', 'TV-Y', '-12']) needsChildrensSign(r, const {}),
      ], everyElement(false));
      expect(needsChildrensSign('TP', const {'tp': 0}), isFalse);
    });

    test("with the title's children's sign, within the line", () {
      const placed = <String, int>{};
      expect(
        ratedFit(
          rating: 'TP',
          answers: const {},
          placed: placed,
          ladder: ladder,
          cap: null,
          age: 7,
          childrensSign: true,
        ),
        isNotNull,
      );
      expect(ratedFit(rating: 'TP', answers: const {}, placed: placed, ladder: ladder, cap: null, age: 7), isNull);
      expect(
        ratedFit(
          rating: 'TP',
          answers: const {'tp': RatingAnswer.no},
          placed: placed,
          ladder: ladder,
          cap: null,
          age: 7,
          childrensSign: true,
        ),
        isNull,
        reason: "the child's No still comes first",
      );
    });
  });

  group('the layout', () {
    test('chips that would touch go up a row; apart, they share the bottom one', () {
      final slots = layOutRuler(centres: [100, 104, 300], widths: [40, 40, 40], width: 400);
      expect(slots.map((s) => s.row), [0, 1, 0]);
      expect(slots[0].left, 80);
    });

    test('two chips closer than the gap go up a row, even if they would not touch', () {
      // 80–120, then 123–163: 3 apart, under the gap of 6.
      expect(layOutRuler(centres: [100, 143], widths: [40, 40], width: 400).map((s) => s.row), [0, 1]);
      expect(layOutRuler(centres: [100, 146], widths: [40, 40], width: 400).map((s) => s.row), [0, 0]);
    });

    test('a chip at either end stays on the ruler', () {
      final slots = layOutRuler(centres: [0, 400], widths: [50, 50], width: 400);
      expect(slots.map((s) => s.left), [0, 350]);
    });

    test('an age and its place on the ruler agree', () {
      for (var a = 0; a <= 18; a++) {
        expect(ageAt(xOfAge(a, start: 20, end: 380), start: 20, end: 380), a);
      }
      expect(ageAt(-50, start: 20, end: 380), 0);
      expect(ageAt(999, start: 20, end: 380), 18);
    });
  });

  group('the screen', () {
    const session = AuthSession(
      serverUrl: 'http://host:8096',
      accessToken: 'token',
      userId: 'admin-1',
      userName: 'Parent',
    );

    JellyfinUser child(String id, String name, {int? cap}) => JellyfinUser(
      id: id,
      name: name,
      policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-$id'], maxParentalRating: cap),
    );

    late SharedPreferences prefs;
    late FakeJellyfinServer server;

    /// 3 U, 2 -12, 1 CH-6, 2 NR and 1 AA (no age), 1 unrated.
    const ratings = ['U', 'U', 'U', '-12', '-12', 'CH-6', 'NR', 'NR', 'AA', null];

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      await BirthYearStore(prefs).write('nina', DateTime.now().year - 8);
      server = FakeJellyfinServer();
      server.fallback(json: {'Items': <Object>[], 'TotalRecordCount': 0});
      server.onQuery(
        '/Items',
        (q) => q['Fields'] == 'OfficialRating',
        json: {
          'Items': [
            for (final (i, r) in ratings.indexed)
              {'Id': 'f$i', 'Name': 'Film $i', 'Type': 'Movie', 'OfficialRating': ?r},
          ],
          'TotalRecordCount': ratings.length,
        },
      );
    });

    Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en'), Widget? home, int? ninaCap}) async {
      await tester.binding.setSurfaceSize(const Size(412, 1400));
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
                  KidFace(user: child('nina', 'Nina', cap: ninaCap), avatarUrl: null),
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
            home: home ?? const RatingsRulerScreen(session: session),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder chip(String name) => find.byKey(Key('ruler-chip-$name'));
    String live(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('ruler-live'))).data!;

    testWidgets("rated chips on the ruler, the rest apart; the child's line and its count", (tester) async {
      await pump(tester);
      for (final r in ['U', '-12', 'CH-6']) {
        expect(chip(r), findsOneWidget, reason: r);
      }
      expect(find.byKey(const Key('ruler-tray-NR')), findsOneWidget);
      expect(find.byKey(const Key('ruler-tray-AA')), findsOneWidget);
      expect(chip('NR'), findsNothing);
      expect(find.text('Nina · up to 7'), findsOneWidget);
      expect(live(tester), '4 titles can be suggested for Nina');

      double cx(Finder f) => tester.getCenter(f).dx;
      expect(cx(chip('U')), lessThan(cx(chip('CH-6'))));
      expect(cx(chip('CH-6')), lessThan(cx(chip('-12'))));
      final line = tester.getCenter(find.byKey(const Key('ruler-line'))).dx;
      expect(line, greaterThan(cx(chip('CH-6'))));
      expect(line, lessThan(cx(chip('-12'))));

      await tester.tap(find.byKey(const Key('ruler-kid-leo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ruler-line')), findsNothing);
      expect(live(tester), 'Leo has no line yet: set a birth year or an age in Settings');
    });

    group("the count reads the child as the suggestions do (control: 4 at Nina's birth-year age, 7)", () {
      testWidgets('the line set in Settings, not the birth-year age', (tester) async {
        await SuggestionChoicesStore(prefs).setLine('nina', 12);
        await pump(tester);
        expect(find.text('Nina · up to 12'), findsOneWidget);
        expect(live(tester), '6 titles can be suggested for Nina', reason: '-12 now within the line');
      });

      testWidgets("the child's server cap", (tester) async {
        await pump(tester, ninaCap: 5);
        expect(live(tester), '3 titles can be suggested for Nina', reason: 'CH-6 is above the cap of 5');
      });

      testWidgets("the child's answers: a No and a Yes", (tester) async {
        final store = SuggestionChoicesStore(prefs);
        await store.setRatingAnswer('nina', 'U', RatingAnswer.no);
        await store.setRatingAnswer('nina', '-12', RatingAnswer.yes);
        await pump(tester);
        expect(live(tester), '3 titles can be suggested for Nina', reason: 'U out (3), -12 in (2), CH-6 (1)');
      });
    });

    testWidgets('a rating this household placed, tapped on the ruler, can be put back', (tester) async {
      await SuggestionChoicesStore(prefs).placeRating('U', 12);
      await pump(tester);
      expect(live(tester), '1 title can be suggested for Nina', reason: 'control: U placed at 12');
      await tester.tap(chip('U'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('place-put-back')));
      await tester.pumpAndSettle();
      expect(SuggestionChoicesStore(prefs).placedRatings(), isEmpty);
      expect(live(tester), '4 titles can be suggested for Nina');
    });

    testWidgets('a rating read from the table, tapped, has no Put back: there is nothing to put back', (tester) async {
      await pump(tester);
      await tester.tap(chip('U'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('place-age-0')), findsOneWidget, reason: 'control: the dialog is open');
      expect(find.byKey(const Key('place-put-back')), findsNothing);
    });

    group('TP on the ruler', () {
      setUp(() {
        server.onQuery(
          '/Items',
          (q) => q['Fields'] == 'OfficialRating',
          json: {
            'Items': [
              for (final (i, r) in [...ratings, 'TP', 'TP'].indexed)
                {'Id': 'f$i', 'Name': 'Film $i', 'Type': 'Movie', 'OfficialRating': ?r},
            ],
            'TotalRecordCount': ratings.length + 2,
          },
        );
      });

      testWidgets('dashed, with a note, and left out of the count until placed', (tester) async {
        await pump(tester);
        expect(find.byKey(const Key('ruler-open-TP')), findsOneWidget);
        expect(find.byKey(const Key('ruler-open-U')), findsNothing, reason: 'U says all ages: not open');
        expect(find.byKey(const Key('ruler-open-note')), findsOneWidget);
        expect(live(tester), '4 titles can be suggested for Nina', reason: 'U 3 and CH-6 1, as without TP');
      });

      testWidgets('placed at an age: drawn as any placed rating, no note, and counted', (tester) async {
        await SuggestionChoicesStore(prefs).placeRating('TP', 0);
        await pump(tester);
        expect(chip('TP'), findsOneWidget, reason: 'control: on the ruler');
        expect(find.byKey(const Key('ruler-open-TP')), findsNothing);
        expect(find.byKey(const Key('ruler-open-note')), findsNothing);
        expect(live(tester), '6 titles can be suggested for Nina');
      });

      testWidgets('the note in French', (tester) async {
        await pump(tester, locale: const Locale('fr'));
        expect(
          tester.widget<Text>(find.byKey(const Key('ruler-open-note'))).data,
          startsWith("TP dit seulement qu'aucune loi"),
        );
      });
    });

    testWidgets('no two chips overlap, even with every rating at one age', (tester) async {
      for (final r in ['U', '-12', 'CH-6', 'NR', 'AA']) {
        await SuggestionChoicesStore(prefs).placeRating(r, 6);
      }
      await pump(tester);
      final rects = [
        for (final r in ['U', '-12', 'CH-6', 'NR', 'AA']) tester.getRect(chip(r)),
      ];
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i and $j');
        }
      }
      final ruler = tester.getRect(find.byKey(const Key('ruler')));
      for (final r in rects) {
        expect(ruler.contains(r.topLeft) && ruler.contains(r.bottomRight - const Offset(1, 1)), isTrue);
      }
    });

    testWidgets('a rating apart, tapped and placed, joins the ruler and the count', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('ruler-tray-NR')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('place-age-4')));
      await tester.pumpAndSettle();
      expect(chip('NR'), findsOneWidget);
      expect(find.byKey(const Key('ruler-tray-NR')), findsNothing);
      expect(SuggestionChoicesStore(prefs).placedRatings(), {'nr': 4});
      expect(live(tester), '6 titles can be suggested for Nina');
    });

    testWidgets('a chip dragged along the ruler is placed at the age it is dropped on', (tester) async {
      await pump(tester);
      final ruler = tester.getRect(find.byKey(const Key('ruler')));
      final step = (ruler.width - 40) / 18;
      await tester.drag(chip('-12'), Offset(-6 * step, 0));
      await tester.pumpAndSettle();
      expect(SuggestionChoicesStore(prefs).placedRatings(), {'-12': 6});
      expect(live(tester), '6 titles can be suggested for Nina');
    });

    testWidgets('a rating apart, dragged onto the ruler, is placed there', (tester) async {
      await pump(tester);
      final ruler = tester.getRect(find.byKey(const Key('ruler')));
      final step = (ruler.width - 40) / 18;
      final from = tester.getCenter(find.byKey(const Key('ruler-tray-AA')));
      final to = Offset(ruler.left + 20 + 15 * step, ruler.center.dy);
      await tester.dragFrom(from, to - from);
      await tester.pumpAndSettle();
      expect(SuggestionChoicesStore(prefs).placedRatings(), {'aa': 15});
      expect(chip('AA'), findsOneWidget);
    });

    testWidgets('opened from How ratings read here; reads the same in French', (tester) async {
      await pump(
        tester,
        locale: const Locale('fr'),
        home: const RatingsTableScreen(session: session),
      );
      await tester.scrollUntilVisible(find.byKey(const Key('ratings-open-ruler')), 200);
      await tester.tap(find.byKey(const Key('ratings-open-ruler')));
      await tester.pumpAndSettle();
      expect(find.byType(RatingsRulerScreen), findsOneWidget);
      expect(find.text('La règle des âges'), findsOneWidget);
      expect(find.text("Nina · jusqu'à 7 ans"), findsOneWidget);
      expect(live(tester), '4 titres peuvent être proposés pour Nina');
      expect(find.text('Pas encore placées'), findsOneWidget);
    });
  });
}
