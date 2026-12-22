// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';

import 'support/fake_jellyfin_server.dart';

/// Every rating in the library with its count, for the household's table: one
/// pass, a thousand titles a page, `OfficialRating` alone.
void main() {
  late FakeJellyfinServer server;
  late JellyfinApi api;

  Map<String, dynamic> item(int n, String? rating) => <String, dynamic>{
    'Id': 'i$n',
    'Name': 'Title $n',
    'Type': 'Movie',
    'OfficialRating': ?rating,
  };

  setUp(() {
    server = FakeJellyfinServer();
    api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: server,
    ).create(baseUrl: 'http://host:8096', readToken: () => 'token');
  });

  test('counts each rating, trimmed, and the unrated, over every page', () async {
    final first = [for (var n = 0; n < JellyfinApi.ratingCountsPage; n++) item(n, n.isEven ? 'TP' : ' -12 ')];
    server
      ..onQuery(
        '/Items',
        (q) => q['StartIndex'] == 0,
        json: <String, dynamic>{'Items': first, 'TotalRecordCount': 1003},
      )
      ..onQuery(
        '/Items',
        (q) => q['StartIndex'] == JellyfinApi.ratingCountsPage,
        json: <String, dynamic>{
          'Items': [item(1000, 'NR'), item(1001, null), item(1002, '  ')],
          'TotalRecordCount': 1003,
        },
      );
    final counts = await api.ratingCounts(userId: 'admin-1');
    expect(counts.rated, {'TP': 500, '-12': 500, 'NR': 1});
    expect(counts.unrated, 2);
    final asked = server.requests.where((r) => r.path == '/Items').map((r) => r.queryParameters).toList();
    expect(asked, hasLength(2));
    expect(asked.first, containsPair('Fields', 'OfficialRating'));
    expect(asked.first, containsPair('IncludeItemTypes', 'Movie,Series'));
    expect(asked.first, containsPair('Limit', 1000));
    expect(asked.first, containsPair('EnableImages', false));
    expect(asked.first, containsPair('Recursive', true));
  });

  test('a server that ignores StartIndex ends at an empty page, not never', () async {
    var calls = 0;
    server.onQuery(
      '/Items',
      (q) {
        calls++;
        return q['StartIndex'] == 0;
      },
      json: <String, dynamic>{
        'Items': [item(0, 'TP')],
        'TotalRecordCount': 5,
      },
    );
    server.fallback(json: <String, dynamic>{'Items': <Object>[], 'TotalRecordCount': 5});
    final counts = await api.ratingCounts(userId: 'admin-1');
    expect(counts.rated, {'TP': 1});
    expect(counts.unrated, 0);
    expect(calls, 2);
  });
}
