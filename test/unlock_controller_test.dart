// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/unlock_providers.dart';
import 'package:garfin/repositories/device_unlock.dart';
import 'package:garfin/repositories/unlock_settings_store.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_device_unlock.dart';

/// Ground rule 9's timing, tested against a clock the test owns.
///
/// The case that matters is **resume after idle**, not cold start: a phone that
/// gets handed to a child is almost always resumed, and `SECURITY.md` names
/// that as the path needing verification.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeDeviceUnlock device;
  late SharedPreferences prefs;
  late DateTime now;

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    prefs = await SharedPreferences.getInstance();
    device = FakeDeviceUnlock();
    now = DateTime(2026, 8, 3, 20, 0);

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceUnlockProvider.overrideWithValue(device),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('cold start', () {
    test('starts locked when the gate is on, which is the default', () async {
      final container = await containerWith(<String, Object>{});

      expect(container.read(lockControllerProvider).phase, LockPhase.locked);
    });

    test('starts open when the gate has been switched off', () async {
      final container = await containerWith(<String, Object>{'unlock_required': false});

      expect(container.read(lockControllerProvider).isOpen, isTrue);
    });

    test('a successful unlock opens the gate', () async {
      final container = await containerWith(<String, Object>{});
      device.outcome = UnlockOutcome.unlocked;

      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');

      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
      expect(device.lastReason, 'Unlock Garfin');
    });

    test('a failed unlock leaves the gate up and keeps the reason', () async {
      final container = await containerWith(<String, Object>{});
      device.outcome = UnlockOutcome.temporarilyLockedOut;

      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');

      final state = container.read(lockControllerProvider);
      expect(state.phase, LockPhase.locked);
      expect(state.lastFailure, UnlockOutcome.temporarilyLockedOut);
      // One prompt, not a retry loop: re-prompting automatically is how a user
      // gets locked out of their own phone by a rate limiter.
      expect(device.prompts, 1);
    });
  });

  group('the platform channel failing must not become a lock-out', () {
    test('a throw from the capability check leaves the gate usable', () async {
      final container = await containerWith(<String, Object>{});
      // What pigeon raises when the channel is unavailable. It is not a
      // `LocalAuthException`, which is why the old catch clause never fired.
      device.throwOnCanBeEnforced = PlatformException(
        code: 'channel-error',
        message: 'Unable to establish connection on channel.',
      );

      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');

      final state = container.read(lockControllerProvider);
      // Not stuck in `unlocking` — that phase disables the Unlock button, so
      // the user would be left on a lock screen with no working control, no
      // message, and the same result on every relaunch.
      expect(state.phase, LockPhase.locked);
      expect(state.lastFailure, UnlockOutcome.error);
    });

    test('an error is not mistaken for "this phone has no credential"', () async {
      final container = await containerWith(<String, Object>{});
      final controller = container.read(lockControllerProvider.notifier);
      device.throwOnCanBeEnforced = PlatformException(code: 'channel-error');

      await controller.unlock(reason: 'Unlock Garfin');
      expect(container.read(lockControllerProvider).phase, LockPhase.locked);

      // The channel recovers. A phone that does have a PIN must still be asked
      // — the error must not have set the acknowledged-cannot-enforce flag and
      // waved it through for the rest of the session.
      device.throwOnCanBeEnforced = null;
      await controller.unlock(reason: 'Unlock Garfin');

      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
      expect(device.prompts, 1, reason: 'the retry actually prompted');
    });

    test('a throw from the prompt itself is an error, not a refusal', () async {
      final container = await containerWith(<String, Object>{});
      device.throwOnAuthenticate = PlatformException(code: 'channel-error');

      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');

      final state = container.read(lockControllerProvider);
      expect(state.phase, LockPhase.locked);
      expect(state.lastFailure, UnlockOutcome.error);
    });
  });

  group('a phone with no credential set', () {
    test('is not locked out — it is told, and let through', () async {
      final container = await containerWith(<String, Object>{});
      device.enforceable = false;

      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');

      final state = container.read(lockControllerProvider);
      expect(state.phase, LockPhase.cannotEnforce);
      // The gate stays up until the notice has been acknowledged — a notice
      // nobody has to look at is a notice nobody reads.
      expect(state.isOpen, isFalse);
      // But it is one tap, not a dead end: a lock Garfin cannot enforce must
      // not become a lock-out.
      container.read(lockControllerProvider.notifier).acknowledgeCannotEnforce();
      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);

      // No point showing a prompt the device cannot answer.
      expect(device.prompts, 0);
    });

    test('stops repeating itself once the notice has been read', () async {
      final container = await containerWith(<String, Object>{});
      final controller = container.read(lockControllerProvider.notifier);
      device.enforceable = false;

      await controller.unlock(reason: 'Unlock Garfin');
      controller.acknowledgeCannotEnforce();

      // Backgrounded long enough to relock, then back.
      controller.noteBackgrounded();
      now = now.add(const Duration(hours: 1));
      controller.noteResumed();
      await controller.unlock(reason: 'Unlock Garfin');

      // Straight through. The phone still has no credential and the user
      // cannot fix that from here, so saying it again on every resume would be
      // nagging.
      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
    });
  });

  group('resume after idle — the case that actually matters', () {
    Future<ProviderContainer> unlocked([Map<String, Object>? stored]) async {
      final container = await containerWith(stored ?? <String, Object>{});
      await container.read(lockControllerProvider.notifier).unlock(reason: 'Unlock Garfin');
      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
      return container;
    }

    test('locks again after longer than the timeout', () async {
      final container = await unlocked();
      final controller = container.read(lockControllerProvider.notifier);

      controller.noteBackgrounded();
      // Default is two minutes. This is the phone being handed over and coming
      // back later.
      now = now.add(const Duration(minutes: 3));
      controller.noteResumed();

      expect(container.read(lockControllerProvider).phase, LockPhase.locked);
    });

    test('does not lock for a glance at a message', () async {
      final container = await unlocked();
      final controller = container.read(lockControllerProvider.notifier);

      controller.noteBackgrounded();
      now = now.add(const Duration(seconds: 20));
      controller.noteResumed();

      // Long enough not to nag while a parent is picking something. Two
      // minutes is the default for exactly this.
      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
    });

    test('locks exactly at the timeout, not a second later', () async {
      final container = await unlocked();
      final controller = container.read(lockControllerProvider.notifier);

      controller.noteBackgrounded();
      now = now.add(UnlockSettingsStore.defaultIdleTimeout);
      controller.noteResumed();

      expect(container.read(lockControllerProvider).phase, LockPhase.locked);
    });

    test('a zero timeout means every time', () async {
      final container = await unlocked(<String, Object>{'unlock_idle_timeout_seconds': 0});
      final controller = container.read(lockControllerProvider.notifier);

      controller.noteBackgrounded();
      controller.noteResumed();

      expect(container.read(lockControllerProvider).phase, LockPhase.locked);
    });

    test('a resume with no backgrounding before it changes nothing', () async {
      // The system unlock prompt makes the app *inactive*, not paused, and the
      // gate ignores inactive. If that ever changed, the prompt meant to end
      // the lock would be what re-armed it — so this asserts the resume alone
      // is inert.
      final container = await unlocked();

      container.read(lockControllerProvider.notifier).noteResumed();

      expect(container.read(lockControllerProvider).phase, LockPhase.unlocked);
    });

    test('does not lock when the gate has been switched off', () async {
      final container = await unlocked(<String, Object>{'unlock_required': false});
      final controller = container.read(lockControllerProvider.notifier);

      controller.noteBackgrounded();
      now = now.add(const Duration(hours: 2));
      controller.noteResumed();

      expect(container.read(lockControllerProvider).isOpen, isTrue);
    });
  });

  group('settings', () {
    test('two minutes is the default', () async {
      final container = await containerWith(<String, Object>{});

      expect(container.read(unlockSettingsStoreProvider).idleTimeout, const Duration(minutes: 2));
      expect(container.read(unlockSettingsStoreProvider).required, isTrue);
    });

    test('a stored timeout is used, and a nonsense one is not', () async {
      var container = await containerWith(<String, Object>{'unlock_idle_timeout_seconds': 300});
      expect(container.read(unlockSettingsStoreProvider).idleTimeout, const Duration(minutes: 5));

      container = await containerWith(<String, Object>{'unlock_idle_timeout_seconds': -1});
      expect(container.read(unlockSettingsStoreProvider).idleTimeout, UnlockSettingsStore.defaultIdleTimeout);
    });

    test('switching the gate off takes the gate down', () async {
      final container = await containerWith(<String, Object>{});
      expect(container.read(lockControllerProvider).phase, LockPhase.locked);

      await container.read(lockControllerProvider.notifier).setRequired(false);

      expect(container.read(lockControllerProvider).isOpen, isTrue);
    });
  });

  group('switching the gate off from Settings', () {
    for (final (outcome, required) in [(UnlockOutcome.cancelled, true), (UnlockOutcome.unlocked, false)]) {
      test('the prompt backgrounding the app does not lock it: ${outcome.name}', () async {
        final container = await containerWith(<String, Object>{});
        final controller = container.read(lockControllerProvider.notifier);
        await controller.unlock(reason: 'Unlock Garfin');
        await controller.setIdleTimeout(Duration.zero);

        device.autoAnswer = false;
        final done = controller.turnOff(reason: 'Unlock Garfin');
        await Future<void>.delayed(Duration.zero);
        controller.noteBackgrounded();
        now = now.add(const Duration(seconds: 5));
        controller.noteResumed();
        device.answer(outcome);
        await done;

        expect(container.read(lockControllerProvider).isOpen, isTrue);
        expect(controller.isRequired, required);

        // Leaving afterwards still counts.
        controller.noteBackgrounded();
        controller.noteResumed();
        expect(container.read(lockControllerProvider).isOpen, !required);
      });
    }

    for (final (idle, away, locks) in [
      (Duration.zero, const Duration(seconds: 59), false),
      (Duration.zero, const Duration(minutes: 1), true),
      (const Duration(minutes: 2), const Duration(seconds: 119), false),
      (const Duration(minutes: 2), const Duration(hours: 3), true),
    ]) {
      for (final answeredFirst in [false, true]) {
        test('away ${away.inSeconds}s with the prompt up, limit ${idle.inSeconds}s, then cancelled'
            '${answeredFirst ? ' before coming back' : ''}: ${locks ? 'locked' : 'open'}', () async {
          final container = await containerWith(<String, Object>{});
          final controller = container.read(lockControllerProvider.notifier);
          await controller.unlock(reason: 'Unlock Garfin');
          await controller.setIdleTimeout(idle);

          device.autoAnswer = false;
          final done = controller.turnOff(reason: 'Unlock Garfin');
          await Future<void>.delayed(Duration.zero);
          controller.noteBackgrounded();
          now = now.add(away);
          if (answeredFirst) {
            device.answer(UnlockOutcome.cancelled);
            await done;
            controller.noteResumed();
          } else {
            controller.noteResumed();
            expect(container.read(lockControllerProvider).isOpen, isTrue, reason: 'no second prompt on the first');
            device.answer(UnlockOutcome.cancelled);
            await done;
          }

          expect(container.read(lockControllerProvider).isOpen, !locks);
          expect(controller.isRequired, isTrue);
        });
      }
    }

    test('away for hours with the prompt up, then through it: off, and open', () async {
      final container = await containerWith(<String, Object>{});
      final controller = container.read(lockControllerProvider.notifier);
      await controller.unlock(reason: 'Unlock Garfin');
      device.autoAnswer = false;
      final done = controller.turnOff(reason: 'Unlock Garfin');
      await Future<void>.delayed(Duration.zero);
      controller.noteBackgrounded();
      now = now.add(const Duration(hours: 3));
      controller.noteResumed();
      final phases = <LockPhase>[];
      container.listen(lockControllerProvider, (_, next) => phases.add(next.phase));
      device.answer(UnlockOutcome.unlocked);
      await done;

      expect(phases, isEmpty, reason: 'not locked for a moment either');
      expect(container.read(lockControllerProvider).isOpen, isTrue);
      expect(controller.isRequired, isFalse);
    });
  });

  group('plugin failure codes', () {
    test('no credential set is the one that must not lock anyone out', () {
      expect(LocalDeviceUnlock.mapExceptionCode(LocalAuthExceptionCode.noCredentialsSet), UnlockOutcome.cannotEnforce);
    });

    test('a cancelled prompt is not a failed one', () {
      // Backing out of the dialog should not read as "that didn't match".
      for (final code in [
        LocalAuthExceptionCode.userCanceled,
        LocalAuthExceptionCode.systemCanceled,
        LocalAuthExceptionCode.timeout,
      ]) {
        expect(LocalDeviceUnlock.mapExceptionCode(code), UnlockOutcome.cancelled);
      }
    });

    test('lockouts are told apart, because the way out differs', () {
      // Waiting clears one; only a device credential clears the other.
      expect(
        LocalDeviceUnlock.mapExceptionCode(LocalAuthExceptionCode.temporaryLockout),
        UnlockOutcome.temporarilyLockedOut,
      );
      expect(
        LocalDeviceUnlock.mapExceptionCode(LocalAuthExceptionCode.biometricLockout),
        UnlockOutcome.biometricLockedOut,
      );
    });

    test('every code the plugin can report has an outcome', () {
      // The switch is exhaustive, so this is really a guard against a future
      // plugin version adding a code and this file not noticing.
      for (final code in LocalAuthExceptionCode.values) {
        expect(LocalDeviceUnlock.mapExceptionCode(code), isNotNull);
      }
    });
  });
}
