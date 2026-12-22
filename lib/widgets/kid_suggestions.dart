// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/suggestion.dart';
import '../repositories/suggestion_choices_store.dart';
import 'library_tile.dart' show ItemPoster;

/// The *Suggestions for {child}* card, under the two cards a child's row
/// already opens (mock K2, K3).
///
/// It draws what it is given and reports taps; which titles are listed, and
/// what Add, Not now and Not for do, belong to `KidCard`. That keeps one
/// batch per card, shared with the count on the collapsed row.
class KidSuggestionsCard extends StatelessWidget {
  const KidSuggestionsCard({
    super.key,
    required this.childName,
    required this.serverUrl,
    required this.byAge,
    required this.kinds,
    required this.suggestions,
    required this.onKinds,
    required this.onOpen,
    required this.onAdd,
    required this.onNotNow,
    required this.onNotFor,
    this.onMore,
    this.onRefresh,
    this.busy = false,
    this.searchedDeeper = false,
    this.setAsideCount = 0,
    this.onSetAside,
  });

  final String childName;
  final String serverUrl;

  /// Bounded by the child's age (no rating limit, a birth year), which the
  /// lead line says instead of "rating limit".
  final bool byAge;
  final SuggestionKinds kinds;
  final List<Suggestion> suggestions;
  final ValueChanged<SuggestionKinds> onKinds;

  /// The poster or the title tapped: the title's detail, as a tap opens it
  /// in the Library.
  final ValueChanged<Suggestion> onOpen;
  final ValueChanged<Suggestion> onAdd;
  final ValueChanged<Suggestion> onNotNow;
  final ValueChanged<Suggestion> onNotFor;

  /// *Suggest more* under a batch, and *Show suggestions* in place of an
  /// empty one: both ask for a new batch, reading deeper (mock M2, M4).
  final VoidCallback? onMore;

  /// The ↻ in the header: this child's batch asked again from the top,
  /// without reloading Kids (mock M3).
  final VoidCallback? onRefresh;

  /// A new batch is being asked: the buttons wait.
  final bool busy;

  /// The last batch came from a deeper search, so an empty card says nothing
  /// is left rather than only offering to look (mock M4).
  final bool searchedDeeper;

