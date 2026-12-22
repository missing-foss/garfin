// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/age_suitability.dart';
import '../models/auth_session.dart';
import '../models/library_item.dart';
import '../models/parental_rating.dart';
import '../models/rating_table.dart' show needsChildrensSign;
import '../providers/library_providers.dart';
import '../providers/rating_providers.dart';
import '../screens/ratings_table_screen.dart' show PlaceRatingDialog, ageText;

/// *How it reads here* on a title's sheet (design §2b, T5): its rating and
/// what it reads as in this household, and *Place this title*, an age for
/// this title only, for every child.
class TitleReadsHere extends ConsumerWidget {
  const TitleReadsHere({super.key, required this.session, required this.item});

  final AuthSession session;
  final LibraryItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ladder = ref.watch(parentalRatingLadderProvider(session)).asData?.value ?? const ParentalRatingLadder.empty();
    final placed = ref.watch(placedRatingsProvider);
    final titleAge = ref.watch(placedTitlesProvider)[item.id];
    final rating = (item.officialRating ?? '').trim();
    final ratingAge = rating.isEmpty ? null : ratedAgeOfName(rating, ladder, placed: placed);

    final reads = switch (titleAge) {
      final int a => l10n.titleReadsPlaced(ageText(l10n, a)),
      _ when rating.isEmpty => l10n.titleReadsUnrated,
      _ when needsChildrensSign(rating, placed) => l10n.titleReadsOpen,
      _ when ratingAge != null => ageText(l10n, ratingAge),
      _ => l10n.titleReadsUnknown,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.titleReadsHere, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        Text(
          l10n.titleReadsLine(rating.isEmpty ? l10n.titleNoRating : rating, reads),
          key: const Key('title-reads'),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const Key('place-title'),
            onPressed: () => _place(context, ref, titleAge),
            child: Text(l10n.placeTitle),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.placeTitleNote,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<void> _place(BuildContext context, WidgetRef ref, int? current) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => PlaceRatingDialog(
        rating: item.name,
        heading: AppLocalizations.of(context).placeTitleHeading(item.name),
        age: current,
        canPutBack: current != null,
      ),
    );
    if (chosen == null) return;
    final titles = ref.read(placedTitlesProvider.notifier);
    if (chosen == PlaceRatingDialog.putBack) {
      await titles.unplace(item.id);
    } else {
      await titles.place(item.id, chosen);
    }
  }
}
