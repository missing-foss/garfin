#!/usr/bin/env python3

# SPDX-FileCopyrightText: 2026 missing-foss
#
# SPDX-License-Identifier: GPL-3.0-or-later

"""One CycloneDX SBOM for the APK, from the two that describe its parts.

    merge.py --pub PUB.cdx.json --lock pubspec.lock --gradle GRADLE.cdx.json \
             --fragment assets/fonts/sbom.cdx.json \
             --abi arm64-v8a --abi armeabi-v7a --abi x86_64 \
             --flutter-version 3.50.1 \
             --name garfin --version 0.3.1 --out garfin-0.3.1.apk.cdx.json

- PUB is Trivy's SBOM of pubspec.lock: every pub package, dev ones included,
  because the lock does not say which only the dev tools pull in.
- GRADLE is the CycloneDX Gradle plugin's SBOM of the app's
  releaseRuntimeClasspath: the Android libraries the release APK is built from.
- Each --fragment is a hand-kept fragment (fragment.py): what no generator
  sees, such as the app's fonts.
- --abi, once for each ABI the APK carries. The release classpath holds
  Flutter's engine for every ABI (io.flutter:<abi>_release); only the named
  ABIs' engines are kept, and the absence of any of them fails.
- The Flutter SDK's own packages (`source: sdk` in the lock: flutter,
  sky_engine and the rest) come with the SDK, so pub records them at 0.0.0
  and Trivy repeats it. They take --flutter-version, the Flutter version
  pinned in .tool-versions, as their version, purl, bom-ref and Trivy PkgID,
  in the components and in the dependency graph.

The result has the app as its main component, every pub and Gradle component
once, the SHA-256 that pubspec.lock records for each hosted pub package, and
both dependency graphs, with each input's own root replaced by the app.

It fails closed: exit 1, and no file written, when either input has no
components, any component has no version, a hosted pub package has no
SHA-256 in the lock, the Flutter version is not a plain X.Y.Z, the lock's
`source: sdk` packages and the SBOM's 0.0.0 components are not the same set,
or an input is not CycloneDX 1.7.
"""

import argparse
import json
import os
import re
import sys
import uuid
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fragment  # noqa: E402

SPEC = "1.7"
SDK_VERSION = "0.0.0"


def fail(message):
    print(f"sbom: {message}", file=sys.stderr)
    sys.exit(1)


def load(path, what):
    try:
        with open(path, encoding="utf-8") as f:
            bom = json.load(f)
    except (OSError, ValueError) as e:
        fail(f"{what}: cannot read {path}: {e}")
    if bom.get("bomFormat") != "CycloneDX" or bom.get("specVersion") != SPEC:
        fail(f"{what}: not CycloneDX {SPEC} (got {bom.get('bomFormat')} {bom.get('specVersion')})")
    return bom


