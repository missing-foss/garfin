// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/collection_set.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/collection_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/repositories/suggestions_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// The real `deeperSuggestionsProvider`, between the card and the repository:
/// what the card hands it must reach `batchFor`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );

  final mia = KidSummary(
    user: const JellyfinUser(
      id: 'mia-1',
      name: 'Mia',
      policy: UserPolicy(
        isAdministrator: false,
        isDisabled: false,
        allowedTags: ['Mia'],
        blockedTags: [],
        maxParentalRating: 10,
      ),
    ),
    birthYear: 2016,
  );

  test('the card’s cancelled reaches batchFor, with deeper and what was shown', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final choices = SuggestionChoicesStore(await SharedPreferences.getInstance());
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: FakeJellyfinServer(),
    ).create(baseUrl: session.serverUrl);
    final repo = _RecordingRepository(api: api, adminUserId: session.userId, choices: choices);

    final container = ProviderContainer(
      overrides: [
        suggestionsRepositoryProvider(session).overrideWithValue(repo),
        kidsOverviewProvider(
          session,
        ).overrideWith((ref) async => KidsOverview(shortlisted: [mia], withoutShortlist: const [])),
        collectionIndexProvider(session).overrideWith((ref) async => CollectionIndex(const [])),
        parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder([])),
        suggestionChoicesStoreProvider.overrideWithValue(choices),
      ],
    );
    addTearDown(container.dispose);

    var gone = false;
    await container.read(deeperSuggestionsProvider)(const ChildLibrariesRequest(session: session, childId: 'mia-1'), {
      'Kite Day',
    }, cancelled: () => gone);

    expect(repo.deeper, isTrue);
    expect(repo.skip, {'Kite Day'});
    expect(repo.cancelled, isNotNull, reason: 'the provider passes the card’s check on');
    expect(repo.cancelled!(), isFalse);
    gone = true;
    expect(repo.cancelled!(), isTrue, reason: 'it is the card’s own check, not a copy of its value');
  });
}

class _RecordingRepository extends SuggestionsRepository {
  _RecordingRepository({required super.api, required super.adminUserId, required super.choices});

  bool? deeper;
  Set<String>? skip;
  bool Function()? cancelled;

  @override
  Future<List<Suggestion>> batchFor({
    required KidSummary kid,
    required SuggestionKinds kinds,
    required CollectionIndex collections,
    required ParentalRatingLadder ladder,
    SuggestionDepth? depth,
    Set<String> skip = const {},
    bool deeper = false,
    bool Function()? cancelled,
  }) async {
    this.deeper = deeper;
    this.skip = skip;
    this.cancelled = cancelled;
    return const [];
  }
}
