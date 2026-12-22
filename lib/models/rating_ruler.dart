// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

/// The ruler's layout (T4): each chip centred over its age, kept inside the
/// ruler, and lifted to the first row where it touches no other chip.
library;

/// A chip placed on the ruler: its left edge and its row, 0 nearest the axis.
typedef RulerSlot = ({double left, int row});

/// Lays out chips of [widths], centred at [centres], on a ruler [width] wide,
/// at least [gap] apart. Chips are taken left to right, so the layout reads
/// the same each time; the result is in the order given.
List<RulerSlot> layOutRuler({
  required List<double> centres,
  required List<double> widths,
  required double width,
  double gap = 6,
}) {
  final order = List<int>.generate(centres.length, (i) => i)
    ..sort((a, b) {
      final byCentre = centres[a].compareTo(centres[b]);
      return byCentre != 0 ? byCentre : a.compareTo(b);
    });
  final rowEnds = <double>[];
  final slots = List<RulerSlot>.filled(centres.length, (left: 0, row: 0));
  for (final i in order) {
    final w = widths[i];
    final left = (centres[i] - w / 2).clamp(0.0, (width - w).clamp(0.0, double.infinity));
    var row = rowEnds.indexWhere((end) => end + gap <= left);
    if (row < 0) {
      row = rowEnds.length;
      rowEnds.add(0);
    }
    rowEnds[row] = left + w;
    slots[i] = (left: left, row: row);
  }
  return slots;
}

/// The age at [x] on a ruler whose 0 is at [start] and 18 at [end], rounded
/// to a whole year and kept within 0–18.
int ageAt(double x, {required double start, required double end}) =>
    ((x - start) / (end - start) * 18).round().clamp(0, 18);

/// Where [age] sits on that ruler.
double xOfAge(int age, {required double start, required double end}) => start + age.clamp(0, 18) / 18 * (end - start);
