// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/main.dart';
import 'package:garfin/models/active_session.dart';
import 'package:garfin/models/collection_set.dart';
import 'package:garfin/models/tag_diff.dart';
import 'package:garfin/providers/assign_providers.dart';
import 'package:garfin/providers/collection_providers.dart';
import 'package:garfin/models/auth_session.dart';
import 'package:garfin/models/jellyfin_user.dart';
import 'package:garfin/models/kid_summary.dart';
import 'package:garfin/models/library_item.dart';
import 'package:garfin/models/parental_rating.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/auth_providers.dart';
import 'package:garfin/providers/kids_providers.dart';
import 'package:garfin/providers/library_providers.dart';
import 'package:garfin/providers/session_providers.dart';
import 'package:garfin/providers/unlock_providers.dart';
import 'package:garfin/repositories/device_identity.dart';
import 'package:garfin/repositories/device_unlock.dart';
import 'package:garfin/repositories/jellyfin_api.dart';
import 'package:garfin/screens/collection_screen.dart';
import 'package:garfin/screens/lock_screen.dart';
import 'package:garfin/widgets/assign_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_device_unlock.dart';
import 'support/fake_jellyfin_server.dart';

/// The gate and the app's routes, in the whole app rather than in a stand-in:
/// where the gate sits relative to the navigator is only true of `GarfinApp`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const identity = DeviceIdentity(deviceId: 'device-1', deviceName: 'Test');
  const session = AuthSession(
    serverUrl: 'http://host:8096',
    accessToken: 'token',
    userId: 'admin-1',
    userName: 'Parent',
  );
  const set = LibraryItem(id: 'coll-1', name: 'The Paddington Collection', type: 'BoxSet', tags: [], childCount: 1);
  const film = LibraryItem(id: 'film-1', name: 'Paddington', type: 'Movie', tags: []);

  final emma = KidSummary(
    user: JellyfinUser(
      id: 'kid-emma',
      name: 'Emma',
      policy: const UserPolicy(isAdministrator: false, isDisabled: false, allowedTags: ['kids-emma'], blockedTags: []),
    ),
  );

  late FakeDeviceUnlock device;
  late DateTime now;

  /// What the app told Android about back, and whether it asked to be closed.
  late List<bool> handlesBack;
  late int closed;

  /// Long enough for a route's animation and the fake server's answers. Not
  /// `pumpAndSettle`, which never returns while a progress indicator turns.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<NavigatorState> open(WidgetTester tester) async {
    // The app tells Android who takes back only once it knows it is running.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    device = FakeDeviceUnlock();
    now = DateTime(2026, 8, 3, 20);
    handlesBack = [];
    closed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') handlesBack.add(call.arguments as bool);
      if (call.method == 'SystemNavigator.pop') closed++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final server = FakeJellyfinServer()
      ..fallback(
        json: <String, dynamic>{
          'TotalRecordCount': 1,
          'Items': [
            <String, dynamic>{'Id': 'film-1', 'Name': 'Paddington', 'Type': 'Movie', 'Tags': <String>[]},
          ],
        },
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          deviceIdentityProvider.overrideWithValue(identity),
          jellyfinApiFactoryProvider.overrideWithValue(JellyfinApiFactory(identity: identity, adapter: server)),
          deviceUnlockProvider.overrideWithValue(device),
          clockProvider.overrideWithValue(() => now),
          authControllerProvider.overrideWith(_SignedIn.new),
          kidsOverviewProvider(session).overrideWith(
            (ref) async => KidsOverview(shortlisted: [emma], withoutShortlist: const <UnshortlistedUser>[]),
          ),
          assignRowsProvider(const AssignRequest(session: session, item: film)).overrideWith(
            (ref) async => [
              AssignRow(child: emma.user, label: 'kids-emma', hasLabel: false, visibleCount: 24, libraryTotal: 400),
            ],
          ),
          collectionIndexProvider(session).overrideWith((ref) async => const CollectionIndex.empty()),
          childSessionsProvider(session).overrideWith((ref) async => <ActiveSession>[]),
          parentalRatingLadderProvider(session).overrideWith((ref) async => const ParentalRatingLadder.empty()),
        ],
        child: const GarfinApp(),
      ),
    );
    await settle(tester);
    expect(find.byType(LockScreen), findsNothing, reason: 'control: the gate has opened');
    return tester.state<NavigatorState>(find.byType(Navigator).first);
  }

  /// Away for longer than the idle timeout, and back to a cancelled prompt.
  Future<void> relock(WidgetTester tester) async {
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = now.add(const Duration(minutes: 5));
    device.outcome = UnlockOutcome.cancelled;
    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
  }

  Future<void> unlock(WidgetTester tester) async {
    device.outcome = UnlockOutcome.unlocked;
    await tester.tap(find.text('Unlock'));
    await settle(tester);
    expect(find.byType(LockScreen), findsNothing);
  }

  /// The lock screen is on top and works, and nothing of [behind] can be
  /// touched, though it is still there.
  void expectCovered(Finder behind) {
    expect(find.text('Garfin is locked').hitTestable(), findsOneWidget);
    expect(find.text('Unlock').hitTestable(), findsOneWidget);
    expect(behind, findsWidgets, reason: 'kept, so that unlocking returns to it');
    expect(behind.hitTestable(), findsNothing);
  }

  testWidgets('a collection', (tester) async {
    final navigator = await open(tester);
    unawaited(openCollection(navigator.context, session: session, collection: set));
    await settle(tester);
    final tile = find.descendant(of: find.byType(CollectionScreen), matching: find.text('Paddington'));
    expect(tile.hitTestable(), findsWidgets, reason: 'control: reachable before the lock');

    await relock(tester);
    expectCovered(tile);

    await tester.tap(tile.first, warnIfMissed: false);
    await settle(tester);
    expect(find.byType(AssignView, skipOffstage: false), findsNothing, reason: 'the tap must not open the sheet');

    await unlock(tester);
    expect(tile.hitTestable(), findsWidgets, reason: 'unlocking returns to the same page');
  });

  testWidgets('the assign sheet', (tester) async {
    final navigator = await open(tester);
    unawaited(showAssignSheet(navigator.context, session: session, item: film));
    await settle(tester);
    final row = find.descendant(of: find.byType(AssignView), matching: find.text('Emma'));
    expect(row.hitTestable(), findsWidgets, reason: 'control: reachable before the lock');

    await relock(tester);
    expectCovered(row);
  });

  testWidgets('a dialog, and the keyboard in it', (tester) async {
    final navigator = await open(tester);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    unawaited(
      showDialog<void>(
        context: navigator.context,
        builder: (_) => AlertDialog(
          title: const Text('A message'),
          content: TextField(focusNode: focus, autofocus: true),
        ),
      ),
    );
    await settle(tester);
    expect(focus.hasFocus, isTrue, reason: 'control: the field takes what is typed');

    await relock(tester);
    expectCovered(find.text('A message'));
    expect(focus.hasFocus, isFalse, reason: 'a field nobody can see must not take what is typed');
  });

  testWidgets('a toast stays behind the gate', (tester) async {
    final navigator = await open(tester);
    ScaffoldMessenger.of(navigator.context).showSnackBar(
      SnackBar(
        duration: const Duration(minutes: 1),
        content: const Text('Given'),
        action: SnackBarAction(label: 'Take it back', onPressed: () {}),
      ),
    );
    await settle(tester);
    expect(find.text('Take it back').hitTestable(), findsOneWidget, reason: 'control');

    await relock(tester);
    expectCovered(find.text('Take it back'));
    expect(find.descendant(of: find.byType(LockScreen), matching: find.byType(SnackBar)), findsNothing);
  });

  testWidgets('back leaves the app and closes nothing behind the gate', (tester) async {
    final navigator = await open(tester);
    unawaited(openCollection(navigator.context, session: session, collection: set));
    await settle(tester);
    expect(handlesBack.last, isTrue, reason: 'control: with a page open, back is the app\'s');

    await relock(tester);
    expect(handlesBack.last, isFalse, reason: 'locked, back is the system\'s');

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(closed, 1);
    expect(find.byType(CollectionScreen), findsOneWidget);

    await unlock(tester);
    expect(handlesBack.last, isTrue, reason: 'and the app\'s again');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(closed, 1);
    expect(find.byType(CollectionScreen), findsNothing, reason: 'back closes the page as usual');
  });
}

/// A restored session, whose check on resume has nothing to say.
class _SignedIn extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn(
    session: AuthSession(serverUrl: 'http://host:8096', accessToken: 'token', userId: 'admin-1', userName: 'Parent'),
    verified: true,
  );

  @override
  Future<void> refreshSession() async {}
}