def lock_hashes(path):
    """name -> (version, sha256) for each hosted package in pubspec.lock; the
    sha256 is None for a package that isn't hosted (sdk, path, git)."""
    try:
        text = open(path, encoding="utf-8").read()
    except OSError as e:
        fail(f"lock: cannot read {path}: {e}")
    packages = {}
    # Each package is a two-space-indented name, then its four-space fields.
    for block in re.finditer(r"^  ([a-z0-9_]+):\n((?:    .*\n)+)", text, re.M):
        name, body = block.group(1), block.group(2)
        version = re.search(r'^    version: "([^"]+)"', body, re.M)
        source = re.search(r"^    source: (\S+)", body, re.M)
        sha = re.search(r'^      sha256: "?([0-9a-f]{64})"?', body, re.M)
        packages[name] = (
            version.group(1) if version else None,
            source.group(1) if source else None,
            sha.group(1) if sha else None,
        )
    if not packages:
        fail(f"lock: no packages in {path}")
    return packages


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--pub", required=True)
    p.add_argument("--lock", required=True)
    p.add_argument("--gradle", required=True)
    p.add_argument("--name", required=True)
    p.add_argument("--version", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--fragment", action="append", default=[])
    p.add_argument("--abi", action="append", required=True)
    p.add_argument("--flutter-version", required=True)
    a = p.parse_args()

    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", a.flutter_version):
        fail(f"--flutter-version: {a.flutter_version!r} is not a Flutter version (X.Y.Z)")

    pub = load(a.pub, "pub")
    gradle = load(a.gradle, "gradle")
    lock = lock_hashes(a.lock)

    root = f"pkg:generic/{a.name}@{a.version}"
    # The inputs' own roots: Trivy's lockfile entry (as main component and as
    # a component of its own), and the plugin's app module.
    pub_roots = {pub["metadata"]["component"]["bom-ref"]}
    pub_roots |= {c["bom-ref"] for c in pub.get("components", []) if c.get("type") == "application"}
    gradle_roots = {gradle["metadata"]["component"].get("bom-ref")} - {None}

    components, seen = [], set()

    pub_components = [c for c in pub.get("components", []) if c["bom-ref"] not in pub_roots]
    if not pub_components:
        fail("pub: no components")
    for c in pub_components:
        if not c.get("version"):
            fail(f"pub: {c.get('name')} has no version")
        name = c["name"]
        if name not in lock:
            fail(f"pub: {name} is not in the lock")
        version, source, sha = lock[name]
        if version != c["version"]:
            fail(f"pub: {name} is {c['version']} in the SBOM, {version} in the lock")
        if source == "hosted":
            if not sha:
                fail(f"lock: hosted package {name} has no sha256")
            c["hashes"] = [{"alg": "SHA-256", "content": sha}]
        components.append(c)
        seen.add(c["bom-ref"])

    # The SDK's packages: the lock's `source: sdk` set and the SBOM's 0.0.0
    # set must be the same, or one of them isn't what this step expects.
    sdk_lock = sorted(n for n, (_, source, _) in lock.items() if source == "sdk")
    sdk_bom = sorted(c["name"] for c in pub_components if c["version"] == SDK_VERSION)
    if not sdk_lock:
        fail("lock: no `source: sdk` packages (a Flutter app has flutter itself)")
    if sdk_lock != sdk_bom:
        fail(f"pub: the lock's sdk packages ({', '.join(sdk_lock)}) and the SBOM's "
             f"{SDK_VERSION} ones ({', '.join(sdk_bom)}) differ")
    sdk_refs = {}
    for c in pub_components:
        if c["version"] != SDK_VERSION:
            continue
        new = f"pkg:pub/{c['name']}@{a.flutter_version}"
        sdk_refs[c["bom-ref"]] = new
        seen.discard(c["bom-ref"])
        seen.add(new)
        c["bom-ref"] = c["purl"] = new
        c["version"] = a.flutter_version
        for prop in c.get("properties", []):
            if prop.get("name") == "aquasecurity:trivy:PkgID":
                prop["value"] = f"{c['name']}@{a.flutter_version}"

    gradle_components = [c for c in gradle.get("components", []) if c.get("bom-ref") not in gradle_roots]
    # Flutter's engine: one artifact per ABI on the classpath; the APK's ABIs'.
    engine = re.compile(r"^(arm64_v8a|armeabi_v7a|x86_64|x86)_release$")
    keep = {abi.replace("-", "_") + "_release" for abi in a.abi}
    other = {c["bom-ref"] for c in gradle_components
             if c.get("group") == "io.flutter" and engine.match(c.get("name", "")) and c["name"] not in keep}
    for k in sorted(keep):
        if not any(c.get("group") == "io.flutter" and c.get("name") == k for c in gradle_components):
            fail(f"gradle: no io.flutter:{k}, the engine for an ABI the APK carries")
    gradle_components = [c for c in gradle_components if c["bom-ref"] not in other]
    if not gradle_components:
        fail("gradle: no components")
    for c in gradle_components:
        if not c.get("version"):
            fail(f"gradle: {c.get('group', '')}:{c.get('name')} has no version")
        if c["bom-ref"] in seen:
            fail(f"gradle: {c['bom-ref']} is listed twice")
        components.append(c)
        seen.add(c["bom-ref"])

    extra = []
    for path in a.fragment:
        extra += fragment.load(path, "font:" if "fonts" in path else "fragment:")
    for c in extra:
        if not c.get("version"):
            fail(f"{c.get('name')} has no version")
        components.append(c)
    all_refs = [c["bom-ref"] for c in fragment.walk(components)]
    dupes = {r for r in all_refs if all_refs.count(r) > 1}
    if dupes:
        fail(f"listed twice: {sorted(dupes)[:3]}")
    seen = set(all_refs)

    def rewrite(ref, roots):
        return root if ref in roots else sdk_refs.get(ref, ref)

    dependencies = {}
    for deps, roots in ((pub.get("dependencies", []), pub_roots), (gradle.get("dependencies", []), gradle_roots)):
        for d in deps:
            if d["ref"] in other:
                continue
            ref = rewrite(d["ref"], roots)
            on = [rewrite(r, roots) for r in d.get("dependsOn", []) if r not in other]
            merged = dependencies.setdefault(ref, [])
            merged.extend(r for r in on if r not in merged and r != ref)
    for ref, on in dependencies.items():
        for r in [ref, *on]:
            if r != root and r not in seen:
                fail(f"dependencies: {r} is not a component")

    tools = []
    for bom in (pub, gradle):
        tools.extend(bom.get("metadata", {}).get("tools", {}).get("components", []))

    deps = dependencies.setdefault(root, [])
    deps.extend(c["bom-ref"] for c in extra if c["bom-ref"] not in deps)

    out = {
        "bomFormat": "CycloneDX",
        "specVersion": SPEC,
        "serialNumber": f"urn:uuid:{uuid.uuid4()}",
        "version": 1,
        "metadata": {
            "timestamp": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "tools": {"components": tools},
            "component": {
                "bom-ref": root,
                "type": "application",
                "name": a.name,
                "version": a.version,
                "purl": root,
            },
        },
        "components": components,
        "dependencies": [{"ref": r, "dependsOn": on} for r, on in sorted(dependencies.items())],
    }
    with open(a.out, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=2)
        f.write("\n")
    print(f"sbom: {a.out}: {len(pub_components)} pub ({len(sdk_refs)} from Flutter {a.flutter_version}), "
          f"{len(gradle_components)} Gradle components"
          + "".join(f", {c['name']} {c['version']}" for c in extra))


if __name__ == "__main__":
    main()
