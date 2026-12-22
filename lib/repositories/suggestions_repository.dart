// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import '../models/age_suitability.dart';
import '../models/collection_set.dart';
import '../models/jellyfin_user.dart';
import '../models/kid_summary.dart';
import '../models/library_item.dart';
import '../models/parental_rating.dart';
import '../models/rating_table.dart' show needsChildrensSign, normalizeRatingName;
import '../models/suggestion.dart';
import 'jellyfin_api.dart';
import 'suggestion_choices_store.dart';

/// How deep a child's candidate queries have been read, kept by the card
/// while Kids is open, so *Suggest more* pages on from where the last batch
/// stopped. A new one (↻, another kind, Kids reopened) starts again from the
/// top.
class SuggestionDepth {
  bool _loaded = false;
  List<LibraryItem> _watched = const [];
  final List<LibraryItem> _candidates = [];
  final List<_Query> _queries = [];

  /// The name of the library each candidate came from, for rule 5's
  /// children's signal.
  final Map<String, String> _libraryOf = {};

  /// How many windows were read past the first, over all queries.
  int get extraWindows => _queries.fold(0, (n, q) => n + q.extraWindows);
}

class _Query {
  _Query(this.libraryId, this.libraryName, this.types, {this.genres = const [], this.minCommunityRating});

  final String libraryId;
  final String libraryName;
  final List<String> types;
  final List<String> genres;
  final double? minCommunityRating;

  /// The next `StartIndex` not read yet; null once a window came back short,
  /// or brought nothing this query had not read already (a server answering
  /// the same window whatever the `StartIndex` would otherwise never end).
  int? next = 0;
  final Set<String> seen = {};
  int extraWindows = 0;
}

