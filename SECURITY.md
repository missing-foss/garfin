<!--
SPDX-FileCopyrightText: 2026 missing-foss

SPDX-License-Identifier: GPL-3.0-or-later
-->

# Security

This documents Garfin's privacy posture and its at-rest protection of the Jellyfin
access token.

**Status: partially verified.** Garfin is pre-alpha.
Each claim below states what has actually been checked and what has not. Nothing
here is inherited by analogy from a sibling project — where verification is
outstanding it says so, and it must be completed before the first release.

## Reporting a vulnerability

Preferred: GitHub's **private vulnerability reporting** — "Report a
vulnerability" under this repository's Security tab. Or email
**missing_foss@etik.com** with details and, if possible, a way to reproduce.
Please don't open a public issue for anything exploitable until it's been
addressed.

## No telemetry

Garfin collects nothing, reports nothing, and has no analytics, crash-reporting
or tracking dependency.

**Verified (2026-08-02):** a static audit of the *full transitive* dependency
tree in `pubspec.lock` — 110 packages, not just the direct dependencies in
`pubspec.yaml` — found no analytics, telemetry, crash-reporting or attribution
SDK.

**Verified (2026-08-05), at runtime:** the release APK on an emulator —
Android 16, API 36, `sdk_gphone64_x86_64`.

> **Scope, stated rather than left implied.** That run measured a build
> with no update check in it. The zeros below are still the right expectation
> for every path they covered — install, launch, unlock, sign-in, idle, resume —
> because the check runs on a button press and on no other trigger. What they no
> longer cover is a person opening About and pressing it, which is one request to
> `api.github.com` and is meant to be. Re-measuring is worth doing on the next
> release APK; until then this paragraph says what was measured rather than
> letting an old measurement answer a new question.

Attribution is **per-UID, not per-packet**. A capture of the whole device
cannot separate Garfin's traffic from the system's, and this image talks to
Google constantly; Garfin ran as uid 10216, so network activity is read from
`dumpsys netstats detail` and `/proc/net/{tcp,tcp6,udp,udp6}` filtered to that
uid.

- **Idle, not signed in.** From install through launch, unlock, the sign-in
  screen, two minutes backgrounded and a resume: **zero** netstats entries and
  **zero** sockets for uid 10216. In the same window 23 other UIDs recorded
  traffic, which is what makes that zero evidence rather than a mis-aimed
  query.
- **Signed in.** Against a throwaway Jellyfin 10.11.11 over Quick Connect, 35
  socket samples across 60s and two cold restarts with session restore
  resolved to exactly **one** remote endpoint — the server signed in to — and
  no UDP. This doubles as the positive control for the bullet above: the same
  query goes from zero to non-zero the moment there is a server to talk to.

**What that does not cover:** the test server was addressed by IP over plain
HTTP, so no name resolution happened. A deployment addressed by hostname
resolves through the system resolver under a different uid, which a per-UID
method cannot see. This says Garfin opens no socket to anywhere but its
server; it does not say Garfin never causes a DNS lookup.

Note for contributors: Flutter's *tooling* reports usage analytics to Google by
default. That is the `flutter` command on a developer's machine, not anything
shipped in the APK, and the two must not be conflated. Disable it locally with
`flutter --disable-analytics`.

## What Garfin talks to

**One host by default, and a second only when a finger asks for it.** There is
no Garfin backend, no account system, and no third-party service. Everything the
app does — every item, every policy read, every write — goes to the Jellyfin
server the user signed in to and nowhere else.

**The exception, added deliberately: About → Check for updates.** One
`GET https://api.github.com/repos/missing-foss/garfin/releases?per_page=1`, per
button press. Never on launch, never on a timer, never after an update, never in
the background. The request is anonymous — no token, no cookie, no query
parameter — and carries exactly two headers of Garfin's own: `Accept`, and a
`User-Agent` of `Garfin/<version>`, which GitHub requires and which names the
product rather than the device, the server or the person. GitHub necessarily
learns the requesting IP address, which is the whole cost of the feature and the
reason it is a button rather than a poll.

