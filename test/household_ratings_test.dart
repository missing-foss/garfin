// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/household_ratings.dart';
import 'package:garfin/models/parental_rating.dart';

/// *How ratings read here* (T2): the library's ratings, grouped as shown.
void main() {
  const ladder = ParentalRatingLadder([ParentalRating(name: 'AU-M', value: 15), ParentalRating(name: 'PG', value: 10)]);

  Map<RatingGroup, List<(String, int, int?)>> table(Map<String, int> counts, {Map<String, int> placed = const {}}) => {
    for (final e in householdTable(counts: counts, placed: placed, ladder: ladder).entries)
      e.key: [for (final r in e.value) (r.name, r.count, r.age)],
  };

  test('each rating in its group, in the screen order, sorted by age then name', () {
    final t = table({
      'NR': 23,
      'AA': 2,
      'CH-12': 50,
      'CH-6': 60,
      '-12': 80,
      'TP': 120,
      'FSK 12': 30,
      'U': 70,
      'PG': 45,
      'TV-MA': 3,
      'AU-M': 4,
      '12+': 9,
    });
    expect(t.keys.toList(), [
      RatingGroup.toPlace,
      RatingGroup.swiss,
      RatingGroup.frenchCinema,
      RatingGroup.german,
      RatingGroup.british,
      RatingGroup.usFilm,
      RatingGroup.usTv,
      RatingGroup.fromName,
      RatingGroup.fromServer,
    ]);
    expect(t[RatingGroup.toPlace], [('NR', 23, null), ('AA', 2, null)], reason: 'the most titles first');
    expect(t[RatingGroup.swiss], [('CH-6', 60, 6), ('CH-12', 50, 12)]);
    expect(t[RatingGroup.frenchCinema], [('TP', 120, 0), ('-12', 80, 12)]);
    expect(t[RatingGroup.usFilm], [('PG', 45, 10)], reason: 'the table, not the ladder, names its system');
    expect(t[RatingGroup.fromName], [('12+', 9, 12)]);
    expect(t[RatingGroup.fromServer], [('AU-M', 4, 15)]);
  });

  test("a placed rating moves to Placed here, from To place or from the table", () {
    final t = table({'NR': 23, 'TP': 120, 'AA': 2}, placed: {'nr': 4, 'tp': 3});
    expect(t[RatingGroup.placed], [('TP', 120, 3), ('NR', 23, 4)]);
    expect(t[RatingGroup.toPlace], [('AA', 2, null)]);
    expect(t.containsKey(RatingGroup.frenchCinema), isFalse, reason: 'an empty group is left out');
  });

  test("a CH rating the server's ladder knows reads from the server, not from its name", () {
    const known = ParentalRatingLadder([ParentalRating(name: 'CH-12', value: 14)]);
    final t = {
      for (final e in householdTable(counts: {'CH-12': 3, 'CH-6': 2}, placed: const {}, ladder: known).entries)
        e.key: [for (final r in e.value) (r.name, r.age)],
    };
    expect(t[RatingGroup.fromServer], [('CH-12', 14)], reason: "the ladder's score is the age it reads as");
    expect(t[RatingGroup.swiss], [('CH-6', 6)]);
  });

  test('an empty library: no groups', () {
    expect(table({}), isEmpty);
  });
}