/// A child's batch of suggestions.
///
/// **Every query is limited and sorted on the server**: the Kids counts already
/// take seconds on a large library, and this must not add to them. Per library
/// the child can open, at most three: same genre as something watched, newest,
/// and rated [minRating] or more, each a window of [perQuery] titles. Measured
/// on 10.11.11, a request costs the same whether it asks for 30 titles or 300,
/// so the window is 100. Kids opening reads one window per query; only
/// *Suggest more* and *Show suggestions* read deeper ([batchFor]'s `deeper`),
/// until the batch is full or the queries end. What the server
/// cannot filter (measured: it ignores `excludeTags` and `minDateCreated`) is
/// decided here from `Tags` and `DateCreated`, both of which come back with
/// the candidates.
class SuggestionsRepository {
  SuggestionsRepository({
    required this._api,
    required this._adminUserId,
    required this._choices,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final JellyfinApi _api;
  final String _adminUserId;
  final SuggestionChoicesStore _choices;
  final DateTime Function() _clock;

  /// How many titles each candidate query asks for, per window.
  static const perQuery = 100;

  /// How many of the child's watched and favourite titles feed rule 1.
  static const watchedLimit = 20;

  /// At most this many genres from what the child watched go into rule 1's
  /// query, most recently watched first.
  static const maxGenres = 5;

  /// [kid]'s batch, or an empty list when nothing qualifies (the block is then
  /// not drawn).
  ///
  /// [collections] is the administrator's collection index, shared with the
  /// rest of the screen rather than fetched again here; [ladder] is the
  /// server's rating ladder, already loaded by the Kids screen.
  ///
  /// **No cap and no line: no suggestions.** The line is the age the parent
  /// set for the child (*Up to N*), else the age from the birth year. Without
  /// a cap or a line there is nothing to keep a suggestion within, and a
  /// suggestion above a child's age is the one this feature must never make.
  ///
  /// [depth] carries what was read before for this child and kind; none reads
  /// from the top. [skip] is every title shown on the card since Kids opened,
  /// left out for *Suggest more*. With [deeper], when fewer than
  /// [maxSuggestions] remain, the next windows are read, stopping as soon as
  /// the batch is full or every query has reached its end, or when
  /// [cancelled] says the card asking has gone: no window is asked after
  /// that, and [depth] keeps where it stopped, so the next press goes on from
  /// there.
  Future<List<Suggestion>> batchFor({
    required KidSummary kid,
    required SuggestionKinds kinds,
    required CollectionIndex collections,
    required ParentalRatingLadder ladder,
    SuggestionDepth? depth,
    Set<String> skip = const {},
    bool deeper = false,
    bool Function()? cancelled,
  }) async {
    final d = depth ?? SuggestionDepth();
    final now = _clock().toUtc();
    final cap = kid.user.policy.maxParentalRating;
    final age =
        _choices.lineFor(kid.user.id) ??
        (kid.birthYear == null ? null : guaranteedAge(birthYear: kid.birthYear!, today: now));
    if (cap == null && age == null) return const [];
    final placed = _choices.placedRatings();
    final titles = _choices.placedTitles();
    final answers = _choices.ratingAnswers(kid.user.id);
    if (kid.mode != ShortlistMode.allow && kid.mode != ShortlistMode.block) return const [];

    Future<void> read(_Query q) async {
      final start = q.next;
      if (start == null) return;
      final window = await _api.suggestionCandidates(
        adminUserId: _adminUserId,
        parentId: q.libraryId,
        itemTypes: q.types,
        limit: perQuery,
        startIndex: start,
        maxParentalRating: cap,
        genres: q.genres,
        minCommunityRating: q.minCommunityRating,
      );
      d._candidates.addAll(window);
      for (final item in window) {
        d._libraryOf.putIfAbsent(item.id, () => q.libraryName);
      }
      var fresh = false;
      for (final item in window) {
        fresh = q.seen.add(item.id) || fresh;
      }
      q.next = window.length < perQuery || !fresh ? null : start + perQuery;
    }

    if (!d._loaded) {
      d._watched = await _api.watchedOrFavourite(childUserId: kid.user.id, limit: watchedLimit);
      final genres = <String>[];
      for (final w in d._watched) {
        for (final g in w.genres) {
          if (genres.length < maxGenres && !genres.any((x) => x.toLowerCase() == g.toLowerCase())) {
            genres.add(g);
          }
        }
      }
      for (final library in await _api.libraries(userId: kid.user.id)) {
        final types = library.countedTypes?.split(',').where(kinds.types.contains).toList();
        if (types == null || types.isEmpty) continue;
        if (genres.isNotEmpty) d._queries.add(_Query(library.id, library.name, types, genres: genres));
        d._queries.add(_Query(library.id, library.name, types));
        d._queries.add(_Query(library.id, library.name, types, minCommunityRating: minRating));
      }
      for (final q in d._queries) {
        await read(q);
      }
      d._loaded = true;
    }
    final watched = d._watched;

    final watchedIds = {for (final w in watched) w.id};
    final startedSets = <String, String>{
      for (final set in collections.sets)
        if (set.members.any((m) => watchedIds.contains(m.id)))
          for (final m in set.members) m.id: set.collection.name,
    };

    final setAside = {..._choices.notNow(kid.user.id, now: now).keys, ..._choices.notFor(kid.user.id)};

    // **Which candidates, and which of them carry a warning line.**
    //
    // A rated title, with a line (the parent's *Up to N*, else the age from
    // the birth year): within it, or up to two years above it (rule 4, its
    // own line), never past that and never above the cap; a rating whose age
    // can't be read (neither placed, nor in the table, the ladder or its
    // name) is left out, since nothing vouches for it. With a cap and no
    // line, the cap vouches for every rated title the server returned.
    //
    // The parent's answer for a rating comes first (design §5): *No* is
    // never suggested, *Yes* is within the line and *A bit young* in the band
    // above it, whatever age the rating reads as. Never above the cap.
    //
    // An unrated title (rule 5): `maxOfficialRating` lets it through every
    // cap on the administrator's view (measured, `docs/JELLYFIN-API.md`
    // § Filtering the grid), so it is offered only with a children's signal,
    // only when the child's `BlockUnratedItems` wouldn't hide it anyway, at
    // most [maxUnrated] per batch, last, and its line says to check it.
    final aboveAge = <String, int>{};
    final unrated = <LibraryItem>[];
    final unratedSeen = <String>{};
    bool eligible(LibraryItem item) {
      final titleAge = titles[item.id];
      final noRating = (item.officialRating ?? '').trim().isEmpty;
      // A title the household placed reads at that age, rated or not (T5);
      // unrated, the child's `BlockUnratedItems` still hides it.
      if (titleAge != null && noRating && kid.user.policy.blockUnratedItems.contains(item.type)) return false;
      if (titleAge == null && noRating) {
        if (childrensSignal(item, d._libraryOf[item.id]) &&
            !kid.user.policy.blockUnratedItems.contains(item.type) &&
            unratedSeen.add(item.id)) {
          unrated.add(item);
        }
        return false;
      }
      final fit = ratedFit(
        rating: item.officialRating ?? '',
        titleAge: titleAge,
        answers: answers,
        placed: placed,
        ladder: ladder,
        cap: cap,
        age: age,
        childrensSign: childrensSignal(item, d._libraryOf[item.id]),
      );
      if (fit == null) return false;
      if (fit.above != null) aboveAge[item.id] = fit.above!;
      return true;
    }

    List<Suggestion> rank() {
      aboveAge.clear();
      unrated.clear();
      unratedSeen.clear();
      return rankSuggestions(
        candidates: d._candidates.where(eligible).toList(),
        aboveAge: aboveAge,
        unrated: unrated,
        watched: watched,
        startedSets: startedSets,
        childCanSee: (item) => switch (kid.mode) {
          ShortlistMode.allow => item.hasAnyLabel(kid.tags),
          ShortlistMode.block => !item.hasAnyLabel(kid.tags),
          _ => true,
        },
        setAside: setAside,
        skip: skip,
        order: _choices.suggestionOrder,
        now: now,
      );
    }

    var batch = rank();
    // Deeper, a round at a time: each round reads one more window of each
    // query not yet at its end, so no query goes deep while another could
    // still fill the batch from its next window. It stops as soon as the batch
    // is full, or when every query has reached its end: on 10.11 each window
    // is a 1.3 s request, so a library where little is left to give costs one
    // long press, not several short ones that each find a title or two.
    bool gone() => cancelled?.call() ?? false;
    while (deeper && batch.length < maxSuggestions) {
      final open = [
        for (final q in d._queries)
          if (q.next != null) q,
      ];
      if (open.isEmpty) break;
      for (final q in open) {
        if (gone()) return batch;
        await read(q);
        q.extraWindows++;
        batch = rank();
        if (batch.length >= maxSuggestions) break;
      }
    }
    return batch;
  }
}

/// Genres that say a title is for children. *Animation* is not one: plenty
/// of animation is for adults, and it counts only beside another signal,
/// which is then enough on its own.
const _childrensGenres = {'family', 'children', 'kids', 'familial', 'enfants', 'jeunesse'};

/// Words in a library's name that say it is for children.
const _childrensLibraryWords = ['kid', 'children', 'famil', 'enfant', 'jeunesse'];

/// Whether an unrated [item] shows a children's signal: a children's genre,
/// or a library whose name says it's for children ([libraryName]).
bool childrensSignal(LibraryItem item, String? libraryName) {
  if (item.genres.any((g) => _childrensGenres.contains(g.trim().toLowerCase()))) return true;
  final name = (libraryName ?? '').toLowerCase();
  return _childrensLibraryWords.any(name.contains);
}

/// Whether a title rated [rating] can be suggested to a child whose line is
/// [age] (the parent's *Up to N*, else the age from the birth year) and whose
/// server cap is [cap], with the child's [answers] and the household's
/// [placed] ratings. Null: not suggested. Otherwise [RatedFit.above] is the
/// age shown on its *a bit above* line, or null when it is within the line.
///
/// The one rule for a rated title, shared by the suggestions and the ruler's
/// count (T4), so the two can't disagree. The parent's answer comes first
/// (design §5): *No* is never suggested, *Yes* is within the line and *A bit
/// young* in the band above it, whatever age the rating reads as. Otherwise
/// within the line, or up to two years above it, never above the cap; a
/// rating whose age can't be read is left out. With a cap and no line, the
/// cap vouches.
///
/// An open rating (`TP`, design §2b) the household hasn't placed, and the
/// child has no answer for, needs the title's [childrensSign] as well, the
/// same sign an unrated title needs: it says no law restricts the title, not
/// that the title is for children. Placed, or answered, the household has
/// said what it means here.
///
/// A title the household placed ([titleAge], T5) reads at that age whatever
/// its rating says, and needs no sign; the child's *No* for its rating still
/// comes first, and it is never above the cap by either reading.
RatedFit? ratedFit({
  required String rating,
  required Map<String, RatingAnswer> answers,
  required Map<String, int> placed,
  required ParentalRatingLadder ladder,
  required int? cap,
  required int? age,
  bool childrensSign = false,
  int? titleAge,
}) {
  final answer = answers[normalizeRatingName(rating)];
  if (answer == RatingAnswer.no) return null;
  if (titleAge != null) {
    final read = ratedAgeOfName(rating, ladder, placed: placed);
    if (cap != null && (titleAge > cap || (read != null && read > cap))) return null;
    if (age == null || titleAge <= age) return const RatedFit(above: null);
    if (titleAge <= age + 2) return RatedFit(above: titleAge);
    return null;
  }
  if (answer == null && !childrensSign && needsChildrensSign(rating, placed)) return null;
  final rated = ratedAgeOfName(rating, ladder, placed: placed);
  if (cap != null && rated != null && rated > cap) return null;
  if (answer == RatingAnswer.yes) return const RatedFit(above: null);
  if (answer == RatingAnswer.bitYoung) return RatedFit(above: rated ?? (age ?? 0) + 1);
  if (age == null) return const RatedFit(above: null); // the cap vouches
  if (rated == null) return null;
  if (rated <= age) return const RatedFit(above: null);
  if (rated <= age + 2) return RatedFit(above: rated);
  return null;
}

/// A rated title that can be suggested; see [ratedFit].
class RatedFit {
  const RatedFit({required this.above});

  /// The age on its *a bit above* line; null when within the line.
  final int? above;
}

/// How many of a library's rated titles can be suggested to a child, by
/// [ratedFit]: the ruler's live line (T4). [counts] is each rating's title
/// count; an unrated title is never counted, since it is offered only now
/// and then, with a children's signal, and a few per batch. Nor is a title
/// with an open rating the household hasn't placed: whether it shows a
/// children's sign is a title's, not a rating's, so the count can't vouch
/// for it.
int suggestableTitles({
  required Map<String, int> counts,
  required Map<String, RatingAnswer> answers,
  required Map<String, int> placed,
  required ParentalRatingLadder ladder,
  required int? cap,
  required int? age,
}) {
  if (cap == null && age == null) return 0;
  var n = 0;
  for (final MapEntry(key: rating, value: count) in counts.entries) {
    final fit = ratedFit(rating: rating, answers: answers, placed: placed, ladder: ladder, cap: cap, age: age);
    if (fit != null) n += count;
  }
  return n;
}