**It cannot carry the Jellyfin token, and that is asserted rather than
intended.** The Jellyfin `Dio` attaches `Authorization: MediaBrowser … Token="…"`
to everything it sends; reusing that client for this call would post an admin
token to a third party, silently, on a press. `update_providers.dart` builds a
second client with no interceptors, and `test/update_check_test.dart` asserts the
outgoing request carries no `Authorization`, no `X-Emby-Token`, and nothing
anywhere in the URI, headers or body matching `mediabrowser`, `token` or
`jellyfin` — mutation-tested by attaching one and watching the test fail. See
`docs/DECISIONS.md` § The update check.

**That includes the platform's own egress, which is off (2026-08-05).**
This paragraph used to carry a qualification: nothing in `android/` declared
`allowBackup`, so Android's default `allowBackup="true"` applied and
`shared_preferences` — the server URL, the signed-in user's id and name, the
unlock settings, `device_id` — was eligible for **Auto Backup** and
**device-to-device transfer**. Garfin now declares both
`android:allowBackup="false"` and an
`android:dataExtractionRules` file that excludes everything from
`<cloud-backup>` and `<device-transfer>` alike.

**Both are needed, and `allowBackup` alone is the trap.** Android's own
documentation, on apps targeting API 31 or higher: *"On devices from some
device manufacturers, specifying `android:allowBackup="false"` disables
cloud-based backup and restore (such as Google Drive backups) but doesn't
disable device-to-device transfers for the app."* Garfin targets well past 31,
so a build checked on one handset could have been wrong on another. There is a
second trap in the rules format worth knowing before editing it: an **empty**
section means that mode is *fully enabled*, so `<device-transfer />` reads like
a disable and is the opposite of one. Both are commented in
`android/app/src/main/res/xml/data_extraction_rules.xml`.

**Verified on the release artifact**, not on the source: `aapt2 dump xmltree`
against `app-release.apk` shows `allowBackup=false` in the compiled manifest
and `dataExtractionRules` pointing at the rules resource, and dumping that
resource — `aapt2 dump resources` resolves its id, since resource shrinking
renames the file — shows all four `exclude` rules across both sections.
Asserted in `test/android_config_test.dart`, which also fails on an emptied
`<device-transfer>`.

This is a decision about the product, not only about a manifest attribute —
Garfin is for self-hosters, and nothing it stores syncs to anyone's cloud. See
`docs/DECISIONS.md` § Nothing syncs to a cloud account.

**Verified statically (2026-08-04).** The earlier version of this line said the
claim held "trivially, by absence — there is no HTTP call in the codebase yet",
which stopped being true when the client landed.

Every Jellyfin call goes through one place. `JellyfinApiFactory.create` holds
its `baseUrl` — the address the user typed — and every request path is relative
to it.

**Re-grepped, because that change falsified two sentences here.** There
are now **two** `Dio(` constructors in `lib/`
(`grep -rn "Dio(" lib/ --include=*.dart | grep -v l10n/gen`, which also matches
two `fromDio` factories that construct nothing):

- `jellyfin_api.dart` — the user's server, with the token interceptor.
- `update_providers.dart` — GitHub, with no interceptor at all. The separation
  is the point; see above.

And **two** URL literals in `lib/` now name a destination
(`grep -rnE "'https?://" lib/ --include=*.dart | grep -v l10n/gen`):

- `update_repository.dart` — the releases endpoint above.
- `app_info.dart`'s `sourceUrl`, which since it is *opened* rather than only
 displayed, and which the About screen extends into `/issues`, `/releases` and
 `/tree/main/docs`. Opening hands the address to the phone's browser through
 `url_launcher`; Garfin makes no request of its own to it.

The two that name nothing, unchanged:

- `server_settings_store.dart` has two occurrences of `'http://$text'`, which
  prefix a scheme onto what the user entered.
- `lib/l10n/app_en.arb`, `app_fr.arb` and their generated output contain
 `http://jellyfin.local:8096` as the hint text under the address field and as
  ARB placeholder examples. It is shown to the user and never contacted.

