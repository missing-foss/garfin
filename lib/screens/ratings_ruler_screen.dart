// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../models/age_suitability.dart';
import '../models/auth_session.dart';
import '../models/household_ratings.dart';
import '../models/kid_summary.dart';
import '../models/parental_rating.dart';
import '../models/rating_ruler.dart';
import '../models/rating_table.dart' show needsChildrensSign;
import '../providers/app_providers.dart';
import '../providers/kids_providers.dart';
import '../providers/library_providers.dart';
import '../providers/rating_providers.dart';
import '../repositories/suggestion_choices_store.dart';
import '../repositories/suggestions_repository.dart';
import '../widgets/adaptive_layout.dart';
import 'ratings_table_screen.dart';

/// *Ratings on a ruler* (T4, `docs/design/rating-table.md` §2): every rating
/// in the library as a chip over the age it reads as, with its title count.
/// A chip dragged along the ruler, or tapped, is placed at a new age; ratings
/// with no age wait apart until placed. The child's line is drawn across
/// it, and under it how many titles can be suggested to that child.
class RatingsRulerScreen extends ConsumerStatefulWidget {
  const RatingsRulerScreen({super.key, required this.session});

  final AuthSession session;

  @override
  ConsumerState<RatingsRulerScreen> createState() => _RatingsRulerScreenState();
}

class _RatingsRulerScreenState extends ConsumerState<RatingsRulerScreen> {
  String? _childId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = ref.watch(libraryRatingCountsProvider(widget.session));
    final ladder =
        ref.watch(parentalRatingLadderProvider(widget.session)).asData?.value ?? const ParentalRatingLadder.empty();
    final placed = ref.watch(placedRatingsProvider);
    final kids = ref.watch(kidsRosterProvider(widget.session)).asData?.value.shortlisted ?? const [];
    final kid = kids.where((k) => k.user.id == _childId).firstOrNull ?? kids.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ratingsRulerTitle)),
      body: ReadableList(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(l10n.ratingsRulerLead, style: theme.textTheme.bodyMedium),
          if (kids.length > 1) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final k in kids)
                  ChoiceChip(
                    key: Key('ruler-kid-${k.user.id}'),
                    label: Text(k.user.name),
                    selected: k.user.id == kid?.user.id,
                    onSelected: (_) => setState(() => _childId = k.user.id),
                  ),
              ],
            ),
          ],
          ...switch (counts) {
            AsyncData(:final value) => _body(
              context,
              table: householdTable(counts: value.rated, placed: placed, ladder: ladder),
              counts: value.rated,
              placed: placed,
              ladder: ladder,
              kid: kid,
            ),
            AsyncError() => [
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(l10n.ratingsLoadError, key: const Key('ruler-error')),
              ),
            ],
            _ => const [
              Padding(
                padding: EdgeInsets.only(top: 32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }

  List<Widget> _body(
    BuildContext context, {
    required Map<RatingGroup, List<HouseholdRatingRow>> table,
    required Map<String, int> counts,
    required Map<String, int> placed,
    required ParentalRatingLadder ladder,
    required KidFace? kid,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onRuler = [
      for (final MapEntry(key: group, value: rows) in table.entries)
        if (group != RatingGroup.toPlace)
          for (final row in rows) (row: row, placedHere: group == RatingGroup.placed),
    ];
    final anyOpen = onRuler.any((c) => needsChildrensSign(c.row.name, placed));
    final tray = table[RatingGroup.toPlace] ?? const [];

    // The child's line, read as the suggestions read it.
    int? line;
    int? cap;
    String? name;
    var answers = const <String, RatingAnswer>{};
    if (kid != null) {
      final store = ref.watch(suggestionChoicesStoreProvider);
      final birthYear = ref.watch(birthYearStoreProvider).read(kid.user.id);
      line =
          ref.watch(childRatingLineProvider(kid.user.id)).line ??
          (birthYear == null ? null : guaranteedAge(birthYear: birthYear, today: DateTime.now()));
      cap = kid.user.policy.maxParentalRating;
      name = kid.user.name;
      answers = store.ratingAnswers(kid.user.id);
    }

    return [
      const SizedBox(height: 16),
      _Ruler(
        chips: onRuler,
        open: {
          for (final c in onRuler)
            if (needsChildrensSign(c.row.name, placed)) c.row.name,
        },
        line: line,
        lineLabel: line == null || name == null ? null : l10n.ratingsRulerLine(name, line),
        onPlace: (rating, age) => ref.read(placedRatingsProvider.notifier).place(rating, age),
        onTap: (r) => _placeByDialog(r.row, placedHere: r.placedHere),
      ),
      if (anyOpen) ...[
        const SizedBox(height: 12),
        Text(l10n.ratingsOpenNote, key: const Key('ruler-open-note'), style: theme.textTheme.bodySmall),
      ],
      if (tray.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(
          l10n.ratingsNotPlaced,
          key: const Key('ruler-not-placed'),
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final row in tray)
              Draggable<HouseholdRatingRow>(
                data: row,
                feedback: _RatingChip(row: row, lifted: true),
                childWhenDragging: Opacity(opacity: 0.3, child: _RatingChip(row: row)),
                child: InkWell(
                  key: Key('ruler-tray-${row.name}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _placeByDialog(row),
                  child: _RatingChip(row: row, unplaced: true),
                ),
              ),
          ],
        ),
      ],
      if (name != null) ...[
        const SizedBox(height: 20),
        Text(
          line == null && cap == null
              ? l10n.ratingsRulerNoLine(name)
              : l10n.ratingsSuggestable(
                  suggestableTitles(
                    counts: counts,
                    answers: answers,
                    placed: placed,
                    ladder: ladder,
                    cap: cap,
                    age: line,
                  ),
                  name,
                ),
          key: const Key('ruler-live'),
          style: theme.textTheme.titleSmall,
        ),
      ],
    ];
  }

  Future<void> _placeByDialog(HouseholdRatingRow row, {bool placedHere = false}) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => PlaceRatingDialog(rating: row.name, age: row.age, canPutBack: placedHere),
    );
    if (chosen == null) return;
    final placed = ref.read(placedRatingsProvider.notifier);
    await (chosen == PlaceRatingDialog.putBack ? placed.unplace(row.name) : placed.place(row.name, chosen));
  }
}

