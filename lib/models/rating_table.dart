// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

/// Garfin's own table of age ratings: the systems it meets, each rating with
/// the age it reads as (`docs/design/rating-table.md` §1).
///
/// **Each age names where it comes from** ([RatingBasis]), read on
/// 2026-12-02:
/// - **French cinema:** the government's page *Classification et signalétique
///   du cinéma* (updated 10 February 2022): a visa *pour tous les publics*, or
///   one forbidding the film *aux moins de 12, 16 ou 18 ans*.
/// - **French television:** the government's page *Classification et
///   signalétique de la télévision* (11 October 2018): category II,
///   *Déconseillé aux moins de 10 ans*. Its -12, -16 and -18 are the cinema's.
/// - **German:** the FSK's own page: FSK 0 *Suitable for all ages*, then 6, 12,
///   16, and 18 *Permitted for age 18 and up*.
/// - **British:** the BBFC's *Our age ratings*: 12A and 12 are *not generally
///   suitable for children aged under 12*; no one younger than 15 or 18 may see
///   a 15 or an 18; R18 is for adults. `U` and `PG` have guidance, not an age:
///   a `U` is *unlikely to unsettle a four-year-old*, a `PG` *should generally
///   not unsettle a child aged around eight*; they read as 0 and 8.
/// - **US film:** the MPA gives an age for `NC-17` only (*No one 17 and under
///   admitted*). `G`, `PG`, `PG-13` and `R` take the server's ladder.
/// - **US television:** no official page could be read. Every rating takes the
///   server's ladder, `TV-14` included (14, measured on 10.11.11 and 12.4.0).
///   `TV-MA` reads as 18, where the server first shows it: the ladder scores
///   it 17 with sub-level 1, so a child at 17 whose sub-level isn't raised
///   (the default) doesn't see it.
///
/// **Swiss** `CH-x` has no official list of ages yet, so it isn't a row: its
/// number is read by the reading rule after the ladder, as before.
///
/// **One system per name.** `PG` is a US 10 here; its British reading, 8, is in
/// [alternativeRatingRows] for the parent to choose (design §2), never used to
/// look a rating up. A name not in the table is *unknown* here: never guessed
/// from a near spelling.
library;

/// A certification system the table knows.
enum RatingSystem { frenchCinema, frenchTv, german, british, usFilm, usTv }

/// Where a row's age comes from.
enum RatingBasis {
  /// The issuing body states the age.
  body,

  /// The issuing body gives guidance worded around an age, not a limit.
  guidance,

  /// The issuing body gives no age; the server's own ladder scores it so
  /// (measured).
  ladder,

  /// The issuing body gives no age, and the ladder's score is not where the
  /// server first shows it: the age is the cap at which a child at the
  /// default sub-level first sees it (measured).
  serverShows,
}

/// One rating: the spellings it is found under, and its age.
class RatingTableRow {
  const RatingTableRow(this.system, this.names, this.age, this.basis, {this.open = false});

  final RatingSystem system;

  /// As libraries carry it, compared without case and with runs of spaces as
  /// one ([normalizeRatingName]).
  final List<String> names;

  /// The youngest age the rating is for: 0 for all ages.
  final int age;

  final RatingBasis basis;

  /// An *open* rating says only that no law restricts the title, not that it
  /// is made for children (French `TP`, *tous publics*). Until the household
  /// places it, a title rated so is suggested only with a children's sign
  /// (design §2b). The other systems' lowest rungs (`FSK 0`, `U`, `G`) say a
  /// title suits all ages, so they aren't open.
  final bool open;
}

/// The built-in table, in the order the design lists the systems.
const builtInRatingTable = <RatingTableRow>[
  RatingTableRow(RatingSystem.frenchCinema, ['TP', 'Tous publics', 'Tous public'], 0, RatingBasis.body, open: true),
  RatingTableRow(RatingSystem.frenchCinema, ['-12'], 12, RatingBasis.body),
  RatingTableRow(RatingSystem.frenchCinema, ['-16'], 16, RatingBasis.body),
  RatingTableRow(RatingSystem.frenchCinema, ['-18'], 18, RatingBasis.body),
  RatingTableRow(RatingSystem.frenchTv, ['-10'], 10, RatingBasis.body),
  RatingTableRow(RatingSystem.german, ['FSK 0', 'FSK-0'], 0, RatingBasis.body),
  RatingTableRow(RatingSystem.german, ['FSK 6', 'FSK-6'], 6, RatingBasis.body),
  RatingTableRow(RatingSystem.german, ['FSK 12', 'FSK-12'], 12, RatingBasis.body),
  RatingTableRow(RatingSystem.german, ['FSK 16', 'FSK-16'], 16, RatingBasis.body),
  RatingTableRow(RatingSystem.german, ['FSK 18', 'FSK-18'], 18, RatingBasis.body),
  RatingTableRow(RatingSystem.british, ['U'], 0, RatingBasis.guidance),
  RatingTableRow(RatingSystem.british, ['12A'], 12, RatingBasis.body),
  RatingTableRow(RatingSystem.british, ['12'], 12, RatingBasis.body),
  RatingTableRow(RatingSystem.british, ['15'], 15, RatingBasis.body),
  RatingTableRow(RatingSystem.british, ['18'], 18, RatingBasis.body),
  RatingTableRow(RatingSystem.british, ['R18'], 18, RatingBasis.body),
  RatingTableRow(RatingSystem.usFilm, ['G'], 0, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usFilm, ['PG'], 10, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usFilm, ['PG-13'], 13, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usFilm, ['R'], 17, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usFilm, ['NC-17'], 18, RatingBasis.body),
  RatingTableRow(RatingSystem.usTv, ['TV-Y'], 0, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usTv, ['TV-Y7'], 7, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usTv, ['TV-G'], 0, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usTv, ['TV-PG'], 10, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usTv, ['TV-14'], 14, RatingBasis.ladder),
  RatingTableRow(RatingSystem.usTv, ['TV-MA'], 18, RatingBasis.serverShows),
];

/// The other reading of a name the table keeps under one system: offered
/// when the parent moves it (design §2), never used by [builtInRowFor].
const alternativeRatingRows = <RatingTableRow>[
  RatingTableRow(RatingSystem.british, ['PG'], 8, RatingBasis.guidance),
];

/// [name] as the table compares it: trimmed, lower case, runs of spaces as one.
String normalizeRatingName(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

final Map<String, RatingTableRow> _byName = {
  for (final row in builtInRatingTable)
    for (final name in row.names) normalizeRatingName(name): row,
};

/// Whether a title rated [rating] needs a children's sign to be suggested: an
/// open rating ([RatingTableRow.open]) the household hasn't placed ([placed],
/// keyed by [normalizeRatingName]).
bool needsChildrensSign(String rating, Map<String, int> placed) =>
    (builtInRowFor(rating)?.open ?? false) && !placed.containsKey(normalizeRatingName(rating));

/// The table's row for [rating], or null when the table doesn't have it.
RatingTableRow? builtInRowFor(String? rating) => rating == null ? null : _byName[normalizeRatingName(rating)];
