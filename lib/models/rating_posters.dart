// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'rating_table.dart';

/// How many answers one round of posters asks for: about ten set a child's
/// line across the ratings of a library (`docs/design/rating-table.md` §5.8).
const postersPerRound = 10;

/// The ratings the posters ask [childId]'s parent about, in order: those
/// found in this library ([counts]), most titles first, each once.
///
/// Left out:
/// - a rating already answered for this child ([answered], normalized), so a
///   second round goes on where the first stopped; the ruler changes answers;
/// - an open rating not placed by the household ([placed]), unless
///   [withOpen]: an answer there would place every such title from one film,
///   so its poster asks about the film alone ([isOpenPoster]). That needs the
///   child's age, which is why the caller decides. An open rating is never
///   in [answered]: nothing is written for it.
List<String> posterRatings({
  required Map<String, int> counts,
  required Set<String> answered,
  required Map<String, int> placed,
  bool withOpen = false,
  int max = postersPerRound,
}) {
  final seen = <String>{};
  final names = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (value > 0 && key.trim().isNotEmpty) (name: key.trim(), count: value),
  ]..sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : a.name.compareTo(b.name));
  return [
    for (final r in names)
      if (!answered.contains(normalizeRatingName(r.name)) &&
          (withOpen || !needsChildrensSign(r.name, placed)) &&
          seen.add(normalizeRatingName(r.name)))
        r.name,
  ].take(max).toList();
}

/// Whether [rating]'s poster asks about the film alone: an open rating the
/// household hasn't placed (design §2b, T3b).
bool isOpenPoster(String rating, Map<String, int> placed) => needsChildrensSign(rating, placed);
