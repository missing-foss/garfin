// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/l10n/app_delegates.dart';
import 'package:garfin/l10n/gen/app_localizations.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/repositories/suggestion_choices_store.dart';
import 'package:garfin/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_jellyfin_server.dart';

/// The two Settings entries for suggestions, and the list behind the second
/// (mock S1–S3).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );

  JellyfinUser child(String id, String name) => JellyfinUser(
    id: id,
    name: name,
    policy: UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-$id']),
  );

  late SharedPreferences prefs;
  late FakeJellyfinServer server;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    server = FakeJellyfinServer();
    server.fallback(
      json: {
        'Items': [
          {'Id': 'film-1', 'Name': 'Kite Day', 'Type': 'Movie'},
          {'Id': 'film-2', 'Name': 'Fox Hill', 'Type': 'Series'},
        ],
      },
    );
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = JellyfinApiFactory(
      identity: const DeviceIdentity(deviceId: 'd', deviceName: 't'),
      adapter: server,
    ).create(baseUrl: session.serverUrl);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          libraryApiProvider(session).overrideWith((ref) => api),
          kidsRosterProvider(session).overrideWith(
            (ref) async => KidsRoster(
              shortlisted: [
                KidFace(user: child('mia', 'Mia'), avatarUrl: null),
                KidFace(user: child('leo', 'Leo'), avatarUrl: null),
              ],
              withoutShortlist: const [],
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SettingsScreen(session: session)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Not now lasts three months, and a choice is kept (S1, S2)', (tester) async {
    await pump(tester);
    expect(find.text('“Not now” lasts'), findsOneWidget);
    expect(find.text('3 months'), findsOneWidget);

    await tester.tap(find.text('“Not now” lasts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 year').last);
    await tester.pumpAndSettle();
    expect(find.text('1 year'), findsOneWidget);
    expect(SuggestionChoicesStore(prefs).period, NotNowPeriod.oneYear);
  });

  testWidgets('the count says where the titles are kept, none or some (S1)', (tester) async {
    await pump(tester);
    expect(find.text('None yet, kept on this phone'), findsOneWidget);

    final store = SuggestionChoicesStore(prefs);
    await store.putNotFor('mia', 'film-1');
    await store.putNotFor('leo', 'film-2');
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text('2 titles, kept on this phone'), findsOneWidget);
  });

  testWidgets('the list: by child, by name, and Undo puts a title back without giving it (S3)', (tester) async {
    final store = SuggestionChoicesStore(prefs);
    await store.putNotFor('mia', 'film-1');
    await store.putNotFor('mia', 'gone-1');
    await store.putNotFor('leo', 'film-2');
    await pump(tester);

    await tester.tap(find.text('Titles not for a child'));
    await tester.pumpAndSettle();
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('Leo'), findsOneWidget);
    expect(find.text('Kite Day'), findsOneWidget);
    expect(find.text('Fox Hill'), findsOneWidget);
    expect(find.text('No longer on the server'), findsOneWidget);
    expect(find.text("Kept on this phone. Another parent's phone has its own list."), findsOneWidget);
    final asked = server.requests.where((r) => r.queryParameters['ids'] != null).toList();
    expect(asked, isNotEmpty);
    for (final r in asked) {
      expect(r.queryParameters['userId'], 'admin-1', reason: 'names as the administrator sees them');
    }

    await tester.tap(find.descendant(of: find.byKey(const Key('not-for-mia-film-1')), matching: find.text('Undo')));
    await tester.pumpAndSettle();
    expect(find.text('Kite Day'), findsNothing);
    expect(store.notFor('mia'), ['gone-1']);
    expect(server.requests.where((r) => r.method != 'GET'), isEmpty, reason: 'Undo here gives nothing');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 titles, kept on this phone'), findsOneWidget, reason: 'the count follows at once');
  });
}
