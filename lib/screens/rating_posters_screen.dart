// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/age_suitability.dart';
import '../models/auth_session.dart';
import '../models/kid_summary.dart';
import '../models/library_item.dart';
import '../models/rating_posters.dart';
import '../providers/app_providers.dart';
import '../providers/library_providers.dart';
import '../providers/rating_providers.dart';
import '../providers/suggestion_providers.dart';
import '../repositories/suggestion_choices_store.dart';
import '../widgets/library_tile.dart' show ItemPoster;

/// *Is this OK for Nina?* (T3, `docs/design/rating-table.md` §2): real
/// posters from the library, one rating at a time, each answered *No*, *A
/// bit young* or *Yes*. Each answer is the child's answer for **the rating**,
/// not only that title, so about ten set the child's line across the
/// library. The rating is shown only when asked.
///
/// An open rating (`TP`) the household hasn't placed is the exception (T3b):
/// its poster says why, and the answer is for that film alone, placed for
/// every child or set aside for this one ([openPosterPlacement]). Nothing is
/// ever written for the rating itself. It is asked only for a child whose age
/// is known, since the placement is made from it.
class RatingPostersScreen extends ConsumerStatefulWidget {
  const RatingPostersScreen({super.key, required this.session, required this.child});

  final AuthSession session;
  final KidFace child;

  @override
  ConsumerState<RatingPostersScreen> createState() => _RatingPostersScreenState();
}

class _RatingPostersScreenState extends ConsumerState<RatingPostersScreen> {
  /// The ratings this round asks about, fixed when the counts first arrive:
  /// answering one must not reorder the rest.
  List<String>? _queue;
  int _index = 0;
  int _answered = 0;
  bool _showRating = false;

  /// An answer is being saved: the buttons wait, so a second tap can't
  /// answer the next rating unseen.
  bool _saving = false;
  Future<LibraryItem?>? _poster;

  /// The child's age as the suggestions read it: the line set in Settings,
  /// or the age the birth year guarantees. Null when neither is known.
  int? _age;

  String get _childId => widget.child.user.id;

  void _start(Map<String, int> counts) {
    final store = ref.read(suggestionChoicesStoreProvider);
    final birthYear = ref.read(birthYearStoreProvider).read(_childId);
    _age =
        store.lineFor(_childId) ??
        (birthYear == null ? null : guaranteedAge(birthYear: birthYear, today: DateTime.now()));
    _queue = posterRatings(
      counts: counts,
      answered: store.ratingAnswers(_childId).keys.toSet(),
      placed: ref.read(placedRatingsProvider),
      withOpen: _age != null,
    );
    _load();
  }

  void _load() {
    final queue = _queue!;
    if (_index >= queue.length) {
      _poster = null;
      return;
    }
    final rating = queue[_index];
    final open = isOpenPoster(rating, ref.read(placedRatingsProvider));
    final store = ref.read(suggestionChoicesStoreProvider);
    // For a film-by-film poster, a film set aside for this child has had its
    // answer. A placed film is still asked about: the answer replaces the
    // placement, as agreed.
    final done = open ? store.notFor(_childId).toSet() : const <String>{};
    final placed = open ? store.placedTitles().keys.toSet() : const <String>{};
    _poster = ref
        .read(libraryApiProvider(widget.session))
        .itemsRated(userId: widget.session.userId, rating: rating)
        .then<LibraryItem?>((all) {
          final items = all.where((i) => !done.contains(i.id)).toList();
          // A film nobody has placed before one already placed, so a placed
          // film comes back only once every other has an answer; within
          // each, a poster with a picture first. A title with none still asks.
          LibraryItem? pick(Iterable<LibraryItem> from) =>
              from.where((i) => i.primaryImageTag != null).firstOrNull ?? from.firstOrNull;
          return pick(items.where((i) => !placed.contains(i.id))) ?? pick(items);
        })
        .catchError((Object _) => null);
  }

  /// To the next rating: after an answer, or past one with no title to show.
  void _next() => setState(() {
    _index++;
    _showRating = false;
    _load();
  });

