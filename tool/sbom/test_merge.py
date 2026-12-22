#!/usr/bin/env python3

# SPDX-FileCopyrightText: 2026 missing-foss
#
# SPDX-License-Identifier: GPL-3.0-or-later

"""merge.py and the Flutter SDK's packages: the lock's `source: sdk` packages,
which pub records at 0.0.0, come out at the given Flutter version in version,
purl, bom-ref, Trivy's PkgID and the dependency graph; with no version, a
version that isn't X.Y.Z, or the lock's sdk set and the SBOM's 0.0.0 set
differing either way, it fails with no file written. Run from the repository
root: python3 -I tool/sbom/test_merge.py"""

import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
LOCK = "pubspec.lock"
FLUTTER = "3.50.1"


def lock_packages(text):
    out, sdk = {}, set()
    for m in re.finditer(r"^  ([a-z0-9_]+):\n((?:    .*\n)+)", text, re.M):
        v = re.search(r'^    version: "([^"]+)"', m.group(2), re.M)
        out[m.group(1)] = v.group(1)
        if re.search(r"^    source: sdk$", m.group(2), re.M):
            sdk.add(m.group(1))
    return out, sdk


def edit_lock(text, name, old, new):
    """The lock with one line of package NAME's block changed."""
    m = re.search(rf"^  {name}:\n((?:    .*\n)+)", text, re.M)
    block = m.group(0)
    assert block.count(old) == 1, (name, old)
    return text.replace(block, block.replace(old, new))


def bom(components, root="pkg:pub/root"):
    # Trivy's shape: the root depends on each component, by bom-ref.
    return {
        "bomFormat": "CycloneDX",
        "specVersion": "1.7",
        "metadata": {"component": {"bom-ref": root, "name": "root", "type": "application"}},
        "components": components,
        "dependencies": [{"ref": root, "dependsOn": [c["bom-ref"] for c in components]}],
    }


def pub(name, version):
    ref = f"pkg:pub/{name}@{version}"
    return {"bom-ref": ref, "type": "library", "name": name, "version": version, "purl": ref,
            "properties": [{"name": "aquasecurity:trivy:PkgID", "value": f"{name}@{version}"}]}


# One library and the engine for the one ABI the run names.
GRADLE = bom(
    [{"bom-ref": "pkg:maven/g/a@1", "type": "library", "group": "g", "name": "a", "version": "1"},
     {"bom-ref": "pkg:maven/io.flutter/arm64_v8a_release@1", "type": "library", "group": "io.flutter",
      "name": "arm64_v8a_release", "version": "1"}],
    root="pkg:maven/app@1",
)


def run(pub_components, d, lock_text, flutter):
    paths = {}
    for k, v in (("pub", bom(pub_components)), ("gradle", GRADLE)):
        paths[k] = os.path.join(d, f"{k}.json")
        json.dump(v, open(paths[k], "w"))
    lock = os.path.join(d, "pubspec.lock")
    open(lock, "w", encoding="utf-8").write(lock_text)
    out = os.path.join(d, "out.json")
    if os.path.exists(out):
        os.remove(out)
    r = subprocess.run(
        [sys.executable, "-I", os.path.join(HERE, "merge.py"), "--pub", paths["pub"], "--lock", lock,
         "--gradle", paths["gradle"], "--abi", "arm64-v8a", "--flutter-version", flutter,
         "--name", "garfin", "--version", "9.9.9", "--out", out],
        capture_output=True, text=True,
    )
    result = json.load(open(out)) if os.path.exists(out) else None
    return r.returncode, r.stdout + r.stderr, result


def sdk_problems(result, sdk):
    """What is wrong with the SDK packages in a merged SBOM: each at FLUTTER
    in version, purl, bom-ref and Trivy's PkgID, and no 0.0.0 ref left in the
    components or the dependency graph."""
    problems = []
    by_name = {c["name"]: c for c in result["components"]}
    want = {f"pkg:pub/{n}@{FLUTTER}" for n in sdk}
    for n in sorted(sdk):
        c, ref = by_name.get(n), f"pkg:pub/{n}@{FLUTTER}"
        if c is None:
            problems.append(f"{n} missing")
            continue
        pkgid = [p["value"] for p in c.get("properties", []) if p["name"] == "aquasecurity:trivy:PkgID"]
        if (c["version"], c["bom-ref"], c["purl"], pkgid) != (FLUTTER, ref, ref, [f"{n}@{FLUTTER}"]):
            problems.append(f"{n}: {c['version']} {c['bom-ref']} {c['purl']} {pkgid}")
    refs = [c["bom-ref"] for c in result["components"]]
    for d in result["dependencies"]:
        refs += [d["ref"], *d["dependsOn"]]
    problems += sorted({f"0.0.0 ref left: {r}" for r in refs if r.endswith("@0.0.0")})
    depended = {r for d in result["dependencies"] for r in d["dependsOn"]}
    problems += [f"not in the graph: {r}" for r in sorted(want - depended)]
    return problems


def main():
    text = open(LOCK, encoding="utf-8").read()
    lock, sdk = lock_packages(text)
    assert len(lock) > 10, f"only {len(lock)} packages read from {LOCK}"
    assert "flutter" in sdk and all(lock[n] == "0.0.0" for n in sdk), f"sdk packages: {sorted(sdk)}"
    exact = [pub(n, v) for n, v in sorted(lock.items())]
    first = sorted(set(lock) - sdk)[0]
    # Case: label, components, lock text, Flutter version, exit, message.
    T, F = text, FLUTTER
    cases = [
        ("exact", exact, T, F, 0, None),
        # The ruling's fail-closed cases: no pin, a pin that isn't a version,
        # and the lock's sdk set and the SBOM's 0.0.0 set differing either way.
        ("no Flutter version", exact, T, "", 1, "not a Flutter version"),
        ("Flutter version not X.Y.Z", exact, T, "stable", 1, "not a Flutter version"),
        ("0.0.0 package the lock doesn't call sdk", exact,
         edit_lock(T, "flutter", "source: sdk", "source: path"), F, 1, "differ"),
        ("sdk package the SBOM doesn't list at 0.0.0",
         [pub("flutter", "3.0.0") if c["name"] == "flutter" else c for c in exact],
         edit_lock(T, "flutter", 'version: "0.0.0"', 'version: "3.0.0"'), F, 1, "differ"),
        # The non-SDK packages keep their own versions.
        ("other version", [pub(c["name"], "0.0.0-x") if c["name"] == first else c for c in exact], T, F, 1,
         "in the lock"),
    ]
    bad = 0
    with tempfile.TemporaryDirectory() as d:
        for label, comps, lock_text, flutter, want, says in cases:
            code, out, result = run(comps, d, lock_text, flutter)
            ok = code == want and (result is not None) == (want == 0) and (says is None or says in out)
            problems = sdk_problems(result, sdk) if ok and result is not None else []
            ok = ok and not problems
            print(f"{'ok  ' if ok else 'FAIL'} {label}: exit {code}, file {'written' if result else 'none'}"
                  + ("" if ok else f"\n     {out.strip()[:300]} {problems[:5]}"))
            bad += not ok
    print(f"{len(cases) - bad} of {len(cases)} passed")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
