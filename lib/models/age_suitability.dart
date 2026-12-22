// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'library_item.dart';
import 'parental_rating.dart';
import 'rating_table.dart';

/// Whether a title looks suitable for a child's age.
///
/// **A hint, and never enforcement.** Jellyfin enforces `MaxParentalRating`
/// server-side — measured, a correctly tagged item goes from visible to
/// invisible under a cap — but only if the parent set one, and on a
/// self-hosted server most accounts have no cap at all. This is for that case:
/// the parent is choosing, nothing is enforcing, and a number on the item and a
/// year they typed are enough to flag the obvious mismatches.
///
/// It must never filter. See [AgeSuitability.unknown] for why the third state
/// carries most of the weight.
enum AgeSuitability {
  /// The item's rating sits at or below the child's age.
  suitsAge,

  /// The item's rating is above the child's age.
  aboveAge,

  /// **Not "fine". Not known.**
  ///
  /// Four different situations land here, and a helper that quietly read any
  /// of them as suitable would be wrong exactly where a parent is trusting it:
  ///
  /// - the item has no `OfficialRating` at all — common, arguably the majority
  ///   case in a library of ripped or side-loaded files
  /// - its rating is neither on the server's ladder nor readable by
  ///   [ageFromRatingName]: `Rated PG`, `NR`, `CH-12/8`
  /// - no birth year has been entered for the child
  /// - the ladder's value is a sentinel rather than an age
  ///
  /// This must look different on screen from [suitsAge], not merely absent.
  unknown,
}

/// The largest ladder value treated as an age.
///
/// Measured on 10.11.11's default US ladder: the real rungs are 0, 7, 10, 13,
/// 14, 17, 18 and 21, and then **1000 (`XXX`) and 1001 (`Banned`)**, which are
/// ordering sentinels rather than ages. Comparing a child's age against 1000
/// would answer "above their age" for the right reason by accident, but the
/// same arithmetic is what would silently mis-handle any other out-of-band
/// value a locale introduces.
///
/// A heuristic, and named as one: these numbers are an *ordering* that happens
/// to line up with ages in the low range, not ages. The ladder is
/// locale-dependent, so a server configured elsewhere may order differently —
/// which is also why the mapping is read from the ladder rather than hardcoded.
const maxAgeLikeRatingValue = 21;

/// The age a child born in [birthYear] is **guaranteed** to have reached.
///
/// Only the year is stored, so a child is either `today.year - birthYear` or
/// one less, depending on whether their birthday has passed. This takes the
/// lower — the age they certainly are — and the choice is the same asymmetry
/// argument the rest of this file runs on.
///
/// Taking the higher would bias every hint toward *suitable* for roughly half
/// of children at any moment: born 2013, on 2026-08-05, the arithmetic says 13
/// while a November birthday means 12, and a 13-rated title would read as
/// suiting them. The error would be systematic, invisible, and pointed the
/// wrong way.
///
/// Erring low means the hint is shown slightly too often, and a parent who
/// knows the birthday dismisses it. That is the failure worth having.
///
/// **Deliberately different from `KidSummary.ageIn`**, which is what the Kids
/// card displays. A displayed age should be the best estimate and nothing
/// branches on it; this one decides something, so it is conservative instead.
/// The two disagreeing by a year for part of the year is intended, not a bug.
int guaranteedAge({required int birthYear, required DateTime today}) => today.year - birthYear - 1;

/// Whether [item] looks suitable for a child of [childAge].
///
/// Pure, so the whole truth table is testable without a server or a widget.
///
/// Note what is *not* an input: the child's `MaxParentalRating`. This does not
/// predict what the server will show — that is the visibility diff's job, and
/// computing it here is what ground rule 4 forbids. This compares a number on
/// the item to a number the parent typed, and offers a sentence.
AgeSuitability suitabilityFor({
  required LibraryItem item,
  required ParentalRatingLadder ladder,
  required int? childAge,
  Map<String, int> placed = const {},
  Map<String, int> titles = const {},
}) {
  if (childAge == null) return AgeSuitability.unknown;

  final value = ratedAgeOf(item, ladder, placed: placed, titles: titles);
  if (value == null) return AgeSuitability.unknown;

  return value <= childAge ? AgeSuitability.suitsAge : AgeSuitability.aboveAge;
}

/// The age [item] is rated for: the title as this household placed it
/// ([titles], by item id) first, then the household's [placed] ratings
/// (keyed by [normalizeRatingName]), then Garfin's own table
/// ([builtInRowFor]), then the server's ladder for a rating the table doesn't
/// have, then [ageFromRatingName]. Null when none gives one, or when the value is out of
/// band (a sentinel such as `XXX`, not an age).
///
/// The reading rule stays after the ladder: some rungs score differently from
/// the number in their name (`M/12` scores 13 on 12.1), and the server's
/// score is the one it enforces.
int? ratedAgeOf(
  LibraryItem item,
  ParentalRatingLadder ladder, {
  Map<String, int> placed = const {},
  Map<String, int> titles = const {},
}) => titles[item.id] ?? ratedAgeOfName(item.officialRating, ladder, placed: placed);

/// [ratedAgeOf] for a rating's [name] alone.
int? ratedAgeOfName(String? name, ParentalRatingLadder ladder, {Map<String, int> placed = const {}}) {
  final value =
      (name == null ? null : placed[normalizeRatingName(name)]) ??
      builtInRowFor(name)?.age ??
      ladder.valueFor(name) ??
      ageFromRatingName(name);
  if (value == null) return null;
  // Out-of-band values are not ages, whichever direction they point.
  if (value < 0 || value > maxAgeLikeRatingValue) return null;
  return value;
}

/// The age a rating's name states when the server's ladder doesn't know it,
/// or null.
///
/// **Why it exists.** The ladder is the server's, for its own metadata
/// country, and it knows few foreign certificates. Measured on 12.4.0 with
/// the country set to `CH`: the ladder has eight rungs, and `TP`, `U` and
/// every `CH-x` are unknown to it. A library catalogued in French and Swiss
/// certificates then had almost no title within a young child's age,
/// although most were rated for all ages.
///
/// **What it reads, and nothing more:**
/// - names that mean *all ages* in common systems: `TP`, `Tous publics`, `U`,
///   `G`, `TV-Y`, `TV-G`, `0+`; each is 0;
/// - otherwise **a single number** in the name: `CH-12`, `-12`, `12+`,
///   `FSK 12` and `12` are each 12. Two numbers (`CH-12/8`) are ambiguous, and
///   no number (`R`, `NR`, `AA`) says no age; both are null.
///
/// It agrees with what the server enforces: on that same server, `CH-6`,
/// `CH-16` and a bare `16` behaved under a cap exactly as 6, 16 and 16. It is
/// only ever asked **after** the ladder, which wins wherever it knows the
/// name, and only for the age hint: caps are named and enforced from the
/// ladder alone.
int? ageFromRatingName(String? name) {
  if (name == null) return null;
  final wanted = name.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  if (_allAges.contains(wanted)) return 0;
  final numbers = RegExp(r'\d+').allMatches(wanted).toList();
  if (numbers.length != 1) return null;
  return int.tryParse(numbers.single.group(0)!);
}

const _allAges = {'tp', 'tous publics', 'u', 'g', 'tv-y', 'tv-g', '0+'};
