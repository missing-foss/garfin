// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_session.dart';
import '../models/suggestion.dart';
import '../repositories/suggestion_choices_store.dart';
import '../repositories/suggestions_repository.dart';
import 'app_providers.dart';
import 'collection_providers.dart';
import 'kids_providers.dart';
import 'library_providers.dart';

final suggestionsRepositoryProvider = Provider.autoDispose.family<SuggestionsRepository, AuthSession>((ref, session) {
  ref.keepAlive(); // released when the session ends
  return SuggestionsRepository(
    api: ref.watch(libraryApiProvider(session)),
    adminUserId: session.userId,
    choices: ref.watch(suggestionChoicesStoreProvider),
  );
});

/// Films, series or both, for one child: the choice in the header of the
/// child's *Suggestions* card. Kept on this phone; changing it asks for a new
/// batch.
final suggestionKindsProvider = NotifierProvider.autoDispose.family<SuggestionKindsController, SuggestionKinds, String>(
  SuggestionKindsController.new,
);

class SuggestionKindsController extends Notifier<SuggestionKinds> {
  SuggestionKindsController(this.childId);

  final String childId;

  @override
  SuggestionKinds build() {
    ref.keepAlive(); // released when the session ends
    return ref.watch(suggestionChoicesStoreProvider).kinds(childId);
  }

  Future<void> set(SuggestionKinds value) async {
    state = value;
    await ref.read(suggestionChoicesStoreProvider).setKinds(childId, value);
  }
}

/// One child's batch.
///
/// **Asked once per Kids load, and not topped up** (approved with the mock):
/// a title the parent adds or sets aside leaves the card at once, by the card's
/// own bookkeeping, and the batch is only asked for again when the Kids
/// overview reloads, or when the films/series choice changes. A batch that
/// refilled under the parent's thumb would move the row they were about to
/// tap.
///
/// The child is read from the overview rather than passed in, so a birth year
/// set on the card (the age hint, when there is no cap) reaches the next batch
/// the same way it reaches the card.
final kidSuggestionsProvider = FutureProvider.autoDispose.family<List<Suggestion>, ChildLibrariesRequest>((
  ref,
  request,
) async {
  ref.keepAlive(); // released when the session ends
  final overview = await ref.watch(kidsOverviewProvider(request.session).future);
  final kid = overview.shortlisted.where((k) => k.user.id == request.childId).firstOrNull;
  if (kid == null) return const [];
  final kinds = ref.watch(suggestionKindsProvider(request.childId));
  final collections = await ref.watch(collectionIndexProvider(request.session).future);
  final ladder = await ref.watch(parentalRatingLadderProvider(request.session).future);
  return ref
      .watch(suggestionsRepositoryProvider(request.session))
      .batchFor(
        kid: kid,
        kinds: kinds,
        collections: collections,
        ladder: ladder,
        depth: ref.watch(kidSuggestionDepthProvider(request)),
      );
});

/// How deep one child's candidate queries have been read since the batch was
/// last asked from the top: *Suggest more* pages on from here rather than
/// reading the first windows again. A new one with each new batch from the
/// top: the films/series choice changing, ↻, or Kids reloading.
final kidSuggestionDepthProvider = Provider.autoDispose.family<SuggestionDepth, ChildLibrariesRequest>((ref, request) {
  ref.keepAlive(); // released when the session ends
  ref.watch(suggestionKindsProvider(request.childId));
  ref.watch(kidsOverviewProvider(request.session));
  return SuggestionDepth();
});

/// *Suggest more* and *Show suggestions*: a new batch for one child, leaving
/// out `shown` (every title shown on the card since Kids opened), reading
/// deeper where the last batch stopped when too few are left. `cancelled`
/// stops the reading once the card asking has gone.
typedef DeeperSuggestions =
    Future<List<Suggestion>> Function(ChildLibrariesRequest request, Set<String> shown, {bool Function()? cancelled});

final deeperSuggestionsProvider = Provider<DeeperSuggestions>(
  (ref) => (request, shown, {cancelled}) async {
    final overview = await ref.read(kidsOverviewProvider(request.session).future);
    final kid = overview.shortlisted.where((k) => k.user.id == request.childId).firstOrNull;
    if (kid == null) return const [];
    final collections = await ref.read(collectionIndexProvider(request.session).future);
    final ladder = await ref.read(parentalRatingLadderProvider(request.session).future);
    return ref
        .read(suggestionsRepositoryProvider(request.session))
        .batchFor(
          kid: kid,
          kinds: ref.read(suggestionKindsProvider(request.childId)),
          collections: collections,
          ladder: ladder,
          depth: ref.read(kidSuggestionDepthProvider(request)),
          skip: shown,
          deeper: true,
          cancelled: cancelled,
        );
  },
);

/// How long *Not now* lasts (Settings, mock S2). A preference of this phone.
final notNowPeriodProvider = NotifierProvider<NotNowPeriodController, NotNowPeriod>(NotNowPeriodController.new);

class NotNowPeriodController extends Notifier<NotNowPeriod> {
  @override
  NotNowPeriod build() => ref.watch(suggestionChoicesStoreProvider).period;

  Future<void> set(NotNowPeriod value) async {
    state = value;
    await ref.read(suggestionChoicesStoreProvider).setPeriod(value);
  }
}

/// The order of the kinds of suggestion, set in Settings. A change reaches
/// every child's batch at once.
final suggestionOrderProvider = NotifierProvider<SuggestionOrderController, List<SuggestionGroup>>(
  SuggestionOrderController.new,
);

class SuggestionOrderController extends Notifier<List<SuggestionGroup>> {
  @override
  List<SuggestionGroup> build() => ref.watch(suggestionChoicesStoreProvider).suggestionOrder;

  Future<void> set(List<SuggestionGroup> order) async {
    state = List.unmodifiable(order);
    await ref.read(suggestionChoicesStoreProvider).setSuggestionOrder(order);
    ref.invalidate(kidSuggestionsProvider);
  }
}

/// Every child's *Not for this child* titles, by child id, oldest first.
///
/// One notifier for the card's ⋮, its Undo, and the list in Settings, so a
/// title set aside on Kids is counted in Settings at once, and one put back in
/// Settings is gone from the count without a reload.
final notForListsProvider = NotifierProvider<NotForLists, Map<String, List<String>>>(NotForLists.new);

class NotForLists extends Notifier<Map<String, List<String>>> {
  SuggestionChoicesStore get _store => ref.read(suggestionChoicesStoreProvider);

  @override
  Map<String, List<String>> build() {
    final store = ref.watch(suggestionChoicesStoreProvider);
    return {for (final child in store.childrenWithNotFor()) child: store.notFor(child)};
  }

  /// How many titles are set aside, across every child.
  int get total => state.values.fold(0, (sum, list) => sum + list.length);

  Future<void> add(String childId, String itemId) async {
    await _store.putNotFor(childId, itemId);
    state = {...state, childId: _store.notFor(childId)};
  }

  Future<void> remove(String childId, String itemId) async {
    await _store.clearNotFor(childId, itemId);
    final left = _store.notFor(childId);
    state = {
      for (final e in state.entries)
        if (e.key != childId) e.key: e.value,
      if (left.isNotEmpty) childId: left,
    };
  }
}
