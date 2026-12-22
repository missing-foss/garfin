#!/bin/sh

# SPDX-FileCopyrightText: 2026 missing-foss
#
# SPDX-License-Identifier: GPL-3.0-or-later

# tool/sbom/apk.sh APK [OUT]
#
# Writes OUT (by default APK.cdx.json, beside APK): the SBOM of the release
# APK, CycloneDX 1.7 JSON, the version Trivy writes. Run it
# on the APK of `flutter build apk --release`, from the checkout and build it
# came from, never later on another checkout.
#
# - The pub packages: Trivy on pubspec.lock (dev packages included: the lock
#   doesn't say which only the dev tools pull in).
# - The Android libraries: the CycloneDX Gradle plugin on the app's
#   releaseRuntimeClasspath (android/app/build.gradle.kts). That classpath
#   holds Flutter's engine for every ABI; the SBOM keeps the ones the APK
#   carries, read from the folders under its lib/.
# - The Flutter SDK's own packages (flutter, sky_engine...), which pub records
#   at 0.0.0: the Flutter version pinned in .tool-versions. No pin, no SBOM.
# - The bundled fonts: the hand-kept fragment assets/sbom.cdx.json.
# - The version is the APK's own versionName, read with aapt2 from
#   $ANDROID_HOME/build-tools: the version Android shows.
# - tool/sbom/merge.py makes one SBOM of them all, and fails closed: no file
#   when a side is empty, any component has no version, or an engine of the
#   APK's is missing.
set -eu
# No __pycache__ left in the checkout: CI's REUSE lint would flag it.
export PYTHONDONTWRITEBYTECODE=1

apk=${1:?usage: tool/sbom/apk.sh APK [OUT]}
out=${2:-$apk.cdx.json}
[ -f "$apk" ] || { echo "sbom: no APK at $apk" >&2; exit 1; }
# Paths given as absolute: the script works from the repository root.
case $apk in /*) ;; *) apk="$PWD/$apk" ;; esac
case $out in /*) ;; *) out="$PWD/$out" ;; esac
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"

aapt2=$(find "${ANDROID_HOME:?sbom: ANDROID_HOME is not set}/build-tools" -mindepth 2 -maxdepth 2 -name aapt2 2>/dev/null | sort -V | tail -1)
[ -n "$aapt2" ] || { echo "sbom: no aapt2 under $ANDROID_HOME/build-tools" >&2; exit 1; }
version=$("$aapt2" dump badging "$apk" | sed -n "s/^package: .* versionName='\([^']*\)'.*/\1/p")
[ -n "$version" ] || { echo "sbom: no versionName in the APK" >&2; exit 1; }

flutter=$(awk '$1=="flutter"{print $2}' .tool-versions 2>/dev/null || true)
[ -n "$flutter" ] || { echo "sbom: no flutter version in .tool-versions" >&2; exit 1; }

abis=$(python3 - "$apk" <<'PY'
import sys, zipfile
names = zipfile.ZipFile(sys.argv[1]).namelist()
abis = sorted({n.split("/")[1] for n in names if n.startswith("lib/") and n.count("/") >= 2})
if not abis:
    sys.exit("sbom: the APK carries no native libraries under lib/, so no Flutter engine")
print(" ".join(abis))
PY
)
# One --abi each, as arguments ($apk and $out are already read).
set --
for abi in $abis; do set -- "$@" --abi "$abi"; done

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

trivy fs --quiet --offline-scan --skip-db-update --format cyclonedx \
  --output "$work/pub.cdx.json" pubspec.lock

gradle_bom=build/app/reports/cyclonedx-direct/bom.json
rm -f "$gradle_bom"
(cd android && ./gradlew --quiet :app:cyclonedxDirectBom)
[ -s "$gradle_bom" ] || { echo "sbom: the Gradle plugin wrote no $gradle_bom" >&2; exit 1; }

python3 tool/sbom/merge.py --pub "$work/pub.cdx.json" --lock pubspec.lock \
  --gradle "$gradle_bom" --fragment assets/sbom.cdx.json \
  "$@" --flutter-version "$flutter" --name garfin --version "$version" --out "$out"