`cached_network_image` is a declared dependency and is not yet used by any
screen — zero references.

The scoping matters more than it looks. An earlier draft said "the only URL
literals in `lib/` are two occurrences…", which was written specifically to
avoid overclaiming and still didn't survive its own grep, because the l10n
files were never in it. Claim what is true — nothing names a destination — not
what is merely tidy.

**Verified (2026-08-05), at runtime.** Everything above this line is a reading
of the source, and "no other host is contacted" is a claim about what happens
on the wire, so it needed runtime evidence. Signed in against a throwaway
Jellyfin 10.11.11 over Quick Connect: 35 socket samples for Garfin's uid across
60s and two cold restarts with session restore resolved to exactly **one**
remote endpoint — the server signed in to — with no UDP. Numbers, the idle
case, and the positive control that makes them mean something are in
§ No telemetry.

This paragraph used to ask for a packet capture. The method is per-UID socket
sampling instead, deliberately: on an image whose system talks to Google
constantly, a whole-device capture cannot separate Garfin's packets from
everything else's, while `/proc/net/{tcp,tcp6,udp,udp6}` and `dumpsys netstats`
filtered to the app's uid attribute by construction. The measurement was run
against a **release** build — debug and release differ in ways that have
already bitten this project once, see § Release signing.

### Cleartext HTTP needs no exemption, and must not be given one

Garfin talks to a Jellyfin on the user's own LAN, which usually has no
certificate, so the address step resolves a scheme-less entry to `http://`. The
obvious worry is Android's cleartext policy: since API 28 the default is
`cleartextTrafficPermitted="false"`, and `targetSdk` is 36.

**It does not apply. Measured on GrapheneOS / Android 17, 2026-08-04**, with a
control build: `http://192.168.x.x:8096` connects and Quick Connect completes
with **no** `usesCleartextTraffic` and **no** `networkSecurityConfig` anywhere
in the manifest. The policy is enforced by the Java HTTP stacks — `libcore`,
OkHttp, WebView, Cronet — and dio talks over `dart:io` sockets, which never
consult it.

This is recorded because the wrong version is more intuitive than the right one.
A cleartext exemption was added during that same diagnosis, on the assumption it
was the cause, and the control build is what proved it inert. It permits
unencrypted traffic app-wide and buys nothing, so it was removed. There is a
comment in `AndroidManifest.xml` saying so, because the next person hitting an
unreachable server will reach for it first.

None of which changes the underlying exposure, which is about accepting `http://`
addresses at all rather than about any manifest setting:

- Traffic to a server the user gave as `http://` is **unencrypted on their
 network**, including the access token in the `Authorization` header of every
  request. On a home LAN that is the same exposure as using Jellyfin's own web
  UI over HTTP, which is how most self-hosted installs are already reached.
- A user whose server is on HTTPS still gets HTTPS. Nothing downgrades an
 `https://` address.

The alternative — refusing HTTP — would mean Garfin does not work for most of
the people it is for, so this is a deliberate trade rather than an oversight.
The point of the section above is only that the trade costs nothing *extra*: the
app does not have to weaken a platform default to make it.

## Data at rest

The Jellyfin **access token goes in `flutter_secure_storage`**, which wraps
Android Keystore — the Flutter analogue of a hand-rolled Keystore wrapper. It is
**never** written to `shared_preferences`, which is plaintext on disk and is used
only for non-sensitive settings.

The Quick Connect `Secret` is a credential for the duration of the pairing
exchange, not an identifier, and is held in memory only.

**Approving a child's sign-in never brings a secret near Garfin.** The
child's device holds its own secret and exchanges it itself; Garfin sends only
the six-digit code and the child's user id, and receives no token in return. The
code is held in a text field for as long as the sheet is open and is written
nowhere — not to preferences, not to a log. It is deliberately **not** on the
redaction list either: it is inert without the secret, and it is meant to be
read off a screen, so scrubbing it would cost a diagnosable log without making
anything safer. Approving is also not a policy write — ground rule 8 is about
`POST /Users/{id}/Policy`, and `Authorize` mints a session instead.