  /// The child's *Not for this child* titles, which [onSetAside] opens.
  final int setAsideCount;
  final VoidCallback? onSetAside;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      key: const Key('kid-suggestions'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.kidsSuggestionsSection(childName),
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                if (onRefresh != null)
                  IconButton(
                    key: const Key('kid-suggestions-refresh'),
                    tooltip: l10n.kidsSuggestionRefresh(childName),
                    visualDensity: VisualDensity.compact,
                    onPressed: busy ? null : onRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              byAge ? l10n.kidsSuggestionsLeadAge(childName) : l10n.kidsSuggestionsLead(childName),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            SegmentedButton<SuggestionKinds>(
              segments: [
                ButtonSegment(value: SuggestionKinds.films, label: Text(l10n.kidsSuggestionsFilms)),
                ButtonSegment(value: SuggestionKinds.series, label: Text(l10n.kidsSuggestionsSeries)),
                ButtonSegment(value: SuggestionKinds.both, label: Text(l10n.kidsSuggestionsBoth)),
              ],
              selected: {kinds},
              onSelectionChanged: (set) => onKinds(set.single),
            ),
            for (final s in suggestions)
              _Row(
                key: Key('suggestion-${s.item.id}'),
                suggestion: s,
                childName: childName,
                serverUrl: serverUrl,
                onOpen: () => onOpen(s),
                onAdd: () => onAdd(s),
                onNotNow: () => onNotNow(s),
                onNotFor: () => onNotFor(s),
              ),
            if (suggestions.isEmpty && searchedDeeper) ...[
              const SizedBox(height: 16),
              Text(
                l10n.kidsSuggestionEmptyTitle(childName),
                key: const Key('kid-suggestions-empty'),
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(l10n.kidsSuggestionEmptyBody(childName), style: theme.textTheme.bodySmall),
            ],
            if (onMore != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (suggestions.isEmpty)
                    FilledButton.tonal(
                      key: const Key('kid-suggestions-show'),
                      onPressed: busy ? null : onMore,
                      child: Text(l10n.kidsSuggestionShow),
                    )
                  else
                    TextButton(
                      key: const Key('kid-suggestions-more'),
                      onPressed: busy ? null : onMore,
                      child: Text(l10n.kidsSuggestionMore),
                    ),
                  if (suggestions.isEmpty && searchedDeeper && setAsideCount > 0 && onSetAside != null)
                    TextButton(
                      key: const Key('kid-suggestions-set-aside'),
                      onPressed: onSetAside,
                      child: Text(l10n.kidsSuggestionSetAside(setAsideCount)),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// In place of suggestions, for a child with neither a rating limit nor a
/// birth year: nothing could keep a suggestion within their age, so none are
/// made, and the card says why rather than looking broken.
class KidSuggestionsNeedLimit extends StatelessWidget {
  const KidSuggestionsNeedLimit({super.key, required this.childName});

  final String childName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      key: const Key('kid-suggestions-need-limit'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.kidsSuggestionsSection(childName),
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(l10n.kidsSuggestionsNeedLimit, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The reason line: the first rule the title met, in the parent's language.
String suggestionReason(AppLocalizations l10n, Suggestion s, String childName) => switch (s.reason) {
  SuggestionReason.watchedAlike => l10n.kidsSuggestionWhyWatched(s.relatedName ?? '', childName),
  SuggestionReason.newOnServer => l10n.kidsSuggestionWhyNew,
  // One decimal, with the locale's own separator (8.1, 8,1).
  SuggestionReason.rated => l10n.kidsSuggestionWhyRated(_oneDecimal(s.item.communityRating ?? 0, l10n.localeName)),
  SuggestionReason.inStartedSet => l10n.kidsSuggestionWhySet(s.relatedName ?? '', childName),
  SuggestionReason.withinAge => l10n.kidsSuggestionWhyWithinAge(childName),
  SuggestionReason.aboveAge => l10n.kidsSuggestionWhyAboveAge(childName, s.ratedAge ?? 0),
  SuggestionReason.noRating => l10n.kidsSuggestionWhyNoRating,
};

String _oneDecimal(double value, String locale) {
  final text = value.toStringAsFixed(1);
  return locale.startsWith('fr') ? text.replaceAll('.', ',') : text;
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.suggestion,
    required this.childName,
    required this.serverUrl,
    required this.onOpen,
    required this.onAdd,
    required this.onNotNow,
    required this.onNotFor,
  });

  final Suggestion suggestion;
  final String childName;
  final String serverUrl;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  final VoidCallback onNotNow;
  final VoidCallback onNotFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final item = suggestion.item;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ItemPoster(item: item, serverUrl: serverUrl),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: Key('suggestion-open-${item.id}'),
                        onTap: onOpen,
                        child: Semantics(button: true, label: item.name),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            key: Key('suggestion-title-${item.id}'),
                            onTap: onOpen,
                            child: Text(item.name, style: theme.textTheme.titleSmall),
                          ),
                          Text(
                            item.type == 'Series' ? l10n.kidsSuggestionKindSeries : l10n.kidsSuggestionKindFilm,
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    // *Not for {child}* is the rarer, lasting choice: kept off
                    // the row so it is not tapped by mistake (mock K3).
                    PopupMenuButton<void>(
                      key: Key('suggestion-menu-${item.id}'),
                      itemBuilder: (_) => [
                        PopupMenuItem<void>(onTap: onNotFor, child: Text(l10n.kidsSuggestionNotFor(childName))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(suggestionReason(l10n, suggestion, childName), style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton(onPressed: onAdd, child: Text(l10n.kidsSuggestionAdd)),
                    TextButton(onPressed: onNotNow, child: Text(l10n.kidsSuggestionNotNow)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How long *Not now* lasts, as Settings and the toast say it.
String notNowPeriodText(AppLocalizations l10n, NotNowPeriod period) => switch (period) {
  NotNowPeriod.threeMonths => l10n.suggestionsPeriodThreeMonths,
  NotNowPeriod.sixMonths => l10n.suggestionsPeriodSixMonths,
  NotNowPeriod.oneYear => l10n.suggestionsPeriodOneYear,
};
