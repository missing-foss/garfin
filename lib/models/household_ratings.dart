// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'age_suitability.dart';
import 'parental_rating.dart';
import 'rating_table.dart';

/// Where a rating found in the library sits on *How ratings read here* (T2),
/// in the order the screen shows them.
enum RatingGroup {
  /// No age from anywhere: the parent places it, or it is left out of
  /// suggestions (design §5.4).
  toPlace,

  /// Placed by this household, whatever the table or the server says.
  placed,

  /// `CH-x`: no official list of ages exists yet, so the number in the name
  /// is read (`docs/design/rating-table.md`, the table's sources).
  swiss,
  frenchCinema,
  frenchTv,
  german,
  british,
  usFilm,
  usTv,

  /// Another name the number in it is read from (`12+`, `FSK 7`).
  fromName,

  /// Only the server's ladder knows it: the last resort.
  fromServer,
}

/// One rating found in the library.
class HouseholdRatingRow {
  const HouseholdRatingRow({required this.name, required this.count, required this.age});

  /// As the library carries it.
  final String name;

  /// How many films and series carry it.
  final int count;

  /// The age it reads as here; null in [RatingGroup.toPlace].
  final int? age;
}

/// The library's ratings ([counts], by name) grouped as T2 shows them, each
/// group sorted by age then name, with empty groups left out. [placed] is the
/// placements this household made, as `SuggestionChoicesStore.placedRatings`
/// keeps them.
Map<RatingGroup, List<HouseholdRatingRow>> householdTable({
  required Map<String, int> counts,
  required Map<String, int> placed,
  required ParentalRatingLadder ladder,
}) {
  final groups = <RatingGroup, List<HouseholdRatingRow>>{};
  for (final MapEntry(key: name, value: count) in counts.entries) {
    final age = ratedAgeOfName(name, ladder, placed: placed);
    final group = age == null
        ? RatingGroup.toPlace
        : placed.containsKey(normalizeRatingName(name))
        ? RatingGroup.placed
        : switch (builtInRowFor(name)?.system) {
            RatingSystem.frenchCinema => RatingGroup.frenchCinema,
            RatingSystem.frenchTv => RatingGroup.frenchTv,
            RatingSystem.german => RatingGroup.german,
            RatingSystem.british => RatingGroup.british,
            RatingSystem.usFilm => RatingGroup.usFilm,
            RatingSystem.usTv => RatingGroup.usTv,
            null when ladder.valueFor(name) != null => RatingGroup.fromServer,
            null when normalizeRatingName(name).startsWith('ch-') => RatingGroup.swiss,
            null => RatingGroup.fromName,
          };
    groups.putIfAbsent(group, () => []).add(HouseholdRatingRow(name: name, count: count, age: age));
  }
  for (final rows in groups.values) {
    rows.sort((a, b) {
      final byAge = (a.age ?? -1).compareTo(b.age ?? -1);
      return byAge != 0 ? byAge : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }
  // To place: the most titles first, as the posters ask (design §5.8).
  groups[RatingGroup.toPlace]?.sort((a, b) => b.count.compareTo(a.count));
  return {
    for (final g in RatingGroup.values)
      if (groups.containsKey(g)) g: groups[g]!,
  };
}