Nothing is logged that could carry a credential: no `print` anywhere, and the
logger must never receive tokens, passwords or Quick Connect secrets.

**Verified against the implementation (2026-08-04).** Two ways, because a
static reading and a behavioural one fail differently.

*Statically*, every write in `lib/` was enumerated — **thirty-three
`shared_preferences` call sites across eight files** (2026-08-06, last re-run
2026-11-15), which is the complete list:

| File | Sites | Stored |
|---|---|---|
| `server_settings_store.dart` | 5 | server URL, user id, user name (and their removal on sign-out) |
| `app_settings_store.dart` | 9 | Settings: the collection prompt, refresh-after-write, allow screenshots, hide-shared, theme, dynamic colour, poster size, library sort and its direction |
| `birth_year_store.dart` | 3 | a child's **birth year**, keyed by Jellyfin user id — write, clear, and the sweep `signOut` calls — see below |
| `activity_store.dart` | 4 | the **Activity log**, and the running total of actions logged — see below |
| `unlock_settings_store.dart` | 3 | whether the unlock gate is required (bool), the idle timeout (int seconds), whether the one-time unlock question has been answered (bool) |
| `device_identity.dart` | 1 | `device_id` — see below |
| `support_card_store.dart` | 1 | whether the support card has been shown (bool) |
| `suggestion_choices_store.dart` | 7 | per child, titles set aside from suggestions: *Not now* with the date each may come back, and *Not for this child*, and whether to suggest films, series or both; plus the *Not now* period. Keyed by Jellyfin user and item ids, cleared by `signOut` except the period — see below |

> **This count was wrong for a time.** It read "eleven across four
> files, which is the complete list" while `app_settings_store.dart` and
> `activity_store.dart` had already added ten sites between them — a sentence
> that stayed true-sounding for three merges because nothing re-ran the grep it
> implies. The command is
> `grep -rnE "\b_?prefs\.(setString|setBool|setInt|setStringList|setDouble|remove)\(" lib/ --include=*.dart | grep -v l10n/gen`,
> and it belongs in the review of anything that adds a store.
>
> **And the pattern was too wide for a time.** It matched any `.remove(` or
> `.setString(`, so on 2026-11-15 it also counted two `..remove(` calls on an
> in-memory map and list in `suggestion_choices_store.dart`, and a widget's
> `Set` in `kid_card.dart`. This table said 34, then 35, when the stores held
> 32, then 33. Every store writes through a field or parameter named `prefs`
> or `_prefs`, which the pattern above now requires.

**The Activity log is the second thing here that is about a child rather than
about the app.** It records, per action Garfin performed: the item's name, the
child's name and id, the label written, which way it went and when. That is a
list of what a parent has given a particular child and when they gave it —
household data, on a phone that is handed to children by design. It is bounded
at 200 actions, it is not a credential, and ground rule 9's unlock gate is what
stands in front of it. It does not survive an uninstall, and backup and
device-to-device transfer are off, so it does not leave the device.

**The birth year is the one thing Garfin holds that Jellyfin does not.** Every
other key above mirrors something the server already knows. Measured on
10.11.11, `GET /Users` has **no `DateOfBirth`**, and nothing containing `Birth`
appears in the user DTO, its `Policy` or its `Configuration` — so the age
`docs/UI-SPEC.md` § Kids asks for cannot come from the server, and the parent
types it here instead.

Deliberately the **year alone**, not a date of birth: a rating cap is never
applied at a finer resolution, and this is a child's personal data, so storing
less is the design rather than a shortcut. It is entered by the parent, stays
on the device, and is never sent anywhere — Garfin never writes a user policy
(ground rule 8) and there is no field for it on the server in any case. It is
cleared on sign-out along with the rest, because user ids are per-server.

