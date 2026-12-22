// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/age_suitability.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/parental_rating.dart';

/// The whole truth table for the age hint.
///
/// Most of this is about [AgeSuitability.unknown]. Four different situations
/// land there, and a helper that read any of them as "fine" would be wrong
/// exactly where a parent is trusting it — so each gets its own test rather
/// than being covered by one.
void main() {
  /// The measured US ladder, values as the server reports them.
  final ladder = ParentalRatingLadder.fromJson(<Object>[
    <String, dynamic>{'Name': 'Unrated'},
    <String, dynamic>{'Name': 'Approved', 'Value': 0},
    <String, dynamic>{'Name': 'G', 'Value': 0},
    <String, dynamic>{'Name': 'TV-Y7', 'Value': 7},
    <String, dynamic>{'Name': 'PG', 'Value': 10},
    <String, dynamic>{'Name': 'PG-13', 'Value': 13},
    <String, dynamic>{'Name': 'R', 'Value': 17},
    <String, dynamic>{'Name': '21', 'Value': 21},
    <String, dynamic>{'Name': 'XXX', 'Value': 1000},
    <String, dynamic>{'Name': 'Banned', 'Value': 1001},
  ]);

  LibraryItem film({String? rating}) =>
      LibraryItem(id: 'a', name: 'Paddington', type: 'Movie', tags: const [], officialRating: rating);

  AgeSuitability check({String? rating, int? age}) => suitabilityFor(
    item: film(rating: rating),
    ladder: ladder,
    childAge: age,
  );

  group('the comparison itself', () {
    test('a rating at or below the age suits', () {
      expect(check(rating: 'G', age: 7), AgeSuitability.suitsAge);
      expect(check(rating: 'TV-Y7', age: 7), AgeSuitability.suitsAge);
      expect(check(rating: 'PG', age: 12), AgeSuitability.suitsAge);
    });

    test('a rating above the age does not', () {
      expect(check(rating: 'PG-13', age: 7), AgeSuitability.aboveAge);
      expect(check(rating: 'R', age: 13), AgeSuitability.aboveAge);
    });

    test('the boundary is inclusive — 13 suits a thirteen-year-old', () {
      expect(check(rating: 'PG-13', age: 13), AgeSuitability.suitsAge);
      expect(check(rating: 'PG-13', age: 12), AgeSuitability.aboveAge);
    });

    test('a rating name is matched case-insensitively', () {
      // `OfficialRating` is written by whichever provider scraped the file and
      // does not reliably match the ladder's capitalisation.
      expect(check(rating: 'pg-13', age: 13), AgeSuitability.suitsAge);
      expect(check(rating: '  R  ', age: 20), AgeSuitability.suitsAge);
    });
  });

  group('the four ways it must answer "not known"', () {
    test('the item has no OfficialRating at all', () {
      // Arguably the majority case in a self-hosted library. Reading absence as
      // suitability is the failure this whole enum exists to prevent.
      expect(check(rating: null, age: 7), AgeSuitability.unknown);
      expect(check(rating: '', age: 7), AgeSuitability.unknown);
    });

    test('the rating is neither on the server\'s ladder nor states an age', () {
      expect(check(rating: 'Rated PG', age: 7), AgeSuitability.unknown);
      expect(check(rating: 'NR', age: 7), AgeSuitability.unknown);
      expect(check(rating: 'CH-12/8', age: 30), AgeSuitability.unknown, reason: 'two numbers: ambiguous');
    });

    test('no birth year has been entered for the child', () {
      expect(check(rating: 'R', age: null), AgeSuitability.unknown);
    });

    test('the ladder value is a sentinel rather than an age', () {
      // 1000 and 1001 are ordering values. Comparing an age against them would
      // answer "above their age" for the right reason by accident, and the same
      // arithmetic would mis-handle whatever a different locale introduces.
      expect(check(rating: 'XXX', age: 7), AgeSuitability.unknown);
      expect(check(rating: 'Banned', age: 40), AgeSuitability.unknown);
      // The last real rung still works, so the cut-off is not swallowing them.
      expect(check(rating: '21', age: 21), AgeSuitability.suitsAge);
    });
  });

  group('unknown is never quietly suitable', () {
    test('an unrated item is not treated as safe for a young child', () {
      // The sharpest statement of the rule: same child, same answer expected,
      // and the two must not collapse into one.
      expect(check(rating: null, age: 4), isNot(AgeSuitability.suitsAge));
      expect(check(rating: 'G', age: 4), AgeSuitability.suitsAge);
    });

    test('an empty ladder answers unknown rather than suiting everything', () {
      // The ladder is fetched, so it can fail to load. When it does, every
      // rating becomes unrecognisable — which is a don't-know, not a pass.
      expect(
        suitabilityFor(
          item: film(rating: 'NR'),
          ladder: const ParentalRatingLadder.empty(),
          childAge: 4,
        ),
        AgeSuitability.unknown,
      );
      // Garfin's own table needs no ladder: a rating it has keeps its age.
      expect(
        suitabilityFor(
          item: film(rating: 'R'),
          ladder: const ParentalRatingLadder.empty(),
          childAge: 4,
        ),
        AgeSuitability.aboveAge,
      );
    });
  });

  group('the age the hint compares against', () {
    test('it is the age the child is guaranteed to have reached', () {
      // Born 2013. On 2026-08-05 they are 13 only if their birthday has
      // passed; with a November one they are 12. Only the year is stored, so
      // the hint takes the lower.
      expect(guaranteedAge(birthYear: 2013, today: DateTime(2026, 8, 5)), 12);
    });

    test('erring low points the residual error at aboveAge, not suitsAge', () {
      // The asymmetry this whole feature runs on, applied to its own
      // arithmetic. Taking the higher age would have read a 13-rated title as
      // suiting a child who is still 12 — systematic, invisible, and pointed
      // the wrong way for roughly half of children at any moment.
      final age = guaranteedAge(birthYear: 2013, today: DateTime(2026, 8, 5));

      expect(check(rating: 'PG-13', age: age), AgeSuitability.aboveAge);
      // And the naive arithmetic would have said the opposite.
      expect(check(rating: 'PG-13', age: age + 1), AgeSuitability.suitsAge);
    });

    test('it does not depend on the month, only the year', () {
      // The whole point of storing a year: the answer must not lurch on
      // 1 January for a child born in December.
      expect(
        guaranteedAge(birthYear: 2013, today: DateTime(2026, 1, 1)),
        guaranteedAge(birthYear: 2013, today: DateTime(2026, 12, 31)),
      );
    });
  });

  group('a name the ladder does not know: its own age', () {
    test('all-ages names are 0, in either case', () {
      for (final name in ['TP', 'Tous publics', 'U', 'g', 'TV-Y', 'TV-G', '0+']) {
        expect(ageFromRatingName(name), 0, reason: name);
      }
    });

    test('a single number is that age, whatever surrounds it', () {
      expect(ageFromRatingName('CH-12'), 12);
      expect(ageFromRatingName('-12'), 12);
      expect(ageFromRatingName('12+'), 12);
      expect(ageFromRatingName('FSK 12'), 12);
      expect(ageFromRatingName(' 16 '), 16);
      expect(ageFromRatingName('CH-0'), 0);
    });

    test('two numbers, or none, say no age', () {
      expect(ageFromRatingName('CH-12/8'), isNull);
      expect(ageFromRatingName('R'), isNull);
      expect(ageFromRatingName('AA'), isNull);
      expect(ageFromRatingName(''), isNull);
      expect(ageFromRatingName(null), isNull);
    });

    test('on a ladder that knows none of them, the hint reads them', () {
      // The CH ladder measured on 12.4.0: eight rungs, none of these.
      final ch = ParentalRatingLadder.fromJson(<Object>[
        <String, dynamic>{'Name': 'Unrated'},
        <String, dynamic>{'Name': 'Approved', 'Value': 0},
        <String, dynamic>{'Name': '10', 'Value': 10},
        <String, dynamic>{'Name': '13', 'Value': 13},
        <String, dynamic>{'Name': '14', 'Value': 14},
        <String, dynamic>{'Name': '21', 'Value': 21},
        <String, dynamic>{'Name': 'XXX', 'Value': 1000},
      ]);
      AgeSuitability onCh(String rating, int age) => suitabilityFor(
        item: film(rating: rating),
        ladder: ch,
        childAge: age,
      );
      expect(onCh('TP', 5), AgeSuitability.suitsAge);
      expect(onCh('U', 5), AgeSuitability.suitsAge);
      expect(onCh('CH-6', 5), AgeSuitability.aboveAge);
      expect(onCh('CH-6', 6), AgeSuitability.suitsAge);
      expect(onCh('CH-16', 12), AgeSuitability.aboveAge);
      expect(onCh('1080', 30), AgeSuitability.unknown, reason: 'past 21 is not an age');
    });

    test('the ladder wins over the reading rule where it knows the name', () {
      // Measured on 12.1: `M/12` scores 13.
      final odd = ParentalRatingLadder.fromJson(<Object>[
        <String, dynamic>{'Name': 'M/12', 'Value': 13},
      ]);
      expect(
        suitabilityFor(
          item: film(rating: 'M/12'),
          ladder: odd,
          childAge: 12,
        ),
        AgeSuitability.aboveAge,
        reason: 'the server says 13, not the 12 in the name',
      );
    });
  });

  group("Garfin's own table comes first", () {
    int? on(List<Map<String, dynamic>> rungs, String rating) =>
        ratedAgeOf(film(rating: rating), ParentalRatingLadder.fromJson(rungs));

    test('over a ladder that scores the same name otherwise', () {
      // The server's built-in GB list scores a bare PG 8; the table keeps PG as the US 10.
      expect(
        on([
          <String, dynamic>{'Name': 'PG', 'Value': 8},
        ], 'PG'),
        10,
      );
      // The MPA: no one 17 and under; the ladder puts NC-17 at 17.
      expect(
        on([
          <String, dynamic>{'Name': 'NC-17', 'Value': 17},
        ], 'NC-17'),
        18,
      );
      expect(
        on([
          <String, dynamic>{'Name': '12', 'Value': 13},
        ], '12'),
        12,
        reason: "the BBFC's 12",
      );
    });

    test('a rating it lacks still takes the ladder, then the reading rule', () {
      expect(
        on([
          <String, dynamic>{'Name': 'TV-Y7-FV', 'Value': 7},
        ], 'TV-Y7-FV'),
        7,
      );
      expect(on(const [], 'CH-12'), 12, reason: 'no official Swiss list: the number in the name');
      expect(on(const [], 'Rated X'), isNull);
    });

    test('the US ratings a parent meets, with no ladder at all', () {
      for (final (name, age) in [('TV-14', 14), ('R', 17), ('PG-13', 13), ('TV-PG', 10)]) {
        expect(on(const [], name), age, reason: name);
      }
    });

    test("TV-MA reads as 18, where the server first shows it at the default sub-level, not the ladder's 17", () {
      expect(on(const [], 'TV-MA'), 18);
      expect(
        on([
          <String, dynamic>{'Name': 'TV-MA', 'Value': 17},
        ], 'TV-MA'),
        18,
      );
    });
  });

  group('the ladder\'s inverse lookup', () {
    test('a name has one value even though a value has many names', () {
      expect(ladder.valueFor('PG'), 10);
      expect(ladder.valueFor('G'), 0);
      // The forward direction is the ambiguous one — three names at 0 here.
      expect(ladder.namesFor(0), ['Approved', 'G']);
    });

    test('a valueless rung is not findable by name', () {
      // `Unrated` carries no `Value`, so there is no score to return for it.
      expect(ladder.valueFor('Unrated'), isNull);
    });

    test('an unknown name is null, not zero', () {
      expect(ladder.valueFor('Rated PG'), isNull);
      expect(ladder.valueFor(null), isNull);
    });
  });
}
