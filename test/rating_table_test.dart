// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/rating_table.dart';

void main() {
  test('every spelling belongs to one row only, so no rating is read two ways', () {
    final seen = <String, RatingTableRow>{};
    for (final row in builtInRatingTable) {
      for (final name in row.names) {
        final key = normalizeRatingName(name);
        expect(seen[key], isNull, reason: '"$name" is listed twice');
        seen[key] = row;
      }
    }
  });

  test('every age is an age: 0 to 18', () {
    for (final row in builtInRatingTable) {
      expect(row.age, inInclusiveRange(0, 18), reason: row.names.first);
    }
  });

  test('each sourced rating reads as its issuing body says', () {
    const expected = {
      'TP': 0,
      'Tous publics': 0,
      'Tous public': 0,
      '-10': 10,
      '-12': 12,
      '-16': 16,
      '-18': 18,
      'FSK 0': 0,
      'FSK-6': 6,
      'FSK 12': 12,
      'FSK 16': 16,
      'FSK 18': 18,
      '12A': 12,
      '12': 12,
      '15': 15,
      '18': 18,
      'R18': 18,
      'U': 0,
      'G': 0,
      'PG': 10,
      'PG-13': 13,
      'R': 17,
      'NC-17': 18,
      'TV-Y': 0,
      'TV-Y7': 7,
      'TV-G': 0,
      'TV-PG': 10,
      'TV-14': 14,
      'TV-MA': 18,
    };
    for (final MapEntry(key: name, value: age) in expected.entries) {
      expect(builtInRowFor(name)?.age, age, reason: name);
    }
  });

  test('each rating is filed under its own system', () {
    expect(builtInRowFor('-10')!.system, RatingSystem.frenchTv);
    expect(builtInRowFor('-12')!.system, RatingSystem.frenchCinema);
    expect(builtInRowFor('FSK 12')!.system, RatingSystem.german);
    expect(builtInRowFor('12A')!.system, RatingSystem.british);
    expect(builtInRowFor('PG')!.system, RatingSystem.usFilm, reason: 'one system per name');
    expect(builtInRowFor('TV-14')!.system, RatingSystem.usTv);
  });

  test('case and spacing are not a difference', () {
    expect(builtInRowFor('  fsk   12 ')?.age, 12);
    expect(builtInRowFor('tous PUBLICS')?.age, 0);
    expect(builtInRowFor('r18')?.age, 18);
  });

  test('anything else is unknown, never guessed from a near spelling', () {
    for (final name in ['FSK12', 'FSK 14', '-14', '12+', 'CH-12', 'PG13', 'TV-14-V', 'NR', '', null]) {
      expect(builtInRowFor(name), isNull, reason: '$name');
    }
  });

  test('each age says where it comes from: the body, its guidance, or the measured ladder', () {
    expect(builtInRowFor('NC-17')!.basis, RatingBasis.body);
    expect(builtInRowFor('FSK 12')!.basis, RatingBasis.body);
    expect(builtInRowFor('U')!.basis, RatingBasis.guidance);
    for (final name in ['G', 'PG', 'PG-13', 'R', 'TV-Y', 'TV-Y7', 'TV-G', 'TV-PG', 'TV-14']) {
      expect(builtInRowFor(name)!.basis, RatingBasis.ladder, reason: name);
    }
    expect(builtInRowFor('TV-MA')!.basis, RatingBasis.serverShows, reason: 'the ladder says 17; shown from 18');
  });

  test("PG's British reading is kept for the parent to choose, never looked up", () {
    final british = alternativeRatingRows.single;
    expect(british.names, ['PG']);
    expect((british.age, british.system, british.basis), (8, RatingSystem.british, RatingBasis.guidance));
    expect(builtInRowFor('PG')!.age, 10);
  });
}
