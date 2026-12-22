// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/collection_set.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// A child's batch, end to end against a scripted server.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 11, 15, 12);
  late FakeJellyfinServer server;
  late SuggestionChoicesStore choices;
  late SuggestionsRepository repo;

  Map<String, dynamic> row(
    String id, {
    String type = 'Movie',
    List<String> tags = const [],
    List<String> genres = const [],
    String rating = 'PG',
    double? community,
    String created = '2020-01-01T00:00:00Z',
  }) => {
    'Id': id,
    'Name': id,
    'Type': type,
    'Tags': tags,
    'Genres': genres,
    'OfficialRating': rating,
    'CommunityRating': ?community,
    'DateCreated': created,
  };

  KidSummary mia({int? cap = 10, int? birthYear, bool allow = true, List<String> blockUnrated = const []}) =>
      KidSummary(
        user: JellyfinUser(
          id: 'mia-1',
          name: 'Mia',
          policy: UserPolicy(
            isAdministrator: false,
            isDisabled: false,
            allowedTags: allow ? const ['Mia'] : const [],
            blockedTags: allow ? const [] : const ['grown-up'],
            maxParentalRating: cap,
            blockUnratedItems: blockUnrated,
          ),
        ),
        birthYear: birthYear,
      );

  const ladder = ParentalRatingLadder([
    ParentalRating(name: 'G', value: 0),
    ParentalRating(name: 'PG', value: 10),
    ParentalRating(name: 'R', value: 17),
  ]);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    choices = SuggestionChoicesStore(await SharedPreferences.getInstance());
    server = FakeJellyfinServer();
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: server,
    ).create(baseUrl: 'http://host:8096');
    repo = SuggestionsRepository(api: api, adminUserId: 'admin-1', choices: choices, clock: () => now);
    server.on(
      '/UserViews',
      json: {
        'Items': [
          {'Id': 'lib-films', 'Name': 'Films', 'CollectionType': 'movies'},
          {'Id': 'lib-series', 'Name': 'Series', 'CollectionType': 'tvshows'},
          {'Id': 'lib-music', 'Name': 'Music', 'CollectionType': 'music'},
        ],
      },
    );
    server.onQuery(
      '/Items',
      (q) => q['filters'] == 'IsPlayed',
      json: {
        'Items': [
          row('Paper Boats', genres: ['Animation'], tags: ['Mia']),
        ],
      },
    );
    server.onQuery('/Items', (q) => q['filters'] == 'IsFavorite', json: {'Items': <dynamic>[]});
    server.onQuery(
      '/Items',
      (q) => q['genres'] == 'Animation',
      json: {
        'Items': [
          row('Kite Day', genres: ['Animation']),
          row('Paper Boats', genres: ['Animation'], tags: ['Mia']),
        ],
      },
    );
    server.onQuery(
      '/Items',
      (q) => q['minCommunityRating'] != null,
      json: {
        'Items': [
          row('High Comedy', genres: ['Comedy'], community: 8.1),
        ],
      },
    );
    server.onQuery(
      '/Items',
      (q) => q['userId'] == 'admin-1' && q['genres'] == null && q['minCommunityRating'] == null,
      json: {
        'Items': [
          row('Fresh Drama', genres: ['Drama'], created: '2026-11-10T00:00:00Z'),
          row('Old Drama', genres: ['Drama']),
          row('Pebble Two', genres: ['Adventure']),
        ],
      },
    );
  });

  CollectionIndex pebbleSet() => CollectionIndex([
    CollectionSet(
      collection: const LibraryItem(id: 'set-1', name: 'Captain Pebble', type: 'BoxSet', tags: []),
      members: const [
        LibraryItem(id: 'Paper Boats', name: 'Paper Boats', type: 'Movie', tags: ['Mia']),
        LibraryItem(id: 'Pebble Two', name: 'Pebble Two', type: 'Movie', tags: []),
      ],
    ),
  ]);

  Future<List<Suggestion>> batch(KidSummary kid, {SuggestionKinds kinds = SuggestionKinds.films}) =>
      repo.batchFor(kid: kid, kinds: kinds, collections: pebbleSet(), ladder: ladder);

  test('all five rules, in order, from the libraries the child opens', () async {
    final out = await batch(mia());
    expect(out.map((s) => (s.item.id, s.reason, s.relatedName)), [
      // The default order: within their age first, same genre after it.
      ('Fresh Drama', SuggestionReason.newOnServer, null),
      ('High Comedy', SuggestionReason.rated, null),
      ('Pebble Two', SuggestionReason.inStartedSet, 'Captain Pebble'),
      ('Old Drama', SuggestionReason.withinAge, null),
      ('Kite Day', SuggestionReason.watchedAlike, 'Paper Boats'),
    ]);
  });

  test("the order set in Settings is the batch's order; a stored order missing a kind falls back", () async {
    await choices.setSuggestionOrder(const [
      SuggestionGroup.sameGenre,
      SuggestionGroup.withinAge,
      SuggestionGroup.aboveAge,
      SuggestionGroup.unrated,
    ]);
    expect((await batch(mia())).first.item.id, 'Kite Day');

    await choices.setSuggestionOrder(const [SuggestionGroup.sameGenre]);
    expect(choices.suggestionOrder, defaultSuggestionOrder);
    expect((await batch(mia())).last.item.id, 'Kite Day');
  });

  test("every candidate query: as the admin, in one library, within the child's cap", () async {
    await batch(mia());
    final candidates = server.requests.where((r) => r.path == '/Items' && r.queryParameters['userId'] == 'admin-1');
    expect(candidates, hasLength(3), reason: 'films only: one library, three queries');
    for (final r in candidates) {
      expect(r.queryParameters['parentId'], 'lib-films');
      expect(r.queryParameters['maxOfficialRating'], 10);
      expect(r.queryParameters['IncludeItemTypes'], 'Movie');
    }
  });

  test('both kinds: a series library is asked too; a music library never', () async {
    await batch(mia(), kinds: SuggestionKinds.both);
    final parents = server.requests
        .where((r) => r.queryParameters['userId'] == 'admin-1')
        .map((r) => r.queryParameters['parentId'])
        .toSet();
    expect(parents, {'lib-films', 'lib-series'});
  });

  test('set aside: Not now and Not for are left out', () async {
    await choices.putNotNow('mia-1', 'Kite Day', now: now);
    await choices.putNotFor('mia-1', 'High Comedy');
    final out = await batch(mia());
    expect(out.map((s) => s.item.id), ['Fresh Drama', 'Pebble Two', 'Old Drama']);
  });

  test('no cap and no birth year: no suggestions, and nothing asked', () async {
    expect(await batch(mia(cap: null)), isEmpty);
    expect(server.requests, isEmpty);
  });

  test('no cap but a birth year: only titles rated within the age', () async {
    server.onQuery(
      '/Items',
      (q) => q['minCommunityRating'] != null,
      json: {
        'Items': [
          row('High Comedy', community: 8.1),
          row('Grown Up', rating: 'R', community: 9),
          row('Unrated', rating: '', community: 9),
        ],
      },
    );
    final out = await batch(mia(cap: null, birthYear: 2014));
    expect(out.map((s) => s.item.id), isNot(contains('Grown Up')));
    expect(out.map((s) => s.item.id), isNot(contains('Unrated')), reason: 'an unknown rating is not within an age');
    expect(out.map((s) => s.item.id), contains('High Comedy'));
    expect(
      server.requests
          .where((r) => r.queryParameters['userId'] == 'admin-1')
          .map((r) => r.queryParameters['maxOfficialRating'])
          .toSet(),
      {null},
    );
  });

  test(
    'no cap, a ladder that knows none of the ratings: an all-ages title is still within a five-year-old\'s age',
    () async {
      // The CH ladder measured on 12.4.0 knows neither U nor any CH-x. (TP,
      // an open rating, needs a children's sign: its own tests below.)
      const ch = ParentalRatingLadder([
        ParentalRating(name: 'Approved', value: 0),
        ParentalRating(name: '10', value: 10),
        ParentalRating(name: '14', value: 14),
      ]);
      server.onQuery(
        '/Items',
        (q) => q['minCommunityRating'] != null,
        json: {
          'Items': [
            row('All Ages', rating: 'U', community: 8),
            row('Swiss Zero', rating: 'CH-0', community: 8),
            row('Swiss Twelve', rating: 'CH-12', community: 8),
            row('Not Rated', rating: 'NR', community: 8),
          ],
        },
      );
      final out = (await repo.batchFor(
        kid: mia(cap: null, birthYear: 2020),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ch,
      )).map((s) => s.item.id);
      expect(out, containsAll(['All Ages', 'Swiss Zero']));
      expect(out, isNot(contains('Swiss Twelve')), reason: 'twelve is above five');
      expect(out, isNot(contains('Not Rated')), reason: 'no age in the name: unknown, dropped');
    },
  );

  test(
    'with a cap: an unrated title without a children\'s signal is never suggested, though the cap lets it through',
    () async {
      server.onQuery(
        '/Items',
        (q) => q['minCommunityRating'] != null,
        json: {
          'Items': [row('Unrated', rating: '', community: 9), row('Rated', community: 9)],
        },
      );
      final out = (await batch(mia())).map((s) => s.item.id);
      expect(out, contains('Rated'));
      expect(out, isNot(contains('Unrated')));
    },
  );

  test('a block-list child: suggested what carries a blocked label is what they cannot see', () async {
    server.onQuery(
      '/Items',
      (q) => q['minCommunityRating'] != null,
      json: {
        'Items': [
          row('Blocked', tags: ['grown-up'], community: 8),
          row('Open', community: 8),
        ],
      },
    );
    final out = await batch(mia(allow: false));
    expect(out.map((s) => s.item.id), contains('Blocked'));
    expect(out.map((s) => s.item.id), isNot(contains('Open')));
  });

  group('rule 4, a bit above their age, and rule 5, some unrated titles', () {
    // Born 2020: five on the test's date. No cap unless a test sets one.
    Future<List<Suggestion>> withRated(List<Map<String, dynamic>> rows, {KidSummary? kid}) {
      server.onQuery('/Items', (q) => q['minCommunityRating'] != null, json: {'Items': rows});
      return repo.batchFor(
        kid: kid ?? mia(cap: null, birthYear: 2020),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
      );
    }

    group('TP, an open rating (design §2b)', () {
      List<Map<String, dynamic>> rows() => [
        row('Pebble Picnic', rating: 'TP', genres: ['Family']),
        row('Grown Up', rating: 'TP', genres: ['Drama']),
        row('Plain', rating: 'U'),
      ];

      test("a TP title is suggested only with a children's sign; U as before", () async {
        final out = (await withRated(rows())).map((s) => s.item.id);
        expect(out, containsAll(['Pebble Picnic', 'Plain']));
        expect(out, isNot(contains('Grown Up')));
      });

      test('placed at an age, every TP title reads at it, sign or not', () async {
        await choices.placeRating('TP', 4);
        expect((await withRated(rows())).map((s) => s.item.id), containsAll(['Pebble Picnic', 'Grown Up', 'Plain']));
      });

      test("placed above the child's line: none, sign or not", () async {
        await choices.placeRating('TP', 12);
        expect((await withRated(rows())).map((s) => s.item.id), ['Plain']);
      });

      test('a title placed on its sheet: suggested at its age, sign or not, rated or not (T5)', () async {
        await choices.placeTitle('Grown Up', 4);
        await choices.placeTitle('No Label', 3);
        await choices.placeTitle('Plain', 9);
        final out = (await withRated([...rows(), row('No Label', rating: '')])).map((s) => s.item.id);
        expect(out, containsAll(['Grown Up', 'No Label', 'Pebble Picnic']));
        expect(out, isNot(contains('Plain')), reason: 'U, but placed at 9: past five plus two');
      });

      test("an unrated title placed on its sheet is still hidden by the child's BlockUnratedItems", () async {
        await choices.placeTitle('No Label', 3);
        final blocked = mia(cap: null, birthYear: 2020, blockUnrated: const ['Movie']);
        expect((await withRated([row('No Label', rating: '')], kid: blocked)).map((s) => s.item.id), isEmpty);
        expect((await withRated([row('No Label', rating: '')])).map((s) => s.item.id), [
          'No Label',
        ], reason: 'the control: not blocked');
      });

      test("the child's Yes for TP: the household has said what it means", () async {
        await choices.setRatingAnswer('mia-1', 'TP', RatingAnswer.yes);
        expect((await withRated(rows())).map((s) => s.item.id), containsAll(['Pebble Picnic', 'Grown Up']));
      });
    });

    test('up to two years above the age, with the age it is rated for, after the others; never past that', () async {
      final out = await withRated([
        row('Five', rating: '5'),
        row('Six', rating: '6'),
        row('Seven', rating: '7'),
        row('Eight', rating: '8'),
      ]);
      expect(out.first.item.id, 'Five', reason: 'within the age comes first');
      expect(out.skip(1).map((s) => (s.item.id, s.reason, s.ratedAge)).toSet(), {
        ('Six', SuggestionReason.aboveAge, 6),
        ('Seven', SuggestionReason.aboveAge, 7),
      });
      expect(out.map((s) => s.item.id), isNot(contains('Eight')));
    });

    test('never above the cap, even within two years', () async {
      final out = await withRated([
        row('Six', rating: '6'),
        row('Seven', rating: '7'),
      ], kid: mia(cap: 6, birthYear: 2020));
      expect(out.map((s) => s.item.id), ['Six']);
    });

    test('with a cap and a birth year, a title past age+2 is no longer suggested, though the cap allows it', () async {
      final out = await withRated([
        row('All Ages', rating: 'G'),
        row('Ten', rating: 'PG'),
      ], kid: mia(cap: 17, birthYear: 2020));
      expect(out.map((s) => s.item.id), ['All Ages']);
    });

    test('unrated titles with a children\'s genre: at most two, the newest, last', () async {
      final out = await withRated([
        row('Rated', rating: 'G'),
        row('Family Old', rating: '', genres: ['Family'], created: '2019-01-01T00:00:00Z'),
        row('Family Mid', rating: '', genres: ['Familial'], created: '2020-01-01T00:00:00Z'),
        row('Kids New', rating: '', genres: ['Kids'], created: '2021-01-01T00:00:00Z'),
        row('Plain', rating: ''),
      ]);
      expect(out.map((s) => (s.item.id, s.reason)), [
        ('Rated', SuggestionReason.withinAge),
        ('Kids New', SuggestionReason.noRating),
        ('Family Mid', SuggestionReason.noRating),
      ]);
    });

    test(
      'an unrated title is left out like any other: set aside, already the child\'s, or shown since Kids opened',
      () async {
        await choices.putNotNow('mia-1', 'Set Aside', now: now);
        server.onQuery(
          '/Items',
          (q) => q['minCommunityRating'] != null,
          json: {
            'Items': [
              row('Set Aside', rating: '', genres: ['Family']),
              row('Already Hers', rating: '', genres: ['Family'], tags: ['Mia']),
              row('Shown Before', rating: '', genres: ['Family']),
              row('Still Offered', rating: '', genres: ['Family']),
            ],
          },
        );
        final out = await repo.batchFor(
          kid: mia(cap: null, birthYear: 2020),
          kinds: SuggestionKinds.films,
          collections: pebbleSet(),
          ladder: ladder,
          skip: {'Shown Before'},
        );
        expect(out.map((s) => s.item.id), ['Still Offered']);
      },
    );

    test('Animation alone is not a children\'s signal', () async {
      final out = await withRated([
        row('Grown-up Cartoon', rating: '', genres: ['Animation']),
      ]);
      expect(out, isEmpty);
    });

    test('a library whose name says it is for children is a signal', () async {
      server.onQuery(
        '/UserViews',
        (_) => true,
        json: {
          'Items': [
            {'Id': 'lib-films', 'Name': 'Films enfants', 'CollectionType': 'movies'},
          ],
        },
      );
      final out = await withRated([row('No Genre', rating: '')]);
      expect(out.map((s) => (s.item.id, s.reason)), [('No Genre', SuggestionReason.noRating)]);
    });

    test('not of a kind the child\'s policy hides when unrated', () async {
      final blocked = KidSummary(
        user: const JellyfinUser(
          id: 'mia-1',
          name: 'Mia',
          policy: UserPolicy(
            isAdministrator: false,
            isDisabled: false,
            allowedTags: ['Mia'],
            blockUnratedItems: ['Movie'],
          ),
        ),
        birthYear: 2020,
      );
      final out = await withRated([
        row('Family Film', rating: '', genres: ['Family']),
      ], kid: blocked);
      expect(out, isEmpty);
    });
  });

  group("the household's ratings and the child's line (rating table §2)", () {
    // Born 2020: five on the test's date. No cap unless a test sets one.
    Future<List<Suggestion>> withRated(List<Map<String, dynamic>> rows, {KidSummary? kid}) {
      server.onQuery('/Items', (q) => q['minCommunityRating'] != null, json: {'Items': rows});
      return repo.batchFor(
        kid: kid ?? mia(cap: null, birthYear: 2020),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
      );
    }

    test('a placed rating reads as placed: an unplaced one comes in, and the table is overridden', () async {
      await choices.placeRating(' nr ', 4);
      await choices.placeRating('-12', 5);
      final out = await withRated([
        row('Unrated Elsewhere', rating: 'NR'),
        row('Twelve', rating: '-12'),
        row('AA', rating: 'AA'),
      ]);
      expect(out.map((s) => (s.item.id, s.reason == SuggestionReason.aboveAge)).toSet(), {
        ('Unrated Elsewhere', false),
        ('Twelve', false),
      });
      expect(out.map((s) => s.item.id), isNot(contains('AA')), reason: 'still unplaced: left out');
    });

    test("the parent's line replaces the age from the birth year", () async {
      // Five by the birth year; the parent's line is 3.
      await choices.setLine('mia-1', 3);
      final out = await withRated([row('Three', rating: '3'), row('Five', rating: '5'), row('Six', rating: '6')]);
      expect(out.map((s) => (s.item.id, s.reason == SuggestionReason.aboveAge)).toList(), [
        ('Three', false),
        ('Five', true),
      ]);
    });

    test('a line with no birth year and no cap is enough to suggest; neither, nothing', () async {
      expect(await withRated([row('Four', rating: '4')], kid: mia(cap: null)), isEmpty);
      await choices.setLine('mia-1', 6);
      expect((await withRated([row('Four', rating: '4')], kid: mia(cap: null))).map((s) => s.item.id), ['Four']);
    });

    test('No is never suggested; Yes is within the line; A bit young is in the band above, with its age', () async {
      await choices.setRatingAnswer('mia-1', 'TP', RatingAnswer.no);
      await choices.setRatingAnswer('mia-1', '-12', RatingAnswer.yes);
      await choices.setRatingAnswer('mia-1', '-16', RatingAnswer.bitYoung);
      await choices.setRatingAnswer('mia-1', 'AA', RatingAnswer.bitYoung);
      final out = await withRated([
        row('All Ages', rating: 'TP'),
        row('Twelve', rating: '-12'),
        row('Sixteen', rating: '-16'),
        row('Unplaced', rating: 'AA'),
      ]);
      expect(out.map((s) => (s.item.id, s.reason == SuggestionReason.aboveAge, s.ratedAge)).toSet(), {
        ('Twelve', false, null),
        ('Sixteen', true, 16),
        ('Unplaced', true, 6),
      });
    });

    test('an answer never lifts a title above the cap', () async {
      await choices.setRatingAnswer('mia-1', '-12', RatingAnswer.yes);
      await choices.setRatingAnswer('mia-1', '-16', RatingAnswer.bitYoung);
      final out = await withRated([
        row('Twelve', rating: '-12'),
        row('Sixteen', rating: '-16'),
      ], kid: mia(cap: 10, birthYear: 2020));
      expect(out, isEmpty);
    });

    test('answers are per child', () async {
      await choices.setRatingAnswer('someone-else', 'U', RatingAnswer.no);
      expect((await withRated([row('All Ages', rating: 'U')])).map((s) => s.item.id), ['All Ages']);
    });
  });

  group('deeper: Suggest more and Show suggestions page on', () {
    // A mostly shared library: 1,000 films, newest first, all already Mia's
    // except six, far down. The genre and rated queries come back short (the
    // set-up), so only the newest-first query has more to read.
    const free = {'f150', 'f260', 'f270', 'f380', 'f390', 'f720'};
    setUp(() {
      server.onQuery(
        '/Items',
        (q) => q['userId'] == 'admin-1' && q['genres'] == null && q['minCommunityRating'] == null,
        json: null,
      );
      // Past the end, the server answers an empty window.
      server.onQuery(
        '/Items',
        (q) =>
            q['userId'] == 'admin-1' &&
            q['genres'] == null &&
            q['minCommunityRating'] == null &&
            ((q['StartIndex'] ?? 0) as int) >= 1000,
        json: {'Items': <dynamic>[]},
      );
      for (var w = 0; w < 10; w++) {
        server.onQuery(
          '/Items',
          (q) =>
              q['userId'] == 'admin-1' &&
              q['genres'] == null &&
              q['minCommunityRating'] == null &&
              (q['StartIndex'] ?? 0) == w * 100,
          json: {
            'Items': [
              for (var i = w * 100; i < w * 100 + 100; i++)
                row('f$i', tags: free.contains('f$i') ? const [] : const ['Mia'], created: '2020-01-01T00:00:00Z'),
            ],
          },
        );
      }
    });

    List<Object?> starts() => [
      for (final r in server.requests)
        if (r.path == '/Items' &&
            r.queryParameters['userId'] == 'admin-1' &&
            r.queryParameters['genres'] == null &&
            r.queryParameters['minCommunityRating'] == null)
          r.queryParameters['StartIndex'],
    ];

    test('Kids opening reads one window of 100 per query, never deeper', () async {
      final d = SuggestionDepth();
      final out = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
      );
      expect(out.map((s) => s.item.id), [
        'High Comedy',
        'Kite Day',
      ], reason: 'the first 100 newest are all Mia\'s already; within their age before same genre');
      expect(starts(), [null], reason: 'one window, from the top');
      final limits = {
        for (final r in server.requests)
          if (r.queryParameters['userId'] == 'admin-1') r.queryParameters['Limit'],
      };
      expect(limits, {100});
      expect(d.extraWindows, 0);
    });

    test('a press reads on from where it stopped, stops once five are found, or at the end of the library', () async {
      final d = SuggestionDepth();
      Future<List<String>> press(Set<String> skip, {bool deeper = true}) async => [
        for (final s in await repo.batchFor(
          kid: mia(),
          kinds: SuggestionKinds.films,
          collections: pebbleSet(),
          ladder: ladder,
          depth: d,
          skip: skip,
          deeper: deeper,
        ))
          s.item.id,
      ];
      final shown = <String>{...await press(const {}, deeper: false)};
      // Suggest more: windows 2, 3, 4 hold five free titles; it stops there.
      final second = await press(shown);
      expect(second, ['f150', 'f260', 'f270', 'f380', 'f390']);
      expect(starts(), [null, 100, 200, 300]);
      shown.addAll(second);
      // Again: 400, 500 and 600 hold nothing, 700 holds the last one, and it
      // reads on to the end of the library (the empty window at 1,000).
      expect(await press(shown), ['f720']);
      expect(starts(), [null, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1000]);
      shown.add('f720');
      // Show suggestions: every query is at its end, so nothing more is asked.
      expect(await press(shown), isEmpty);
      expect(starts(), hasLength(11));
    });

    test('one press pages on until five are found, however deep they are', () async {
      // The free titles spread out: only f150 within three windows of the
      // first. A press that stopped after three would give one title, then
      // the next press the rest.
      const spread = {'f150', 'f450', 'f550', 'f650', 'f750'};
      for (var w = 0; w < 10; w++) {
        server.onQuery(
          '/Items',
          (q) =>
              q['userId'] == 'admin-1' &&
              q['genres'] == null &&
              q['minCommunityRating'] == null &&
              (q['StartIndex'] ?? 0) == w * 100,
          json: {
            'Items': [
              for (var i = w * 100; i < w * 100 + 100; i++)
                row('f$i', tags: spread.contains('f$i') ? const [] : const ['Mia']),
            ],
          },
        );
      }
      final d = SuggestionDepth();
      final first = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
      );
      final out = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: {for (final s in first) s.item.id},
        deeper: true,
      );
      expect(out.map((s) => s.item.id), ['f150', 'f450', 'f550', 'f650', 'f750']);
      expect(starts(), [
        null,
        100,
        200,
        300,
        400,
        500,
        600,
        700,
      ], reason: 'it stops at the window that filled the batch');
    });

    test('a press stopped when the card goes asks no more windows, and the next press goes on from there', () async {
      const spread = {'f150', 'f450', 'f550', 'f650', 'f750'};
      for (var w = 0; w < 10; w++) {
        server.onQuery(
          '/Items',
          (q) =>
              q['userId'] == 'admin-1' &&
              q['genres'] == null &&
              q['minCommunityRating'] == null &&
              (q['StartIndex'] ?? 0) == w * 100,
          json: {
            'Items': [
              for (var i = w * 100; i < w * 100 + 100; i++)
                row('f$i', tags: spread.contains('f$i') ? const [] : const ['Mia']),
            ],
          },
        );
      }
      final d = SuggestionDepth();
      final first = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
      );
      final skip = {for (final s in first) s.item.id};
      // The card goes once the window at 100 has come back.
      await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: skip,
        deeper: true,
        cancelled: () => starts().length >= 2,
      );
      expect(starts(), [null, 100], reason: 'nothing asked after the card went');
      final next = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: skip,
        deeper: true,
      );
      expect(next.map((s) => s.item.id), ['f150', 'f450', 'f550', 'f650', 'f750']);
      expect(starts(), [
        null,
        100,
        200,
        300,
        400,
        500,
        600,
        700,
      ], reason: 'on from 200, the window at 100 not asked again');
    });

    test('a server that ignores StartIndex ends the paging: a window with nothing new is the end', () async {
      // Every window is the first one again, full, and all Mia's.
      server.onQuery(
        '/Items',
        (q) => q['userId'] == 'admin-1' && q['genres'] == null && q['minCommunityRating'] == null,
        json: {
          'Items': [
            for (var i = 0; i < 100; i++) row('f$i', tags: const ['Mia']),
          ],
        },
      );
      final d = SuggestionDepth();
      await repo.batchFor(kid: mia(), kinds: SuggestionKinds.films, collections: pebbleSet(), ladder: ladder, depth: d);
      final out = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: {'Kite Day', 'High Comedy'},
        deeper: true,
      );
      expect(out, isEmpty);
      expect(starts(), [null, 100], reason: 'the repeated window ends it');
    });

    test('a new depth (the refresh) starts again from the top, and skipped titles come back', () async {
      final d = SuggestionDepth();
      await repo.batchFor(kid: mia(), kinds: SuggestionKinds.films, collections: pebbleSet(), ladder: ladder, depth: d);
      await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: {'Kite Day'},
        deeper: true,
      );
      server.requests.clear();
      final fresh = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: SuggestionDepth(),
      );
      expect(fresh.map((s) => s.item.id), contains('Kite Day'));
      expect(starts(), [null]);
    });

    test('within a round, it stops at the window that fills the batch: the next query is not asked', () async {
      // The genre query has a full first window, all Mia's, then five of
      // hers to find; it's read first in each round.
      for (var w = 0; w < 2; w++) {
        server.onQuery(
          '/Items',
          (q) => q['genres'] == 'Animation' && (q['StartIndex'] ?? 0) == w * 100,
          json: {
            'Items': [
              for (var i = 0; i < 100; i++)
                row('a${w * 100 + i}', genres: const ['Animation'], tags: w == 1 && i < 5 ? const [] : const ['Mia']),
            ],
          },
        );
      }
      final d = SuggestionDepth();
      await repo.batchFor(kid: mia(), kinds: SuggestionKinds.films, collections: pebbleSet(), ladder: ladder, depth: d);
      final out = await repo.batchFor(
        kid: mia(),
        kinds: SuggestionKinds.films,
        collections: pebbleSet(),
        ladder: ladder,
        depth: d,
        skip: {'High Comedy'},
        deeper: true,
      );
      expect(out, hasLength(5));
      expect(out.every((s) => s.item.id.startsWith('a1')), isTrue);
      expect(starts(), [null], reason: 'the newest-first query never read past its first window');
      expect(d.extraWindows, 1);
    });
  });
}
