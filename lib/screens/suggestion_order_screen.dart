// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/suggestion.dart';
import '../providers/suggestion_providers.dart';
import '../widgets/adaptive_layout.dart';

/// *Order of suggestions*: the four kinds of suggestion in the order a batch
/// lists them, dragged into a new one. Each move is kept at once and reaches
/// every child's batch.
class SuggestionOrderScreen extends ConsumerWidget {
  const SuggestionOrderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final order = ref.watch(suggestionOrderProvider);
    final controller = ref.read(suggestionOrderProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsSuggestionOrder)),
      body: ReadableWidth(
        child: ReorderableListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          header: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.settingsSuggestionOrderLead, style: theme.textTheme.bodyMedium),
          ),
          footer: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('suggestion-order-reset'),
                onPressed: listEquals(order, defaultSuggestionOrder)
                    ? null
                    : () => controller.set(defaultSuggestionOrder),
                child: Text(l10n.settingsSuggestionOrderReset),
              ),
            ),
          ),
          onReorderItem: (from, to) {
            final next = [...order];
            next.insert(to, next.removeAt(from));
            unawaited(controller.set(next));
          },
          children: [
            for (final (i, group) in order.indexed)
              ListTile(
                key: Key('suggestion-order-${group.name}'),
                leading: CircleAvatar(radius: 14, child: Text((i + 1).toString())),
                title: Text(suggestionGroupName(l10n, group)),
                trailing: ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
              ),
          ],
        ),
      ),
    );
  }
}

/// A kind of suggestion, named as the setting names it.
String suggestionGroupName(AppLocalizations l10n, SuggestionGroup group) => switch (group) {
  SuggestionGroup.withinAge => l10n.suggestionGroupWithinAge,
  SuggestionGroup.aboveAge => l10n.suggestionGroupAboveAge,
  SuggestionGroup.sameGenre => l10n.suggestionGroupSameGenre,
  SuggestionGroup.unrated => l10n.suggestionGroupUnrated,
};
