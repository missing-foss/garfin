// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_session.dart';
import '../repositories/jellyfin_api.dart';
import '../repositories/suggestion_choices_store.dart';
import 'app_providers.dart';
import 'library_providers.dart';
import 'suggestion_providers.dart';

/// How this household reads ratings: each rating's name, normalized, and the
/// age it reads as here (`docs/design/rating-table.md` §3).
///
/// One notifier for the table, the library's age hints and the assign
/// sheet's, so a rating placed in Settings reads at its new age everywhere
/// without a reload.
final placedRatingsProvider = NotifierProvider<PlacedRatings, Map<String, int>>(PlacedRatings.new);

class PlacedRatings extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => ref.watch(suggestionChoicesStoreProvider).placedRatings();

  Future<void> place(String rating, int age) =>
      _write(() => ref.read(suggestionChoicesStoreProvider).placeRating(rating, age));

  Future<void> unplace(String rating) => _write(() => ref.read(suggestionChoicesStoreProvider).unplaceRating(rating));

  Future<void> _write(Future<void> Function() write) async {
    await write();
    state = ref.read(suggestionChoicesStoreProvider).placedRatings();
    // Suggestions read placements when they are built.
    ref.invalidate(kidSuggestionsProvider);
  }
}

/// Single titles this household placed, by item id (design §2b, T5). Read
/// before [placedRatingsProvider] by the suggestions and both age hints.
final placedTitlesProvider = NotifierProvider<PlacedTitles, Map<String, int>>(PlacedTitles.new);

class PlacedTitles extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => ref.watch(suggestionChoicesStoreProvider).placedTitles();

  Future<void> place(String itemId, int age) =>
      _write(() => ref.read(suggestionChoicesStoreProvider).placeTitle(itemId, age));

  Future<void> unplace(String itemId) => _write(() => ref.read(suggestionChoicesStoreProvider).unplaceTitle(itemId));

  Future<void> _write(Future<void> Function() write) async {
    await write();
    state = ref.read(suggestionChoicesStoreProvider).placedTitles();
    ref.invalidate(kidSuggestionsProvider);
  }
}

/// Every rating in the library the signed-in parent sees, with its count.
final libraryRatingCountsProvider = FutureProvider.autoDispose.family<RatingCounts, AuthSession>((ref, session) {
  ref.keepAlive(); // released when the session ends
  return ref.watch(libraryApiProvider(session)).ratingCounts(userId: session.userId);
});

/// Whether *How ratings read here* was ever opened on this phone: until it
/// is, its row in Settings carries a *NEW* tag.
final ratingsTableSeenProvider = NotifierProvider<RatingsTableSeen, bool>(RatingsTableSeen.new);

class RatingsTableSeen extends Notifier<bool> {
  static const key = 'ratings_table_seen';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(key) ?? false;

  Future<void> markSeen() async {
    if (state) return;
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(key, true);
  }
}

/// A child's line (*Up to N*, T1): the age the parent set, or null for the
/// age from the birth year. With how many exceptions the child has.
final childRatingLineProvider = NotifierProvider.autoDispose.family<ChildRatingLine, ChildLine, String>(
  ChildRatingLine.new,
);

/// A child's line, and how many exceptions the child has.
typedef ChildLine = ({int? line, int exceptions});

class ChildRatingLine extends Notifier<ChildLine> {
  ChildRatingLine(this.childId);

  final String childId;

  @override
  ChildLine build() {
    ref.keepAlive(); // released when the session ends
    final store = ref.watch(suggestionChoicesStoreProvider);
    return (line: store.lineFor(childId), exceptions: store.ratingAnswers(childId).length);
  }

  Future<void> setLine(int? age) async {
    await ref.read(suggestionChoicesStoreProvider).setLine(childId, age);
    state = (line: age, exceptions: state.exceptions);
    ref.invalidate(kidSuggestionsProvider);
  }

  /// Records the child's [answer] for [rating]: the posters' answers.
  Future<void> answer(String rating, RatingAnswer answer) async {
    final store = ref.read(suggestionChoicesStoreProvider);
    await store.setRatingAnswer(childId, rating, answer);
    state = (line: state.line, exceptions: store.ratingAnswers(childId).length);
    ref.invalidate(kidSuggestionsProvider);
  }
}
