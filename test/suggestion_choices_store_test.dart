// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// *Not now* and *Not for this child*, kept on the phone.
///
/// Against the real `shared_preferences`, like the birth-year store: the
/// claims are about what is on disk, and `SECURITY.md` lists every key.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late SuggestionChoicesStore store;
  final now = DateTime.utc(2026, 11, 15, 12);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    store = SuggestionChoicesStore(prefs);
  });

  group('the Not now period', () {
    test('three months unless chosen otherwise', () {
      expect(store.period, NotNowPeriod.threeMonths);
    });

    test('a chosen period is kept', () async {
      await store.setPeriod(NotNowPeriod.oneYear);
      expect(SuggestionChoicesStore(prefs).period, NotNowPeriod.oneYear);
    });

    test('counted in calendar months; a missing day falls to the month end', () {
      expect(NotNowPeriod.threeMonths.until(DateTime.utc(2026, 11, 15)), DateTime.utc(2027, 2, 15));
      expect(NotNowPeriod.sixMonths.until(DateTime.utc(2026, 8, 31)), DateTime.utc(2027, 2, 28));
      expect(NotNowPeriod.oneYear.until(DateTime.utc(2028, 2, 29)), DateTime.utc(2029, 2, 28));
      expect(NotNowPeriod.threeMonths.until(DateTime.utc(2026, 12, 1)), DateTime.utc(2027, 3, 1));
    });
  });

  group('Not now', () {
    test('kept per child until its date, then gone by itself', () async {
      final until = await store.putNotNow('mia', 'film-1', now: now);
      expect(until, DateTime.utc(2027, 2, 15, 12));
      expect(store.notNow('mia', now: now), {'film-1': until});
      expect(store.notNow('leo', now: now), isEmpty, reason: 'per child');
      expect(store.notNow('mia', now: until), isEmpty, reason: 'back on its date');
    });

    test('uses the period in force when it is set', () async {
      await store.setPeriod(NotNowPeriod.sixMonths);
      expect(await store.putNotNow('mia', 'film-1', now: now), DateTime.utc(2027, 5, 15, 12));
    });

    test('undo takes it back at once', () async {
      await store.putNotNow('mia', 'film-1', now: now);
      await store.clearNotNow('mia', 'film-1');
      expect(store.notNow('mia', now: now), isEmpty);
    });

    test('a write drops entries already past', () async {
      await store.putNotNow('mia', 'old', now: now);
      final later = DateTime.utc(2027, 3, 1);
      await store.putNotNow('mia', 'new', now: later);
      expect(prefs.getString('suggest_not_now_mia'), isNot(contains('old')));
    });

    test('a damaged entry on disk reads as none, not as an error', () async {
      await prefs.setString('suggest_not_now_mia', '{not json');
      expect(store.notNow('mia', now: now), isEmpty);
    });
  });

  group('Not for this child', () {
    test('kept per child, in order, once each', () async {
      await store.putNotFor('mia', 'b');
      await store.putNotFor('mia', 'a');
      await store.putNotFor('mia', 'b');
      expect(store.notFor('mia'), ['b', 'a']);
      expect(store.notFor('leo'), isEmpty);
      expect(store.childrenWithNotFor(), {'mia'});
    });

    test('undo puts the title back among the suggestions', () async {
      await store.putNotFor('mia', 'a');
      await store.clearNotFor('mia', 'a');
      expect(store.notFor('mia'), isEmpty);
      expect(store.childrenWithNotFor(), isEmpty);
    });
  });

  test('films, series or both: both unless chosen, per child', () async {
    expect(store.kinds('mia'), SuggestionKinds.both);
    await store.setKinds('mia', SuggestionKinds.films);
    expect(SuggestionChoicesStore(prefs).kinds('mia'), SuggestionKinds.films);
    expect(store.kinds('leo'), SuggestionKinds.both);
  });

  test("a household's placed ratings: by name, whatever the spacing or case, and taken back", () async {
    expect(store.placedRatings(), isEmpty);
    await store.placeRating('  Tous  Publics ', 3);
    await store.placeRating('NR', 7);
    await store.placeRating('nr', 9);
    expect(store.placedRatings(), {'tous publics': 3, 'nr': 9});
    await store.unplaceRating('NR ');
    expect(store.placedRatings(), {'tous publics': 3});
  });

  test("a child's line and answers: per child, set and taken back", () async {
    expect(store.lineFor('mia'), isNull, reason: 'the age from the birth year');
    await store.setLine('mia', 7);
    await store.setRatingAnswer('mia', 'PG-13', RatingAnswer.bitYoung);
    await store.setRatingAnswer('mia', 'TP', RatingAnswer.no);
    await store.setRatingAnswer('mia', 'tp', RatingAnswer.yes);
    expect((store.lineFor('mia'), store.lineFor('leo')), (7, null));
    expect(store.ratingAnswers('mia'), {'pg-13': RatingAnswer.bitYoung, 'tp': RatingAnswer.yes});
    expect(store.ratingAnswers('leo'), isEmpty);
    await store.setLine('mia', null);
    await store.setRatingAnswer('mia', 'PG-13', null);
    expect(store.lineFor('mia'), isNull);
    expect(store.ratingAnswers('mia'), {'tp': RatingAnswer.yes});
  });

  test('clearAll forgets every choice but keeps the period', () async {
    await store.setPeriod(NotNowPeriod.oneYear);
    await store.placeRating('NR', 7);
    await store.setLine('mia', 7);
    await store.setRatingAnswer('mia', 'TP', RatingAnswer.no);
    await store.putNotNow('mia', 'a', now: now);
    await store.putNotFor('mia', 'b');
    await store.setKinds('mia', SuggestionKinds.series);
    await prefs.setInt('birth_year_mia', 2017);
    await store.clearAll();
    expect(store.notNow('mia', now: now), isEmpty);
    expect(store.notFor('mia'), isEmpty);
    expect(store.kinds('mia'), SuggestionKinds.both, reason: 'per child, so per server');
    expect(store.period, NotNowPeriod.oneYear);
    expect(store.lineFor('mia'), isNull, reason: 'per child, so per server');
    expect(store.ratingAnswers('mia'), isEmpty);
    expect(store.placedRatings(), {'nr': 7}, reason: "the household's reading of ratings is the phone's");
    expect(prefs.getInt('birth_year_mia'), 2017, reason: "another store's key is not touched");
  });
}