typedef _OnRuler = ({HouseholdRatingRow row, bool placedHere});

/// The ruler itself: an axis from 0 to 18, the chips stacked over their ages
/// so none hides another, and the child's line. A chip dropped on it is
/// placed at the age under its centre.
class _Ruler extends StatelessWidget {
  const _Ruler({
    required this.chips,
    required this.open,
    required this.line,
    required this.lineLabel,
    required this.onPlace,
    required this.onTap,
  });

  final List<_OnRuler> chips;

  /// The names of open ratings not yet placed, drawn dashed.
  final Set<String> open;
  final int? line;
  final String? lineLabel;
  final Future<void> Function(String rating, int age) onPlace;
  final void Function(_OnRuler chip) onTap;

  static const _inset = 20.0, _rowHeight = 34.0, _axis = 30.0, _labelHeight = 26.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const start = _inset;
        final end = width - _inset;
        double x(int age) => xOfAge(age, start: start, end: end);
        final widths = [for (final c in chips) _RatingChip.widthOf(c.row, theme, textScaler)];
        final slots = layOutRuler(centres: [for (final c in chips) x(c.row.age!)], widths: widths, width: width);
        final rows = slots.fold<int>(0, (m, s) => s.row + 1 > m ? s.row + 1 : m);
        final height = _labelHeight + 8 + rows * _rowHeight + _axis;
        final axisTop = height - _axis;

