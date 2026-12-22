<!--
SPDX-FileCopyrightText: 2026 missing-foss

SPDX-License-Identifier: GPL-3.0-or-later
-->

# Bundled assets

`fonts/`, `licences/` and `brand/` are bundled into the app (`pubspec.yaml`); this file and `sbom.cdx.json` beside it are not.

## Fonts

| Files | Font | Licence |
|---|---|---|
| `fonts/Fredoka.ttf` | Fredoka 2.001, variable | SIL Open Font License 1.1, `fonts/OFL-Fredoka.txt` |
| `fonts/Nunito.ttf`, `fonts/Nunito-Italic.ttf` | Nunito 3.602, variable | SIL Open Font License 1.1, `fonts/OFL-Nunito.txt` |
| `fonts/RobotoMono.ttf` | Roboto Mono 3.001, variable | SIL Open Font License 1.1, `fonts/OFL-RobotoMono.txt` |
| `fonts/Phosphor.ttf` | Phosphor icons 2.1.1 (`@phosphor-icons/web`), regular weight, subset to the glyphs used | MIT, `fonts/MIT-Phosphor.txt` |

Each version is the one the font's own name table gives, except Phosphor's: its table says `Version 2.1`, and 2.1.1 is the package it was cut from (`lib/widgets/phosphor_glyphs.dart` says how).

`sbom.cdx.json` describes the fonts for the release SBOM (`tool/sbom/`). When a font changes, change it, this table and the fragment together: the SBOM refuses a fragment version this file doesn't mention.