  Future<void> _answer(String rating, LibraryItem item, RatingAnswer answer) async {
    // A tap still in flight for a poster already answered: the next rating
    // has not been seen yet.
    if (_saving || _index >= _queue!.length || _queue![_index] != rating) return;
    setState(() => _saving = true);
    try {
      if (isOpenPoster(rating, ref.read(placedRatingsProvider))) {
        final age = openPosterPlacement(answer, _age!);
        if (age != null) {
          await ref.read(placedTitlesProvider.notifier).place(item.id, age);
        } else {
          await ref.read(notForListsProvider.notifier).add(_childId, item.id);
          ref.invalidate(kidSuggestionsProvider);
        }
      } else {
        await ref.read(childRatingLineProvider(_childId).notifier).answer(rating, answer);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    _answered++;
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final counts = ref.watch(libraryRatingCountsProvider(widget.session));
    if (_queue == null) {
      if (counts case AsyncData(:final value)) _start(value.rated);
    }

    final Widget body;
    if (_queue == null) {
      body = counts is AsyncError
          ? Center(child: Text(l10n.ratingsLoadError, key: const Key('posters-error')))
          : const Center(child: CircularProgressIndicator());
    } else if (_index >= _queue!.length) {
      body = _Done(name: widget.child.user.name, answered: _answered, any: _queue!.isNotEmpty);
    } else {
      final rating = _queue![_index];
      body = FutureBuilder<LibraryItem?>(
        key: ValueKey('posters-$_index'),
        future: _poster,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final item = snap.data;
          if (item == null) {
            // Nothing to show for this rating: on to the next, without a
            // question the parent cannot answer.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _queue![_index] == rating) _next();
            });
            return const SizedBox.shrink();
          }
          return _Poster(
            item: item,
            rating: rating,
            serverUrl: widget.session.serverUrl,
            name: widget.child.user.name,
            position: _index + 1,
            total: _queue!.length,
            open: isOpenPoster(rating, ref.watch(placedRatingsProvider)),
            showRating: _showRating,
            onShowRating: () => setState(() => _showRating = true),
            onAnswer: _saving ? null : (a) => _answer(rating, item, a),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ratingsTunePosters)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: body),
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({
    required this.item,
    required this.rating,
    required this.serverUrl,
    required this.name,
    required this.position,
    required this.total,
    required this.open,
    required this.showRating,
    required this.onShowRating,
    required this.onAnswer,
  });

  final LibraryItem item;
  final String rating;
  final String serverUrl;
  final String name;
  final int position;
  final int total;

  /// An open rating's poster: the answer is for this film alone (T3b).
  final bool open;
  final bool showRating;
  final VoidCallback onShowRating;

  /// Null while an answer is being saved: the buttons are disabled.
  final ValueChanged<RatingAnswer>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(l10n.postersQuestion(name), key: const Key('posters-question'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: (position - 1) / total),
        const SizedBox(height: 4),
        Text(
          l10n.postersProgress(position, total),
          key: const Key('posters-progress'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Center(
          child: SizedBox(
            width: 220,
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ItemPoster(key: Key('posters-item-${item.id}'), item: item, serverUrl: serverUrl),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(item.name, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        if (open)
          Card(
            key: const Key('posters-open-banner'),
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.postersOpenBanner(rating),
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer),
              ),
            ),
          )
        else
          Center(
            child: showRating
                ? Chip(key: const Key('posters-rating'), label: Text(rating))
                : TextButton(
                    key: const Key('posters-show-rating'),
                    onPressed: onShowRating,
                    child: Text(l10n.postersShowRating),
                  ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('posters-no'),
                onPressed: onAnswer == null ? null : () => onAnswer!(RatingAnswer.no),
                child: Text(l10n.postersNo),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                key: const Key('posters-young'),
                onPressed: onAnswer == null ? null : () => onAnswer!(RatingAnswer.bitYoung),
                child: Text(l10n.postersBitYoung, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                key: const Key('posters-yes'),
                onPressed: onAnswer == null ? null : () => onAnswer!(RatingAnswer.yes),
                child: Text(l10n.postersYes),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          open ? l10n.postersOpenHint(rating) : l10n.postersHint,
          key: const Key('posters-hint'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.name, required this.answered, required this.any});

  final String name;
  final int answered;

  /// Whether this round had any rating to ask about at all.
  final bool any;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      children: [
        Text(
          any ? l10n.postersDone(answered, name) : l10n.postersNothingLeft(name),
          key: const Key('posters-done'),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(l10n.postersDoneNote, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(
            key: const Key('posters-finish'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.postersFinish),
          ),
        ),
      ],
    );
  }
}

/// What a poster's answer for an open rating does to that one film, for a
/// child of [age] (agreed on the design issue):
/// - *Yes* places the film at the child's age;
/// - *A bit young* places it two years above, the child's *a bit above* band;
/// - *No* places nothing: the film is *Not for* this child, since "not for an
///   8-year-old" says nothing about the age it does suit.
/// Never more than 18, the top of every table.
int? openPosterPlacement(RatingAnswer answer, int age) => switch (answer) {
  RatingAnswer.yes => age.clamp(0, 18),
  RatingAnswer.bitYoung => (age + 2).clamp(0, 18),
  RatingAnswer.no => null,
};