**What was set aside from a child's suggestions is the third thing about a
child.** Item ids per child, with *Not now* dates: a list of titles a parent
decided a child should not be offered, now or ever. It holds ids only, no names.
It is kept on the phone **on purpose**: measured on 10.11.11 and 12.1.0
(2026-11-15), an administrator can store such lists in the child's own Jellyfin
display preferences, but the child's own sign-in can then read and clear them.
Like the birth year, it is cleared on sign-out because ids are per server. The
*Not now* period is a preference of this phone and survives that.

Worth naming as a sequence: this landed *after* backup and device-to-device
transfer were switched off, not before. Had the order been reversed, the
first release carrying it would have made children's birth years eligible for
Auto Backup by default.

`flutter_secure_storage` is written at exactly one site, `token_store.dart`,
under one key, with the access token. The logger is called at **twelve** sites
(2026-08-06), and every one interpolates an enum name, a runtime type, a count
or a duration — never a value from a credential-bearing object. The grep is
`grep -rnE "\blog\.(info|warning|fine|severe|config|shout)\(" lib/ --include=*.dart`.

**`device_id` is a persistent random identifier, and belongs in this list.** It
is 128 bits of `Random.secure()`, generated on first launch and stored in
plaintext preferences. It is deliberately *not* a credential — it authenticates
nothing — but "not a credential" and "not worth disclosing in a privacy
posture" are different claims, and this is the one stored value that is a stable
handle for an installation. What it does: Jellyfin keys a session on `DeviceId`,
so a stable one is what stops every launch registering a new device on the
user's own dashboard. Where it goes: the `Authorization` header, to that server
and nowhere else. It is not derived from any hardware identifier, is not shared
between apps. It is **per-installation**: the manifest sets
`allowBackup="false"` and its data-extraction rules exclude the app's storage
from cloud backup and from device-to-device transfer alike, so neither a
reinstall nor a new phone carries the id over. That is the configuration's
claim, not a restore that was measured. For a time this paragraph said the
opposite: it was written against Android's default backup, before backup was
switched off.

An earlier version of this paragraph said "seven call sites, all in
`server_settings_store.dart` and `unlock_settings_store.dart`" and omitted
`device_identity.dart`. The count came from grepping one field name rather than
the API, which is exactly the way an enumeration stops being exhaustive while
still reading as one. The behavioural test was never affected — it sweeps
`prefs.getKeys()`, so it already covered `device_id`.

*Behaviourally*, `test/credential_containment_test.dart` runs both real sign-in
paths — password and Quick Connect, including the tolerated-failure poll that
logs at `fine` — and then sweeps **everything they wrote or said** for three
sentinel credentials:

| | `shared_preferences` | `flutter_secure_storage` | the logger |
|---|---|---|---|
| Access token | absent | **present** (required) | absent |
| Password | absent | absent | absent |
| Quick Connect `Secret` | absent | absent | absent |

The `Secret` therefore never touches disk in either store, which is the claim
`docs/DECISIONS.md` makes about it. The log assertions read records **before**
`redactSecrets` runs: redaction is the backstop, and the property worth holding
is that nothing hands a credential to the logger at all. The crash path is
covered by asserting no model puts a credential in `toString()` — that is what
an uncaught error prints.

Mutation-tested, because a containment test that cannot fail is worse than
none: leaking the token into preferences fires 4 assertions, logging the token
fires 3, logging the `Secret` fires 2.

**Two limits on that, stated rather than glossed:**

- The test asserts what the app *writes*, through the same key-value API the
  real plugins implement, not what lands on disk. Confirming the bytes in
 `shared_prefs/*.xml` and the Keystore-backed store needs a device, and belongs
  with the packet capture below.
- `configureLogging` redacts a record's message and error but passes
 `stackTrace` through untouched. A Dart stack trace is frames, not values, so
  this is not currently a gap — but it is the one part of a log record nothing
  scrubs.

## Device access

Garfin signs in as a Jellyfin **admin** and holds that token on the device. The phone running it
is also the phone handed to a child to watch something — that is the product's normal
interaction, not an edge case, and it is exactly the situation device lock does not cover.

