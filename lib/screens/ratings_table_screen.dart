// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/auth_session.dart';
import '../models/household_ratings.dart';
import '../models/kid_summary.dart';
import '../models/parental_rating.dart';
import '../providers/kids_providers.dart';
import '../providers/library_providers.dart';
import '../providers/rating_providers.dart';
import '../widgets/adaptive_layout.dart';
import 'rating_posters_screen.dart';
import 'ratings_ruler_screen.dart';

/// *How ratings read here* (T2, `docs/design/rating-table.md`): every rating
/// found in the library, with the age it reads as in this household. Ratings
/// with no age come first, to be placed; a rating already read can be placed
/// elsewhere, and put back.
class RatingsTableScreen extends ConsumerStatefulWidget {
  const RatingsTableScreen({super.key, required this.session});

  final AuthSession session;

  @override
  ConsumerState<RatingsTableScreen> createState() => _RatingsTableScreenState();
}

class _RatingsTableScreenState extends ConsumerState<RatingsTableScreen> {
  @override
  void initState() {
    super.initState();
    // The NEW tag goes once the page has been opened.
    unawaited(Future.microtask(() => ref.read(ratingsTableSeenProvider.notifier).markSeen()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = ref.watch(libraryRatingCountsProvider(widget.session));
    final ladder =
        ref.watch(parentalRatingLadderProvider(widget.session)).asData?.value ?? const ParentalRatingLadder.empty();
    final placed = ref.watch(placedRatingsProvider);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ratingsHowRead)),
      body: ReadableList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(l10n.ratingsTableLead, style: theme.textTheme.bodyMedium),
          ...switch (counts) {
            AsyncData(:final value) => _groups(
              context,
              householdTable(counts: value.rated, placed: placed, ladder: ladder),
              muted,
            ),
            AsyncError() => [
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(l10n.ratingsLoadError, key: const Key('ratings-error')),
              ),
            ],
            _ => const [
              Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }

  List<Widget> _groups(BuildContext context, Map<RatingGroup, List<HouseholdRatingRow>> table, TextStyle? muted) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (table.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(l10n.ratingsEmpty, key: const Key('ratings-empty')),
        ),
      ];
    }
    return [
      for (final MapEntry(key: group, value: rows) in table.entries) ...[
        const SizedBox(height: 24),
        Text(
          groupName(l10n, group),
          key: Key('ratings-group-${group.name}'),
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
        ),
        if (group == RatingGroup.fromServer) Text(l10n.ratingsFromServerSub, style: muted),
        for (final row in rows)
          ListTile(
            key: Key('rating-${row.name}'),
            contentPadding: EdgeInsets.zero,
            title: Text(row.name),
            subtitle: Text(l10n.ratingsTitles(row.count)),
            trailing: row.age == null
                ? FilledButton.tonal(
                    key: Key('rating-place-${row.name}'),
                    onPressed: () => _place(row),
                    child: Text(l10n.ratingsPlace),
                  )
                : Text(ageText(l10n, row.age!), style: theme.textTheme.titleSmall),
            onTap: () => _place(row, placedHere: group == RatingGroup.placed),
          ),
      ],
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.tonalIcon(
            key: const Key('ratings-tune-posters'),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.ratingsTunePosters),
            onPressed: _tuneWithPosters,
          ),
          OutlinedButton.icon(
            key: const Key('ratings-open-ruler'),
            icon: const Icon(Icons.straighten),
            label: Text(l10n.ratingsOpenRuler),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => RatingsRulerScreen(session: widget.session))),
          ),
        ],
      ),
    ];
  }

  /// The posters are asked for one child: chosen first when there are several.
  Future<void> _tuneWithPosters() async {
    final kids = (await ref.read(kidsRosterProvider(widget.session).future)).shortlisted;
    if (!mounted || kids.isEmpty) return;
    final child = kids.length == 1
        ? kids.single
        : await showDialog<KidFace>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(AppLocalizations.of(context).postersWhichChild),
              children: [
                for (final k in kids)
                  SimpleDialogOption(
                    key: Key('posters-child-${k.user.id}'),
                    onPressed: () => Navigator.of(context).pop(k),
                    child: Text(k.user.name),
                  ),
              ],
            ),
          );
    if (child == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RatingPostersScreen(session: widget.session, child: child),
      ),
    );
  }

  Future<void> _place(HouseholdRatingRow row, {bool placedHere = false}) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => PlaceRatingDialog(rating: row.name, age: row.age, canPutBack: placedHere),
    );
    if (chosen == null) return;
    final placed = ref.read(placedRatingsProvider.notifier);
    await (chosen == PlaceRatingDialog.putBack ? placed.unplace(row.name) : placed.place(row.name, chosen));
  }
}

/// The widest the *Place* dialog grows, in logical pixels: Material's
/// largest dialog.
const placeDialogMaxWidth = 560.0;

/// A group's heading on T2.
String groupName(AppLocalizations l10n, RatingGroup group) => switch (group) {
  RatingGroup.toPlace => l10n.ratingsToPlace,
  RatingGroup.placed => l10n.ratingsPlaced,
  RatingGroup.swiss => l10n.ratingsSwiss,
  RatingGroup.frenchCinema => l10n.ratingsFrenchCinema,
  RatingGroup.frenchTv => l10n.ratingsFrenchTv,
  RatingGroup.german => l10n.ratingsGerman,
  RatingGroup.british => l10n.ratingsBritish,
  RatingGroup.usFilm => l10n.ratingsUsFilm,
  RatingGroup.usTv => l10n.ratingsUsTv,
  RatingGroup.fromName => l10n.ratingsFromName,
  RatingGroup.fromServer => l10n.ratingsFromServer,
};

/// A rating's age as T2 shows it: *all ages*, or *12+*.
String ageText(AppLocalizations l10n, int age) => age == 0 ? l10n.ratingsAllAges : l10n.ratingsAgePlus(age);

/// Asks the age a rating is for, 0 (all ages) to 18; or, for one this
/// household placed, offers to put it back.
class PlaceRatingDialog extends StatelessWidget {
  const PlaceRatingDialog({super.key, required this.rating, required this.age, required this.canPutBack, this.heading});

  /// Returned for *Put back*.
  static const putBack = -1;

  final String rating;
  final int? age;
  final bool canPutBack;

  /// In place of the rating's question, for a single title (T5).
  final String? heading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(heading ?? l10n.ratingsPlaceTitle(rating)),
      // Material's widest dialog, less its padding: on a tablet the chips
      // would otherwise run edge to edge, unlike every other dialog here.
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: placeDialogMaxWidth - 48),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var a = 0; a <= 18; a++)
              ChoiceChip(
                key: Key('place-age-$a'),
                label: Text(ageText(l10n, a)),
                selected: a == age,
                onSelected: (_) => Navigator.of(context).pop(a),
              ),
          ],
        ),
      ),
      actions: [
        if (canPutBack)
          TextButton(
            key: const Key('place-put-back'),
            onPressed: () => Navigator.of(context).pop(putBack),
            child: Text(l10n.ratingsPutBack),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancelAction)),
      ],
    );
  }
}
