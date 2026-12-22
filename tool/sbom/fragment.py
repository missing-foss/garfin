# SPDX-FileCopyrightText: 2026 missing-foss
#
# SPDX-License-Identifier: GPL-3.0-or-later

"""Hand-kept SBOM fragments, for what no generator sees: vendored code, fonts.

A fragment is a CycloneDX 1.7 file, `sbom.cdx.json`, beside the files it
describes, with a README.md beside it that documents them. Each component
names its files in the property `garfin:files`, paths relative to the
fragment's folder, separated by spaces.

load() returns the components ready for an SBOM: each one's files become
nested `file` components with the SHA-256 of the bytes on disk now, and the
property is dropped. It fails closed (SystemExit) when a listed file is
missing, a component has no version or no licence, or the version isn't in
the README beside it: the fragment and the README are kept together, and a
version changed in one only is caught here.
"""

import hashlib
import json
import os
import sys

SPEC = "1.7"
FILES = "garfin:files"


def fail(message):
    print(f"sbom: {message}", file=sys.stderr)
    sys.exit(1)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 16), b""):
            h.update(block)
    return h.hexdigest()


def load(path, ref_prefix):
    """The fragment's components, each bom-ref `ref_prefix` + its name."""
    folder = os.path.dirname(os.path.abspath(path))
    try:
        with open(path, encoding="utf-8") as f:
            frag = json.load(f)
        readme = open(os.path.join(folder, "README.md"), encoding="utf-8").read()
    except (OSError, ValueError) as e:
        fail(f"fragment {path}: {e}")
    if frag.get("bomFormat") != "CycloneDX" or frag.get("specVersion") != SPEC:
        fail(f"fragment {path}: not CycloneDX {SPEC}")
    components = frag.get("components") or []
    if not components:
        fail(f"fragment {path}: no components")
    out = []
    for c in components:
        name = c.get("name")
        version = c.get("version")
        if not name or not version:
            fail(f"fragment {path}: a component has no name or no version")
        if not c.get("licenses"):
            fail(f"fragment {path}: {name} has no licence")
        if version not in readme:
            fail(f"fragment {path}: {name} {version} is not in the README beside it")
        props = [p for p in c.get("properties", []) if p.get("name") != FILES]
        files = [p["value"] for p in c.get("properties", []) if p.get("name") == FILES]
        if len(files) != 1 or not files[0].split():
            fail(f"fragment {path}: {name} lists no files")
        ref = f"{ref_prefix}{name}@{version}"
        nested = []
        for rel in files[0].split():
            full = os.path.join(folder, rel)
            if not os.path.isfile(full):
                fail(f"fragment {path}: {name}'s file {rel} is missing")
            nested.append({
                "bom-ref": f"{ref}/{rel}",
                "type": "file",
                "name": rel,
                "hashes": [{"alg": "SHA-256", "content": sha256(full)}],
            })
        item = {k: v for k, v in c.items() if k != "properties"}
        item["bom-ref"] = ref
        if props:
            item["properties"] = props
        item["components"] = nested
        out.append(item)
    return out


def walk(components):
    """Every component, nested ones included."""
    for c in components:
        yield c
        yield from walk(c.get("components", []))
