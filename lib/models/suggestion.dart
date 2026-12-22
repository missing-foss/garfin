// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'library_item.dart';

/// Why a title is suggested to a child: the first of five plain rules it
/// meets, in this order, as the owner ruled; the fifth is the last resort. Two
/// lines come after them and override them, because they warn: a title a bit
/// above the child's age, and an unrated title. Each suggestion shows its
/// reason as its line, so a parent always sees why.
enum SuggestionReason {
  /// Shares a genre with a title the child watched or marked as a favourite.
  watchedAlike,

  /// Added to the server in the last [newWithin].
  newOnServer,

  /// The server's community rating is [minRating] or more.
  rated,

  /// Part of a collection the child has already watched something from.
  inStartedSet,

  /// The last resort: within the child's age and not seen yet, which every
  /// candidate already is. It names a title no other rule names, so a child
  /// with an unusual history still gets something; it is a reason, not a
  /// score, and comes after the other four.
  withinAge,

  /// Rated up to two years above the child's age, never above their cap. It
  /// says so whatever other rule the title meets, and comes after all of
  /// them: [Suggestion.ratedAge] is the age it is rated for.
  aboveAge,

  /// No `OfficialRating` at all, with a children's signal (a children's genre
  /// or library). At most [maxUnrated] per batch, always last, and the line
  /// asks the parent to check it before adding.
  noRating,
}

/// The kinds of suggestion a parent puts in order in Settings. A batch
/// lists them in that order; within a kind, the order of [SuggestionReason]
/// and then the newest first, as before.
enum SuggestionGroup {
  /// Within the child's line: new on the server, well rated, from a
  /// started collection, or within their age and not seen yet.
  withinAge,

  /// [SuggestionReason.aboveAge].
  aboveAge,

  /// [SuggestionReason.watchedAlike]: a genre the child watched.
  sameGenre,

  /// [SuggestionReason.noRating].
  unrated,
}

/// The order a batch lists the kinds in until the parent changes it.
const defaultSuggestionOrder = [
  SuggestionGroup.withinAge,
  SuggestionGroup.aboveAge,
  SuggestionGroup.sameGenre,
  SuggestionGroup.unrated,
];

/// The kind a suggestion's reason belongs to.
SuggestionGroup groupOf(SuggestionReason reason) => switch (reason) {
  SuggestionReason.watchedAlike => SuggestionGroup.sameGenre,
  SuggestionReason.newOnServer ||
  SuggestionReason.rated ||
  SuggestionReason.inStartedSet ||
  SuggestionReason.withinAge => SuggestionGroup.withinAge,
  SuggestionReason.aboveAge => SuggestionGroup.aboveAge,
  SuggestionReason.noRating => SuggestionGroup.unrated,
};

/// Which kinds of title a child's suggestions draw from.
enum SuggestionKinds {
  films(['Movie']),
  series(['Series']),
  both(['Movie', 'Series']);

  const SuggestionKinds(this.types);

  final List<String> types;
}

/// "New on the server" means added within this long.
const newWithin = Duration(days: 30);

/// "Rated {n} on the server" means at least this, out of ten.
const minRating = 7.0;

/// At most this many suggestions per child at a time ("three to five, never
/// more"). Fewer is fine, and none means the block is not drawn.
const maxSuggestions = 5;

/// At most this many [SuggestionReason.noRating] titles in one batch.
const maxUnrated = 2;

/// One title suggested to one child, with the reason its line gives.
class Suggestion {
  const Suggestion({required this.item, required this.reason, this.relatedName, this.ratedAge});

  final LibraryItem item;
  final SuggestionReason reason;

  /// The watched title ([SuggestionReason.watchedAlike]) or the collection
  /// ([SuggestionReason.inStartedSet]) the line names; null otherwise.
  final String? relatedName;

  /// The age the title is rated for ([SuggestionReason.aboveAge] only).
  final int? ratedAge;
}