So the app gates itself: biometric, falling back to device PIN/pattern, on cold start and on
resume after an idle timeout (default 2 minutes, configurable in Settings).

On the API 26–27 case: the original wording here said those versions "use device credential
directly" because the platform's `BiometricPrompt` arrived in API 28. That is true of the platform
class but not of the mechanism — `local_auth_android` uses **androidx**'s `BiometricPrompt`, which
has its own compatibility path below 28. What Garfin actually does is ask the device what it can
do rather than what version it is: `biometricOnly: false`, and the plugin resolves that to a
device-credential prompt when there is no usable biometric. On a 26–27 phone with only a PIN the
outcome is the one described; the branch also covers a modern phone whose fingerprint reader is
broken or unenrolled, which a version check would miss.

Limits worth stating plainly:

- This raises the cost of picking up an unlocked phone. It is **not** a defence against someone
  who has the device *and* its PIN.
- A device with no credential set cannot be gated at all. Garfin says so rather than locking the
  user out of their own app.
- The token remains in `flutter_secure_storage` either way; the gate covers the *session*, not
  the storage.
- **A signed-out Garfin shows the remembered server URL without asking.** The gate used to
  sit above sign-in, so it hid that too. What it cost was demanding biometrics before a new user
  had typed an address, to protect an app holding no token, no children and no policy; the URL is
  the entire remaining exposure, it is on this phone's Jellyfin client anyway, and there is no
  signed-out state in which Garfin can do anything with it. Stated here rather than left as a
  silent change in what an unattended phone reveals.
- The app stays mounted behind the gate so a relock does not discard what the user was in the
  middle of. It is covered by an opaque screen, made untouchable, and hidden from screen readers,
  but it is not unmounted.
