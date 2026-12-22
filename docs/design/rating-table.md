<!--
SPDX-FileCopyrightText: 2026 missing-foss
SPDX-License-Identifier: GPL-3.0-or-later
-->

# A rating table of its own

Garfin reads a title's age rating to suggest titles within a child's age. Today it asks the server's
ladder first, and the server's ladder depends on the server's **metadata country**: on a server set
to `CH` it knows eight ratings and none of `TP`, `U` or `CH-x` (measured, `docs/JELLYFIN-API.md`
§ *The CH ladder*). This proposal makes garfin read ratings with **its own table**, so the same
library gives the same suggestions whatever country the server is set to.

Mocks: [`rating-table-mocks.html`](rating-table-mocks.html), T1–T4, English and French, light and
dark (`?screen=T1&lang=fr&theme=dark`). Children, titles and counts in them are invented. Nothing is
built yet.

## 1. The table

- **Garfin carries a table** mapping the rating systems it meets to an age:
  - Swiss: `CH-0` … `CH-18`;
  - French: `TP`, `-10`, `-12`, `-16`, `-18`;
  - German: `FSK 0` … `FSK 18`;
  - British: `U`, `PG`, `12A`, `12`, `15`, `18`;
  - US film: `G`, `PG`, `PG-13`, `R`, `NC-17`; US TV: `TV-Y`, `TV-Y7`, `TV-G`, `TV-PG`, `TV-14`, `TV-MA`;
  - the `12+` and `+12` forms;
  - an **unknown** bucket for anything else.
- **Each system is sourced and dated** in the docs, from the body that issues it, when it's built.
  An age is never guessed silently: a rating the table doesn't have is *unknown*, and is placed by
  the parent (§2) or left out.
- **The order is reversed from today:** the table first, then the server's ladder only for a rating
  the table doesn't have, then *unknown*. The reading rules in place now (an all-ages word is 0; a
  single number is that age) become rows of the table.
- **Ambiguous ratings are listed, not resolved by a rule.** `PG` is 8 in the British system and 10
  on the US ladder; the table keeps it under one system, and the parent can move it (§2).

## 2. Tuning it: two ideas, mocked so you can choose (or keep both)

- **Posters, one rating at a time (T3).** *Is this OK for Nina?* Real posters from the library,
  each from a different rating, with *No*, *A bit young* and *Yes*. Each answer places **a rating**,
  not only that title. About ten answers set the child's line across the ratings in this library.
  No rating codes are shown unless asked (*Show its rating*).
- **A ruler (T4).** Every rating found in **this** library as a chip on a 0–18 ruler, with its
  title count; drag a chip to move it. **Unplaced** ratings sit apart, marked, so each is placed
  once. The child's line is drawn on the ruler, with how many titles fall within it.

## 2b. A rating that says nothing about children (TP), and single titles

**The case.** A retest suggested a `TP` drama, a `TP` heist comedy and a `TP` romance to a young
child: the server rates them French `TP`, which the table reads as *all ages*. But `TP` (*tous publics*) only
says no law restricts the film. It doesn't say the film is made for children.

**Proposed handling:**

1. **An open rating is suggested only with a children's sign.** French `TP` is marked *open* in the
   built-in table. A title rated `TP` counts as within a child's line only when it shows the same
   children's sign an unrated title needs: a children's genre (*Family*, *Children*, *Kids*, and
   their French forms) or a library whose name says it is for children. Without the sign it is left
   out of suggestions, as an unrated title without one already is. That would leave out those
   films, unless one of them carries such a genre or sits in such a library.
2. **The household can still move `TP` as a whole.** On the ruler `TP` sits at 0 with a dashed
   outline and a note (T4). Dragged or placed at an age, every `TP` title reads as that age, and the
   children's-sign rule no longer applies: the household has said what `TP` means here.
3. **Single titles can be placed (T5).** The title's sheet (a suggestion's poster opens it) gets
   *How it reads here*, with **Place this title**: an age for this title only, for every child, kept
   on this phone like the rest of the table. A placed title reads at that age whatever its rating
   says. *Not for {child}* stays as it is, for one child.
4. **Posters ask about the film, not the rating, when the rating is open (T3b).** Answering for a
   `TP` poster would otherwise place all `TP` titles from one film. So a `TP` poster says why, and
   its answer places that title only.
   **Agreed:** *Yes* places the film at the child's age, *A bit young* two years above it (the
   child's *a bit above* band), both for every child like any placed title; *No* places nothing and
   sets the film aside as *Not for* that child, since "not for an 8-year-old" says nothing about the
   age it does suit. Nothing is written for `TP` itself. A `TP` poster is shown only for a child
   whose age is known. A film already placed is still asked about, and *Yes* or *A bit young*
   replaces its placement.

   **Not part of the agreement, decided in the build:** a film already *Not for* the child isn't
   shown again, since that child's answer is already given. *No* on a placed film sets it aside for
   this child and leaves its placement for the others, as *No* says nothing about the age it suits.

**Read order with this:** a placed title, then a placed rating, then the built-in table (an open
rating needing a children's sign), then the server's ladder, then the age in the rating's name.

**Open question:** is `TP` the only open rating to build in? Other systems' lowest rungs (German
`FSK 0`, British `U`, US `G`) are positive statements that the film suits all ages, so this proposal
leaves them as they are.

## 3. Two levels

- **The household table (T2):** how this household reads ratings, set once: ratings to place first,
  then each system with the age it reads as, and the server's ladder named as the last resort.
- **A line per child (T1):** "up to 7, plus these exceptions". That is what the suggestion rules
  already use: within the line, *a bit above* up to two years over it, never above the child's cap.

## 4. Safety, said in the app

It changes **only what garfin suggests**. The server's caps and labels still decide what a child can
open: a title the server hides stays hidden whatever the table says. T1 says so under the section,
and T2 says so at the top.

## 5. Decided

1. **Both ways of tuning:** posters for the first setup, the ruler for changes later and for
   unplaced ratings.
2. ***A bit young*** puts the rating in the child's *a bit above* band, so it is suggested with that
   line rather than never.
3. **The per-child line is an age plus per-rating exceptions**, as in T1.
4. **An unplaced rating is left out of suggestions** until it is placed.
5. **The ruler's live line says plainly that titles can only be suggested:** "642 titles can be
   suggested for Nina" / « 642 titres peuvent être proposés pour Nina » (T4). Nothing is added to a
   child's profile by it; each suggestion still goes through *Add*, *Not now* or *Not for this
   child*.
6. **The table is kept on this phone**, like *Not now*. No export for now.
7. **Its own *Age ratings* section in Settings**, above *Suggestions* (T1).
8. **The posters ask only about ratings found in this library**, those with the most titles first,
   stopping at about ten answers.
