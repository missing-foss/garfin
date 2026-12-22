<!--
SPDX-FileCopyrightText: 2026 missing-foss
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Design mocks

Mocks drawn before a feature is built, kept for reference once it is. They are
pictures of the intended screens, not the app: what ships follows the mock
where it was approved, and the code where the two differ.

## Suggestions per child

`suggestions-mocks.html` draws the suggestions block on a child's card on Kids,
the Add path through the assign sheet, *Not now*, *Not for {child}*, and the two
new Settings entries. Phone 360 × 760 dp; colours are the app's own
`ColorScheme.fromSeed` output for the brand seed, light and dark; fonts are the
app's Fredoka and Nunito from `assets/fonts/`. Strings the app already has are
used word for word; the rest are proposed.

Open the file with no query for every frame with its caption, or one frame with
`?screen=K1&lang=fr&theme=dark` (screens `K1`–`K6`, `S1`–`S3`).

`suggestions/` holds those frames as PNGs at 2×, named `{screen}-{lang}-{theme}.png`,
rendered from the HTML with headless Chromium at a 360 × 760 window:

    chromium --headless --hide-scrollbars --force-device-scale-factor=2 \
      --window-size=360,760 --screenshot=K1-en-light.png \
      "file://$PWD/docs/design/suggestions-mocks.html?screen=K1&lang=en&theme=light"

### More suggestions

`suggestions-more-mocks.html` is built on `suggestions-mocks.html`, with the same frame, colours, fonts
and strings. It draws the card's additions: ↻ in its header, *Suggest more* under the batch, the next
batch with rows named by the fifth rule (*Within Mia's age, not seen yet*), the card after a refresh,
and the empty state with *Show suggestions* (screens `M1`–`M4`). `suggestions-more/` holds them as
PNGs, rendered the same way.

### Two more suggestion rules

`suggestions-rules-mocks.html` is built on `suggestions-more-mocks.html`, with the same frame, colours,
fonts and strings. It draws one child's card with the two proposed reason lines after today's: *A bit
above Nina's age (7+)*, then at most two titles with no age rating, last, as *No age rating: check
before adding* (screen `R1`). `suggestions-rules/` holds it as PNGs, rendered the same way.

### A rating table of its own

`rating-table-mocks.html` is built on `suggestions-more-mocks.html`, with the same frame, colours, fonts
and strings. It draws the proposed *Age ratings* section in Settings (T1), the household table (T2),
tuning a child's line with posters (T3) and on a ruler (T4). `rating-table/` holds them as PNGs,
rendered the same way. Its proposal is `rating-table.md`.