        return DragTarget<HouseholdRatingRow>(
          onAcceptWithDetails: (details) {
            final box = context.findRenderObject()! as RenderBox;
            final local = box.globalToLocal(details.offset);
            // The age under the chip's centre, as it was drawn under the finger.
            final w = _RatingChip.widthOf(details.data, theme, textScaler);
            unawaited(onPlace(details.data.name, ageAt(local.dx + w / 2, start: start, end: end)));
          },
          builder: (context, candidates, _) => SizedBox(
            key: const Key('ruler'),
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: start,
                  right: width - end,
                  top: axisTop,
                  child: Container(height: 2, color: candidates.isEmpty ? scheme.outline : scheme.primary),
                ),
                for (var a = 0; a <= 18; a += 3) ...[
                  Positioned(
                    left: x(a),
                    top: axisTop,
                    child: Container(width: 1, height: 8, color: scheme.outline),
                  ),
                  Positioned(
                    left: x(a) - 12,
                    width: 24,
                    top: axisTop + 10,
                    child: Text(
                      a.toString(),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
                if (line != null) ...[
                  Positioned(
                    left: x(line!) - 1,
                    top: _labelHeight,
                    height: axisTop - _labelHeight,
                    child: Container(width: 2, color: scheme.primary),
                  ),
                  if (lineLabel != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: Align(
                        alignment: Alignment(((x(line!) / width) * 2 - 1).clamp(-1.0, 1.0), 0),
                        child: Container(
                          key: const Key('ruler-line'),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(6)),
                          child: Text(
                            lineLabel!,
                            style: theme.textTheme.labelMedium?.copyWith(color: scheme.onPrimary),
                          ),
                        ),
                      ),
                    ),
                ],
                for (final (i, c) in chips.indexed)
                  Positioned(
                    left: slots[i].left,
                    top: axisTop - 6 - (slots[i].row + 1) * _rowHeight + (_rowHeight - _RatingChip.height),
                    child: Draggable<HouseholdRatingRow>(
                      data: c.row,
                      feedback: _RatingChip(row: c.row, lifted: true),
                      childWhenDragging: Opacity(opacity: 0.3, child: _RatingChip(row: c.row)),
                      child: InkWell(
                        key: Key('ruler-chip-${c.row.name}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => onTap(c),
                        child: _RatingChip(row: c.row, open: open.contains(c.row.name)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A rating as a chip: its name, and how many titles carry it.
class _RatingChip extends StatelessWidget {
  const _RatingChip({required this.row, this.lifted = false, this.unplaced = false, this.open = false});

  final HouseholdRatingRow row;
  final bool lifted;
  final bool unplaced;

  /// An open rating not yet placed: drawn with a dashed outline, no fill.
  final bool open;

  static const height = 28.0;
  static const _padding = 8.0, _space = 4.0;

  static TextStyle? _nameStyle(ThemeData theme) => theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600);
  static TextStyle? _countStyle(ThemeData theme) => theme.textTheme.labelSmall;

  /// The chip's width, measured as it will be drawn, for the ruler to lay
  /// chips out before drawing them.
  static double widthOf(HouseholdRatingRow row, ThemeData theme, TextScaler scaler) {
    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    return measure(row.name, _nameStyle(theme)) +
        _space +
        measure(row.count.toString(), _countStyle(theme)) +
        2 * _padding +
        1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = open
        ? scheme.primary
        : unplaced
        ? scheme.onTertiaryContainer
        : scheme.onSecondaryContainer;
    final chip = Material(
      color: open
          ? Colors.transparent
          : unplaced
          ? scheme.tertiaryContainer
          : scheme.secondaryContainer,
      elevation: lifted ? 4 : 0,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(row.name, style: _nameStyle(theme)?.copyWith(color: fg)),
              const SizedBox(width: _space),
              Text(row.count.toString(), style: _countStyle(theme)?.copyWith(color: fg.withValues(alpha: 0.8))),
            ],
          ),
        ),
      ),
    );
    if (!open) return chip;
    return CustomPaint(
      key: Key('ruler-open-${row.name}'),
      foregroundPainter: _DashedOutline(color: scheme.primary),
      child: chip,
    );
  }
}

/// A dashed rounded outline, for an open rating's chip.
class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(8)));
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.color != color;
}