- **The recents thumbnail is covered: `MainActivity` sets `FLAG_SECURE`.** Measured first, then
 chosen — the reasoning and the rejected alternatives are in `docs/DECISIONS.md`.

  **Measured without the flag (2026-08-05, emulator, Android 16, release build).** The gate locks
  on *resume*, never on the way out, so Android snapshotted the window while Garfin was still
 showing unlocked content and wrote it to `/data/system_ce/0/snapshots/<taskId>.jpg`. The file
  held the full screen, including text typed into the sign-in field. It is worse than a live
  thumbnail: after more than the idle timeout it was **still on disk byte-identical**, while
  reopening the app raised a fresh authentication prompt. The app relocks; the snapshot does not.

  **Measured with the flag, same build and device otherwise unchanged.** The window reports
 `SECURE` in its `dumpsys window` flags. A snapshot file is **still written — it is blank, not
  absent**: 3 distinct colours and 94.7% white, against 6102 distinct colours for the same screen
 before. `screencap` of the foregrounded app comes back 99.8% pure black. Anyone re-checking this
  should test *what is in the file*, because "a snapshot exists" stays true either way.

  **The cost was real and is now a choice (2026-09-07).** Blocking screenshots and mirroring was
  the accepted cost of covering the snapshot; a parent asked to stop paying it, and the two turn
  out to be separable on a modern Android.

  **`setRecentsScreenshotEnabled(false)` covers the thumbnail without the flag.** Measured
  `since = 33` in the SDK's own `data/api-versions.xml`, against this app's `minSdk` of 26 — so:

  | | recents thumbnail | screenshots, recording, mirroring |
  |---|---|---|
  | **Android 13+**, switch off | covered twice | blocked |
  | **Android 13+**, switch on | still covered | allowed |
  | **Android 12 and below**, switch off | covered | blocked |
  | **Android 12 and below**, switch on | **exposed** | allowed |

  The switch is **Settings → Unlock → Allow screenshots**, off by default, so a parent who never
  opens it keeps exactly the behaviour measured above. The bottom row is the honest cost and is
  not hidden behind a version check that pretends otherwise: below 13 there is no API that covers
  the snapshot on its own, and allowing capture gives it back.

  `MainActivity` sets the flag at creation and the Dart side relaxes it once the preference has
  been read, so the protected state is the one that holds while the answer is still unknown.

  **The switch says what it costs, where it costs it.** Below 13 the subtitle carries a second
  line naming the thumbnail, driven by asking the platform rather than by a version constant in
  the copy — and a device that cannot answer is treated as uncovered, because a warning shown
  where it was not needed is the cheaper mistake.

  **The preference follows the window, not the other way round.** The flag is pushed first and
  stored only if it applied. Storing first would matter in one direction: a *revoke* that failed
  would leave the window capturable while the store said otherwise, which is a parent looking at
  protection they believe they turned back on. A failed push leaves the switch where it was.

  **Measured on a device (2026-09-07), emulator, API 34.** That
  `setRecentsScreenshotEnabled(false)` covers the thumbnail was the API's contract until it was
  put on a bench. Snapshots read from the system's own store after backgrounding, with a
  foreground `screencap` in each run to establish what the window flag was actually doing:

      run                                    colours   edge pixels   reading
      default, capture blocked                     3        0.000%   flat fill
      capture allowed, this app                    3        0.000%   still flat
      capture allowed, the call removed         3336        0.719%   the screen
      stock Settings, no protection              5055        2.685%   instrument control

  The two middle rows are the same window state to within noise on the foreground capture, so
  they differ only by that one call. **The 13-and-up rows of the table above are therefore
  measured. The 12-and-below rows are not** — no device under 33 was available — and rest on
  there being no such API, which the SDK metadata shows.

  **Nothing re-checks any of this.** The table is a point-in-time local measurement. CI's `app`
  job runs `flutter analyze`, `flutter test` and the debug and release APK builds, and no
  instrumentation step of any kind — so a green tick says the app compiles and its unit tests
  pass, and says nothing about the window flag, the thumbnail, or the row where the call is
  removed. Anyone changing `MainActivity` should expect to measure it again by hand.

  **A blank snapshot is uniform, not black.** The fill is the task's background colour, which on
  this app is nearly white: 97.4% of a *protected* snapshot's pixels are non-black. An instrument
  asking "how dark is it" reports the protected default as exposed. Structure is what separates a
  blank from a screen — distinct colours, and the share of pixels differing from their neighbour.
  This is the same trap as § *Measuring this without measuring your own harness*, in a new place:
  the check ran, answered confidently, and would have been backwards.

  **What allowing capture does *not* change:** the token stays in `flutter_secure_storage`, backup
  and device-to-device transfer stay off, and the gate still covers the session. It makes the
  window capturable while it is on screen, by an app the parent has installed and by the parent
  themselves.

**Verified (2026-08-03), in tests:** cold start locks; a wrong attempt keeps the gate up and does
not retry on its own; resume after longer than the timeout relocks and resume inside it does not;
a device reporting no credential is told and let through rather than locked out; the gate is
absent when the setting is off. The lifecycle wiring is driven through the real
`inactive → hidden → paused` sequence, and the gate deliberately ignores `inactive`, because the
unlock prompt itself makes the app inactive.

**Verified on a real device (2026-08-04)** — GrapheneOS, Android 17, arm64, release build:
biometric unlock on cold start works; **backgrounding and resuming past the idle timeout re-locks**
— which is the case this file named as the one that matters, and the one no test here could
reach; and switching the timeout to *Straight away* in Settings → Unlock takes effect. Sign-in
over Quick Connect against a real Jellyfin succeeded on the same build.

**Still not verified:** API 26–27, where no such handset was available, so the device-credential
path is still argued from `local_auth_android`'s source rather than observed. The
no-credential-at-all case likewise — it needs a phone with no PIN, pattern or biometric set.

**A warning from how the above was reached.** The first two release builds could not reach any
server at all, because Flutter's scaffold declares `android.permission.INTERNET` **only in the
debug and profile manifests**, for hot reload. `dev/verify.sh` and CI both build a *debug* APK, so
every gate in this repo passed while the one build type users actually install had no network
access. Assertions on the main manifest now live in `test/android_config_test.dart`. The general
lesson is worth keeping: **a gate that only exercises the debug build cannot make claims about the
release build**, and several claims in this file are of exactly that kind.

