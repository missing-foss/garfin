// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';

import 'support/fake_jellyfin_server.dart';

/// The two queries behind suggestions per child.
///
/// What the server applies and ignores was measured on 10.11.11 and 12.1.0
/// on 2026-11-15: `excludeTags` and `minDateCreated` are ignored, while
/// `tags=`, `minCommunityRating`, the numeric `maxOfficialRating` and
/// `SortBy=DateCreated` are applied. The tests pin that the query sends only
/// what the server honours, and asks for the fields the caller filters on.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJellyfinServer server;
  late JellyfinApi api;

  setUp(() {
    server = FakeJellyfinServer();
    api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: server,
    ).create(baseUrl: 'http://host:8096');
  });

  group('suggestionCandidates', () {
    Future<Map<String, dynamic>> query({int? cap, List<String> genres = const [], double? minRating}) async {
      server.fallback(json: <String, dynamic>{'Items': <dynamic>[], 'TotalRecordCount': 0});
      await api.suggestionCandidates(
        adminUserId: 'admin-1',
        parentId: 'lib-films',
        itemTypes: const ['Movie'],
        limit: 30,
        maxParentalRating: cap,
        genres: genres,
        minCommunityRating: minRating,
      );
      return server.requests.last.queryParameters;
    }

    test('as the administrator, in one library, newest first, limited', () async {
      final q = await query();
      expect(q['userId'], 'admin-1');
      expect(q['parentId'], 'lib-films');
      expect(q['IncludeItemTypes'], 'Movie');
      expect(q['Limit'], 30);
      expect(q['SortBy'], startsWith('DateCreated'));
      expect(q['SortOrder'], 'Descending');
    });

    test('asks for the fields the caller decides on: Tags, Genres, DateCreated', () async {
      final fields = (await query())['Fields'] as String;
      expect(fields.split(','), containsAll(['Tags', 'Genres', 'DateCreated']));
    });

    test('the cap as a number, genres |-joined, a minimum rating; none of them when unset', () async {
      final q = await query(cap: 10, genres: ['Animation', 'Comedy'], minRating: 7);
      expect(q['maxOfficialRating'], 10);
      expect(q['genres'], 'Animation|Comedy');
      expect(q['minCommunityRating'], 7);
      final bare = await query();
      expect(bare.keys, isNot(contains('maxOfficialRating')));
      expect(bare.keys, isNot(contains('genres')));
      expect(bare.keys, isNot(contains('minCommunityRating')));
    });

    test('never sends a filter the server ignores', () async {
      final q = await query(cap: 10, genres: ['Animation'], minRating: 7);
      for (final ignored in ['excludeTags', 'minDateCreated']) {
        expect(q.keys.map((k) => k.toLowerCase()), isNot(contains(ignored.toLowerCase())));
      }
    });

    test('reads DateCreated, and the tags it filters on', () async {
      server.fallback(
        json: <String, dynamic>{
          'Items': <dynamic>[
            <String, dynamic>{
              'Id': 'f1',
              'Name': 'Kite Day',
              'Type': 'Movie',
              'Tags': <String>['Mia'],
              'Genres': <String>['Animation'],
              'DateCreated': '2026-11-15T12:12:24.5317804Z',
            },
          ],
          'TotalRecordCount': 1,
        },
      );
      final items = await api.suggestionCandidates(
        adminUserId: 'admin-1',
        parentId: 'lib-films',
        itemTypes: const ['Movie'],
        limit: 30,
      );
      expect(items.single.dateCreated, DateTime.utc(2026, 11, 15, 12, 12, 24, 531, 780));
      expect(items.single.tags, ['Mia']);
      expect(items.single.genres, ['Animation']);
    });
  });

  group('watchedOrFavourite', () {
    test("the child's own state, played then favourites, each title once", () async {
      server.onQuery(
        '/Items',
        (q) => q['filters'] == 'IsPlayed',
        json: <String, dynamic>{
          'Items': <dynamic>[
            <String, dynamic>{
              'Id': 'a',
              'Name': 'Paper Boats',
              'Type': 'Movie',
              'Genres': <String>['Animation'],
            },
            <String, dynamic>{'Id': 'b', 'Name': 'Pebble One', 'Type': 'Movie'},
          ],
        },
      );
      server.onQuery(
        '/Items',
        (q) => q['filters'] == 'IsFavorite',
        json: <String, dynamic>{
          'Items': <dynamic>[
            <String, dynamic>{'Id': 'b', 'Name': 'Pebble One', 'Type': 'Movie'},
            <String, dynamic>{'Id': 'c', 'Name': 'Fox Hill', 'Type': 'Series'},
          ],
        },
      );
      final items = await api.watchedOrFavourite(childUserId: 'mia-1', limit: 20);
      expect(items.map((i) => i.id), ['a', 'b', 'c']);
      expect(items.first.genres, ['Animation']);
      expect(server.requests.map((r) => r.queryParameters['userId']).toSet(), {'mia-1'});
      expect(server.requests.map((r) => r.queryParameters['filters']), ['IsPlayed', 'IsFavorite']);
      expect(server.requests.first.queryParameters['SortBy'], 'DatePlayed');
    });
  });
}
