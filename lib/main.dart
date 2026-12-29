// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show SystemNavigator, rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_info.dart';
import 'l10n/app_delegates.dart';
import 'l10n/gen/app_localizations.dart';
import 'logging.dart';
import 'providers/app_providers.dart';
import 'providers/settings_providers.dart';
import 'providers/unlock_providers.dart';
import 'repositories/device_identity.dart';
import 'repositories/token_store.dart';
import 'screens/app_root.dart';
import 'theme.dart';
import 'widgets/unlock_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Quieter in release: Garfin holds a Jellyfin admin token, and the less that
  // reaches a device log the smaller the surface. `redactSecrets` scrubs what
  // does get through either way.
  configureLogging(level: kReleaseMode ? Level.WARNING : Level.INFO);

  registerPlatformLicences();

  // Before anything reads the store, as the plugin asks: reports whether the
  // token survived a major upgrade of `flutter_secure_storage`. The same const
  // instance `secureStorageProvider` builds, so the same default options.
  await logSecureStorageUpgradeStatus(const FlutterSecureStorage(), log);

  // Both need async setup before the first frame, so they are resolved here and
  // injected. See the note on `sharedPreferencesProvider` for why those
  // providers throw rather than building an instance of their own.
  final prefs = await SharedPreferences.getInstance();
  final identity = await DeviceIdentity.load(prefs);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        deviceIdentityProvider.overrideWithValue(identity),
      ],
      child: const GarfinApp(),
    ),
  );
}

/// Adds the licences of dependencies Flutter cannot discover for itself.
///
/// `LicenseRegistry` is populated from Dart package licences and the engine's
/// vendored `NOTICES`. FreeDroidWarn is an Android library resolved by Gradle,
/// so it is linked into the APK while being invisible to every one of those
/// sources — without this the licence page would list twelve packages and ship
/// thirteen. That is an attribution licence going unattributed, and it would also
/// make the claim in `licences_screen.dart` about the full page being
/// "generated from what is actually linked" untrue.
///
/// Read from the shipped asset rather than a string constant, so the licence
/// travels as a file that can be diffed against upstream's rather than as a
/// blob pasted into source. `test/platform_licence_test.dart` checks the asset
/// is declared, because an undeclared one throws at load time and the entry
/// then silently never appears.
///
/// **Top-level, and called from `main`, so that a test can call it too.** A
/// registration reachable only from `main` cannot be exercised, and one that is
/// never exercised is indistinguishable from one that was deleted.
///
/// Lazy: the callback body runs only if something drains the registry, so an
/// app whose licence page is never opened pays nothing for this.
void registerPlatformLicences() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      platformDependencies,
      await rootBundle.loadString('assets/licences/Apache-2.0.txt'),
    );
  });
}

class GarfinApp extends ConsumerStatefulWidget {
  const GarfinApp({super.key});

  @override
  ConsumerState<GarfinApp> createState() => _GarfinAppState();
}

class _GarfinAppState extends ConsumerState<GarfinApp> with WidgetsBindingObserver {
  /// Back while the lock screen is up leaves the app.
  ///
  /// Here and not in the gate, because observers are asked in the order they
  /// registered: `MaterialApp` registers before anything inside it, and would
  /// close whatever page is behind the lock.
  @override
  Future<bool> didPopRoute() async {
    if (!ref.read(gateClosedProvider)) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // **The window starts secure and is relaxed here, not the other way
    // round.** `MainActivity` sets `FLAG_SECURE` at creation because the safe
    // state is the one that should hold while the preference is still being
    // read; this pushes the stored answer once the store is available. A
    // parent who has never touched the setting therefore never has an
    // unprotected frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(windowSecurityProvider).setScreenshotsAllowed(allowed: ref.read(settingsProvider).allowScreenshots),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        // Material You where the platform offers it (Android 12+), the brand
        // seed below it — and the brand seed whenever Settings says so, which
        // is the only way to get Garfin's own purple on a phone that has
        // dynamic colour.
        final light = (settings.dynamicColour ? lightDynamic : null) ?? ColorScheme.fromSeed(seedColor: seedColor);
        final dark =
            (settings.dynamicColour ? darkDynamic : null) ??
            ColorScheme.fromSeed(seedColor: seedColor, brightness: Brightness.dark);

        return MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: garfinTheme(light),
          darkTheme: garfinTheme(dark),
          // Dark-first: the app is used in the evening, on a sofa. Settings
          // can move it, and the stored default is dark rather than system.
          themeMode: settings.themeMode,
          // Ground rule 9's gate. Over the navigator, so it covers every page,
          // sheet and dialog, and only once there is a session: before
          // sign-in there is no token, no server address and no children, and
          // it would demand biometrics from someone who had not yet typed a
          // server address.
          builder: unlockGateBuilder,
          home: const AppRoot(),
        );
      },
    );
  }
}
