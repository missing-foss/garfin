// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/auth_session.dart';
import '../models/library_item.dart';
import '../providers/kids_providers.dart';
import '../providers/library_providers.dart';
import '../providers/suggestion_providers.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/library_tile.dart' show ItemPoster;

/// The titles set aside for good, per child (Settings, mock S3).
///
/// Kept on this phone, and the page says so: another parent's phone has its
/// own list. **Undo puts a title back among the suggestions; it does not give
/// it.** The store holds ids only, so names and posters are asked of the
/// server, as the administrator, when the page opens.
class NotForScreen extends ConsumerWidget {
  const NotForScreen({super.key, required this.session});

  final AuthSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lists = ref.watch(notForListsProvider);
    final roster = ref.watch(kidsRosterProvider(session)).value;
    String nameOf(String childId) =>
        roster?.shortlisted.where((k) => k.user.id == childId).firstOrNull?.user.name ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notForTitle)),
      body: ReadableList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(l10n.notForLead, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            l10n.notForKeptHere,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (lists.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(l10n.notForEmpty, key: const Key('not-for-empty')),
            ),
          for (final entry in lists.entries) ...[
            const SizedBox(height: 24),
            Text(nameOf(entry.key), style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
            _ChildList(session: session, childId: entry.key, itemIds: entry.value),
          ],
        ],
      ),
    );
  }
}

class _ChildList extends ConsumerWidget {
  const _ChildList({required this.session, required this.childId, required this.itemIds});

  final AuthSession session;
  final String childId;
  final List<String> itemIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(_namedItemsProvider(_NamedItems(session, itemIds)));
    final byId = {for (final item in items.value ?? const <LibraryItem>[]) item.id: item};
    return Column(
      children: [
        for (final id in itemIds)
          ListTile(
            key: Key('not-for-$childId-$id'),
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(
              width: 40,
              child: byId[id] == null
                  ? null
                  : AspectRatio(
                      aspectRatio: 2 / 3,
                      child: ItemPoster(item: byId[id]!, serverUrl: session.serverUrl),
                    ),
            ),
            // While the names load, nothing rather than an id: an id means
            // nothing to a parent. A title the server no longer has says so.
            title: Text(byId[id]?.name ?? (items.isLoading ? '' : l10n.notForGone)),
            trailing: TextButton(
              onPressed: () => ref.read(notForListsProvider.notifier).remove(childId, id),
              child: Text(l10n.assignUndo),
            ),
          ),
      ],
    );
  }
}

class _NamedItems {
  const _NamedItems(this.session, this.ids);

  final AuthSession session;
  final List<String> ids;

  @override
  bool operator ==(Object other) => other is _NamedItems && other.session == session && _listEquals(other.ids, ids);

  @override
  int get hashCode => Object.hash(session, Object.hashAll(ids));

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Not kept alive: asked when the page is open, and released with it.
final _namedItemsProvider = FutureProvider.autoDispose.family<List<LibraryItem>, _NamedItems>(
  (ref, request) =>
      ref.watch(libraryApiProvider(request.session)).itemsByIds(userId: request.session.userId, ids: request.ids),
);