/// Picks a child's batch from [candidates].
///
/// A candidate is left out when the child can already see it
/// ([childCanSee]), when the parent set it aside ([setAside]: *Not now* until
/// its date, and *Not for this child*), when it was already shown on the card
/// since Kids opened ([skip], for *Suggest more*: not set aside, so it can
/// come back next time), when it is a collection (a series is
/// suggested whole; a film from a set goes through the existing
/// keep-the-set-together question when added). Each remaining title takes the
/// **first** rule it meets, the fifth naming any it reaches. The batch is
/// ordered by rule, ties going to the newest on the server, then by name so
/// the order is stable; at most [max].
///
/// [watched] is the child's played and favourite titles, most recent first,
/// so the line names the most recent one sharing a genre. [startedSets] maps
/// a candidate's id to the name of a collection the child has started that it
/// belongs to.
List<Suggestion> rankSuggestions({
  required Iterable<LibraryItem> candidates,
  required List<LibraryItem> watched,
  required Map<String, String> startedSets,
  required bool Function(LibraryItem item) childCanSee,
  required Set<String> setAside,
  required DateTime now,
  Set<String> skip = const {},
  int max = maxSuggestions,
  Map<String, int> aboveAge = const {},
  Iterable<LibraryItem> unrated = const [],
  List<SuggestionGroup> order = defaultSuggestionOrder,
}) {
  final seen = <String>{};
  final picked = <Suggestion>[];
  bool leftOut(LibraryItem item) =>
      !seen.add(item.id) ||
      item.isCollection ||
      childCanSee(item) ||
      setAside.contains(item.id) ||
      skip.contains(item.id);
  for (final item in candidates) {
    if (leftOut(item)) continue;
    final above = aboveAge[item.id];
    picked.add(
      above != null
          ? Suggestion(item: item, reason: SuggestionReason.aboveAge, ratedAge: above)
          : _firstRule(item, watched, startedSets, now),
    );
  }
  final noRating = [
    for (final item in unrated)
      if (!leftOut(item)) item,
  ]..sort(_newestFirst);
  for (final item in noRating.take(maxUnrated)) {
    picked.add(Suggestion(item: item, reason: SuggestionReason.noRating));
  }
  int rank(Suggestion s) {
    final i = order.indexOf(groupOf(s.reason));
    return i < 0 ? order.length : i;
  }

  picked.sort((a, b) {
    final byGroup = rank(a).compareTo(rank(b));
    if (byGroup != 0) return byGroup;
    final byRule = a.reason.index.compareTo(b.reason.index);
    return byRule != 0 ? byRule : _newestFirst(a.item, b.item);
  });
  return picked.length > max ? picked.sublist(0, max) : picked;
}

Suggestion _firstRule(LibraryItem item, List<LibraryItem> watched, Map<String, String> startedSets, DateTime now) {
  final genres = {for (final g in item.genres) g.toLowerCase()};
  for (final w in watched) {
    if (w.id == item.id) continue;
    if (w.genres.any((g) => genres.contains(g.toLowerCase()))) {
      return Suggestion(item: item, reason: SuggestionReason.watchedAlike, relatedName: w.name);
    }
  }
  final added = item.dateCreated;
  if (added != null && !added.isAfter(now) && now.difference(added) <= newWithin) {
    return Suggestion(item: item, reason: SuggestionReason.newOnServer);
  }
  final rating = item.communityRating;
  if (rating != null && rating >= minRating) {
    return Suggestion(item: item, reason: SuggestionReason.rated);
  }
  final set = startedSets[item.id];
  if (set != null) {
    return Suggestion(item: item, reason: SuggestionReason.inStartedSet, relatedName: set);
  }
  return Suggestion(item: item, reason: SuggestionReason.withinAge);
}

/// Newest on the server first, then by name, so the order is stable.
int _newestFirst(LibraryItem a, LibraryItem b) {
  final ad = a.dateCreated, bd = b.dateCreated;
  if (ad != bd) {
    if (ad == null) return 1;
    if (bd == null) return -1;
    return bd.compareTo(ad);
  }
  return a.name.compareTo(b.name);
}
