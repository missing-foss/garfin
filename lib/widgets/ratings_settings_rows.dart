// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/age_suitability.dart';
import '../models/auth_session.dart';
import '../models/household_ratings.dart';
import '../models/parental_rating.dart';
import '../providers/app_providers.dart';
import '../providers/kids_providers.dart';
import '../providers/library_providers.dart';
import '../providers/rating_providers.dart';
import '../screens/ratings_table_screen.dart';

/// Settings' *Age ratings* section, under its heading (T1): the household
/// table, a line per child, and the note that only suggestions change.
class RatingsSettingsRows extends ConsumerWidget {
  const RatingsSettingsRows({super.key, required this.session});

  final AuthSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final seen = ref.watch(ratingsTableSeenProvider);
    final kids = ref.watch(kidsRosterProvider(session)).asData?.value.shortlisted ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: const Key('settings-ratings-table'),
          leading: const Icon(Icons.table_rows_outlined),
          title: Row(
            children: [
              Flexible(child: Text(l10n.ratingsHowRead)),
              if (!seen) ...[
                const SizedBox(width: 8),
                Container(
                  key: const Key('settings-ratings-new'),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    l10n.ratingsNew,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(_tableSubtitle(l10n, ref)),
          onTap: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RatingsTableScreen(session: session))),
        ),
        for (final kid in kids) _ChildLineTile(childId: kid.user.id, name: kid.user.name),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text(
            l10n.ratingsNote,
            key: const Key('settings-ratings-note'),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  String _tableSubtitle(AppLocalizations l10n, WidgetRef ref) {
    // Both asked for at once: the ladder is not waited for behind the counts.
    final counts = ref.watch(libraryRatingCountsProvider(session)).asData?.value;
    final ladder = ref.watch(parentalRatingLadderProvider(session)).asData?.value ?? const ParentalRatingLadder.empty();
    if (counts == null) return l10n.ratingsHouseholdSubLoading;
    final table = householdTable(counts: counts.rated, placed: ref.watch(placedRatingsProvider), ladder: ladder);
    final toPlace = table[RatingGroup.toPlace]?.length ?? 0;
    final ratings = l10n.ratingsCount(counts.rated.length);
    return toPlace == 0
        ? l10n.ratingsHouseholdSubPlaced(ratings)
        : l10n.ratingsHouseholdSub(ratings, l10n.ratingsToPlaceCount(toPlace));
  }
}

/// A child's line: *Up to 9 · 1 exception*. Tapping sets the age, or goes
/// back to the one from the birth year.
class _ChildLineTile extends ConsumerWidget {
  const _ChildLineTile({required this.childId, required this.name});

  final String childId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (:line, :exceptions) = ref.watch(childRatingLineProvider(childId));
    final birthYear = ref.watch(birthYearStoreProvider).read(childId);
    final fromBirthYear = birthYear == null ? null : guaranteedAge(birthYear: birthYear, today: DateTime.now());
    final age = line ?? fromBirthYear;
    final subtitle = age == null
        ? l10n.ratingsLineNone
        : exceptions == 0
        ? l10n.ratingsLineUpTo(age)
        : l10n.ratingsLineWithExceptions(age, l10n.ratingsExceptionCount(exceptions));

    return ListTile(
      key: Key('settings-ratings-line-$childId'),
      leading: const Icon(Icons.child_care_outlined),
      title: Text(name),
      subtitle: Text(subtitle),
      onTap: () async {
        const fromYear = -1;
        final chosen = await showDialog<int>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(l10n.ratingsLinePickTitle(name)),
            children: [
              RadioGroup<int>(
                groupValue: line ?? fromYear,
                onChanged: (v) => Navigator.of(context).pop(v),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<int>(
                      key: const Key('line-from-birth-year'),
                      value: fromYear,
                      title: Text(
                        fromBirthYear == null
                            ? l10n.ratingsLineFromBirthYearUnset
                            : l10n.ratingsLineFromBirthYear(fromBirthYear),
                      ),
                    ),
                    for (var a = 3; a <= 17; a++)
                      RadioListTile<int>(key: Key('line-$a'), value: a, title: Text(l10n.ratingsLineUpTo(a))),
                  ],
                ),
              ),
            ],
          ),
        );
        if (chosen == null) return;
        await ref.read(childRatingLineProvider(childId).notifier).setLine(chosen == fromYear ? null : chosen);
      },
    );
  }
}