## Repository security posture

The default branch requires a pull request with passing checks, and tag creation, deletion and
force-update are restricted.

Read that honestly, though: **a repository admin can push past it.** The protection is against
mistakes and against non-admin contributors, not against a compromised admin account. Anyone
modelling the threat here should assume admin access defeats it.

**There is deliberately no `SCORECARD_TOKEN`.** The documented setup asks for a classic PAT with
`repo` scope — read *and write* over every repository its owner can reach — stored in a public
repo's secrets, in order to raise a security score. That trade is not worth making: if it leaked,
the blast radius is the whole organisation, and what it buys is a number. Scorecard runs here, on
this repository, and without the token the Branch-Protection check cannot be scored.
The SAST check is capped regardless, because CodeQL does not support Dart — which is why
`flutter analyze` is treated as load-bearing static analysis here rather than a formality.

This is a considered decision, not an oversight.

## Release signing

Release builds are signed locally with this app's own key; no keystore exists
in CI. `android/app/build.gradle.kts` pins the expected SHA-256 certificate
fingerprint and refuses to build if the keystore doesn't match, so a wrong or
rotated key fails loudly instead of shipping an APK that can never be updated.

The fingerprint is not a secret. It is:

```
0b58bc2f1872c39df047ece3c3e0eda39d3f4f77107972f64c4ce8971be97155
```

RSA 4096, `CN=missing-foss, O=missing-foss, C=CH`. Check a downloaded APK
against it yourself:

```sh
apksigner verify --print-certs garfin-<version>.apk
```

The `Signer #1 certificate SHA-256 digest` it prints must equal the value above.
That value is also what `expected` pins in `android/app/build.gradle.kts`, so a
build that does not match it does not happen.

### The v0.1.0 artifact was signed with a different key

The published **v0.1.0** APK carries:

```
435a96631d400c88ecaf635aeadd1f5bf71f6260d29a614947362d27edf3f52e
```

That key was shared with the other application in this organisation. Sharing a
signing key means whoever holds it can publish updates to both, and it was not
a deliberate decision — it entered through a namespace-unification change
without sign-off. It was corrected by generating a fresh key for this app alone,
while the install base was still effectively zero.

The old fingerprint is recorded here so the published v0.1.0 remains verifiable.
**Every release after v0.1.0 carries the new fingerprint above.** Anyone holding
v0.1.0 reinstalls once; an update cannot cross a key change.

### A release build still needs its keystore

With no keystore the build succeeds and produces an *unsigned* APK —
deliberately, so that CI and contributors can build release without holding
signing material. An unsigned APK cannot be installed as an update and must not
be distributed, so `flutter build apk --release` succeeding is not on its own
evidence of a publishable artifact.

A misconfigured keystore — a password set with no keystore behind it — does
fail loudly, by design.

**The remaining hole is the empty case, and it is reported rather than fatal.**
With *neither* a keystore nor a password the build cannot tell a deliberate
unsigned build from a maintainer whose signing environment was never sourced,
so it builds. Two things now make that visible instead of silent:

- the build states at configuration time that release builds will be unsigned
  and why. It is logged at Gradle's **error** level, not because it is an
  error but because `flutter build` passes that level through and swallows the
  quieter ones — a message below it is one nobody reads;
- `dev/verify.sh` reports the produced APK's **real** signing state, read back
  with `apksigner` — `SIGNING: signed, sha256 …` or `SIGNING: UNSIGNED` —
  rather than inferring it from a zero exit code.

Neither is a failure, because neither state is wrong on its own: CI and
contributors build unsigned on purpose. Export **`GARFIN_REQUIRE_SIGNED=1`** to
make an unsigned APK fail that gate outright, which is the flag to set when
preparing something intended to ship.

This exists because the silent version already happened: a release APK was
built, reported success, carried no `-unsigned` in its name — Flutter copies
the artifact onward and drops Gradle's suffix — and went out for review before
`apksigner` was pointed at it. Nothing in the output distinguished it from a
signed build.
