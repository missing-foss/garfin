// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/suggestion.dart';

/// The four rules, in order, as the owner ruled them.
void main() {
  final now = DateTime.utc(2026, 11, 15, 12);
  final old = DateTime.utc(2020, 1, 1);

  LibraryItem item(
    String id, {
    String type = 'Movie',
    List<String> genres = const [],
    List<String> tags = const [],
    DateTime? added,
    double? rating,
  }) => LibraryItem(
    id: id,
    name: id,
    type: type,
    tags: tags,
    genres: genres,
    dateCreated: added ?? old,
    communityRating: rating,
  );

  List<Suggestion> rank(
    List<LibraryItem> candidates, {
    List<LibraryItem> watched = const [],
    Map<String, String> sets = const {},
    Set<String> setAside = const {},
    bool Function(LibraryItem)? canSee,
    Set<String> skip = const {},
    List<SuggestionGroup> order = defaultSuggestionOrder,
  }) => rankSuggestions(
    order: order,
    candidates: candidates,
    watched: watched,
    startedSets: sets,
    childCanSee: canSee ?? (i) => i.hasLabel('mia'),
    setAside: setAside,
    skip: skip,
    now: now,
  );

  test('each title takes the first rule it meets, in the ruled order', () {
    final watched = [
      item('Paper Boats', genres: ['Animation']),
    ];
    final all = rank(
      [
        item('set member', genres: ['Drama']),
        item('rated', genres: ['Drama'], rating: 8.1),
        item('new', genres: ['Drama'], added: now.subtract(const Duration(days: 3))),
        // Meets all four: rule 1 wins.
        item('alike', genres: ['animation'], added: now, rating: 9),
        item('nothing', genres: ['Drama'], rating: 5),
      ],
      watched: watched,
      sets: {'set member': 'Captain Pebble', 'alike': 'Captain Pebble'},
      // Same genre first, so the five rules read in their own order.
      order: const [
        SuggestionGroup.sameGenre,
        SuggestionGroup.withinAge,
        SuggestionGroup.aboveAge,
        SuggestionGroup.unrated,
      ],
    );
    expect(all.map((s) => (s.item.id, s.reason, s.relatedName)), [
      ('alike', SuggestionReason.watchedAlike, 'Paper Boats'),
      ('new', SuggestionReason.newOnServer, null),
      ('rated', SuggestionReason.rated, null),
      ('set member', SuggestionReason.inStartedSet, 'Captain Pebble'),
      // Meets none of the four: named by the fifth, the last resort, last.
      ('nothing', SuggestionReason.withinAge, null),
    ]);
  });

  group('the order of the kinds', () {
    List<Suggestion> four(List<SuggestionGroup> order) => rankSuggestions(
      candidates: [
        item('alike', genres: ['Animation']),
        item('above', genres: ['Drama']),
        item('within', genres: ['Drama']),
      ],
      aboveAge: const {'above': 9},
      unrated: [
        item('no rating', genres: ['Family']),
      ],
      watched: [
        item('Paper Boats', genres: ['Animation']),
      ],
      startedSets: const {},
      childCanSee: (_) => false,
      setAside: const {},
      now: now,
      order: order,
    );

    test('by default: within their age, a bit above, same genre, unrated', () {
      expect(four(defaultSuggestionOrder).map((s) => s.item.id), ['within', 'above', 'alike', 'no rating']);
    });

    test('as the parent set it', () {
      expect(
        four(const [
          SuggestionGroup.unrated,
          SuggestionGroup.sameGenre,
          SuggestionGroup.aboveAge,
          SuggestionGroup.withinAge,
        ]).map((s) => s.item.id),
        ['no rating', 'alike', 'above', 'within'],
      );
    });

    test('every reason belongs to one kind', () {
      expect(
        {for (final r in SuggestionReason.values) r: groupOf(r)},
        {
          SuggestionReason.watchedAlike: SuggestionGroup.sameGenre,
          SuggestionReason.newOnServer: SuggestionGroup.withinAge,
          SuggestionReason.rated: SuggestionGroup.withinAge,
          SuggestionReason.inStartedSet: SuggestionGroup.withinAge,
          SuggestionReason.withinAge: SuggestionGroup.withinAge,
          SuggestionReason.aboveAge: SuggestionGroup.aboveAge,
          SuggestionReason.noRating: SuggestionGroup.unrated,
        },
      );
    });
  });

  test('the line names the most recent watched title sharing a genre', () {
    final s = rank(
      [
        item('Kite Day', genres: ['Animation', 'Family']),
      ],
      watched: [
        item('Fox Hill', genres: ['Family']),
        item('Paper Boats', genres: ['Animation']),
      ],
    ).single;
    expect(s.relatedName, 'Fox Hill');
  });

  test('new means added within 30 days, not in the future', () {
    expect(
      rank([item('a', added: now.subtract(const Duration(days: 30)))]).single.reason,
      SuggestionReason.newOnServer,
    );
    // Past 30 days, or dated in the future: not new, so only the fifth rule.
    expect(rank([item('b', added: now.subtract(const Duration(days: 31)))]).single.reason, SuggestionReason.withinAge);
    expect(rank([item('c', added: now.add(const Duration(days: 1)))]).single.reason, SuggestionReason.withinAge);
  });

  test('rated means 7 or more', () {
    expect(rank([item('a', rating: 7)]).single.reason, SuggestionReason.rated);
    expect(rank([item('b', rating: 6.9)]).single.reason, SuggestionReason.withinAge);
  });

  test('left out: what the child sees, what was set aside, collections, duplicates', () {
    final out = rank(
      [
        item('given', rating: 9, tags: ['Mia']),
        item('not now', rating: 9),
        item('a set', type: 'BoxSet', rating: 9),
        item('kept', rating: 9),
        item('kept', rating: 9),
      ],
      setAside: {'not now'},
    );
    expect(out.map((s) => s.item.id), ['kept']);
  });

  test('ties go to the newest, then by name; never more than five', () {
    final out = rank([
      for (var d = 0; d < 7; d++) item('t$d', rating: 8, added: DateTime.utc(2025, 1, 1 + d)),
      item('a-same', rating: 8, added: DateTime.utc(2025, 1, 7)),
    ]);
    expect(out.map((s) => s.item.id), ['a-same', 't6', 't5', 't4', 't3']);
  });

  test("a watched title isn't its own reason", () {
    final paper = item('Paper Boats', genres: ['Animation']);
    expect(
      rank([paper], watched: [paper], canSee: (_) => false).single.reason,
      SuggestionReason.withinAge,
      reason: 'only the last resort names it, never "same genre as itself"',
    );
  });

  test('skip: titles shown since Kids opened are left out, the next ones come up', () {
    final out = rank(
      [for (var d = 0; d < 7; d++) item('t$d', rating: 8, added: DateTime.utc(2025, 1, 1 + d))],
      skip: {'t6', 't5'},
    );
    expect(out.map((s) => s.item.id), ['t4', 't3', 't2', 't1', 't0']);
  });
}
