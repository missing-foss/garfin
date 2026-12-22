// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/rating_table.dart' show normalizeRatingName;
import '../models/suggestion.dart';

/// How long a *Not now* keeps a title out of a child's suggestions.
enum NotNowPeriod {
  threeMonths(3),
  sixMonths(6),
  oneYear(12);

  const NotNowPeriod(this.months);

  final int months;

  /// The day the title may come back, counted in calendar months from
  /// [from]. A day that does not exist in the target month (31 August plus
  /// six months) falls back to that month's last day, as `DateTime` would
  /// otherwise roll it into the month after.
  DateTime until(DateTime from) {
    final month = from.month + months;
    final year = from.year + (month - 1) ~/ 12;
    final m = (month - 1) % 12 + 1;
    final lastDay = DateTime.utc(year, m + 1, 0).day;
    final day = from.day > lastDay ? lastDay : from.day;
    return DateTime.utc(year, m, day, from.hour, from.minute);
  }
}

/// A parent's answer for one rating and one child: the poster question *Is
/// this OK for …?* (design `docs/design/rating-table.md` §2, §5).
enum RatingAnswer {
  /// Within the child's line, whatever age the rating reads as.
  yes,

  /// In the child's *a bit above* band: suggested with that line.
  bitYoung,

  /// Never suggested to this child.
  no,
}

/// What a parent set aside from a child's suggestions, on this phone.
///
/// **Kept on the phone, deliberately**, as the owner ruled. Measured on
/// 10.11.11 and 12.1: an administrator *can* store these in the child's own
/// Jellyfin display preferences, but anyone signed in as that child can then
/// read and clear them, *Not for this child* included. A second parent's phone
/// therefore starts with its own lists; anything actually given is a tag on the
/// server and the same for both.
///
/// Keyed by Jellyfin user id and item id, never by name, for the reason
/// `BirthYearStore` gives: a rename must not move a choice onto another title
/// or child.
class SuggestionChoicesStore {
  const SuggestionChoicesStore(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'suggest_';
  static String _notNowKey(String userId) => '${_prefix}not_now_$userId';
  static String _notForKey(String userId) => '${_prefix}not_for_$userId';
  static const _periodKey = '${_prefix}not_now_period';
  static String _kindsKey(String userId) => '${_prefix}kinds_$userId';
  static const _placedKey = '${_prefix}rating_places';
  static const _orderKey = '${_prefix}order';
  static const _titlesKey = '${_prefix}title_places';
  static String _lineKey(String userId) => '${_prefix}line_$userId';
  static String _answersKey(String userId) => '${_prefix}rating_answers_$userId';

  /// How this household reads ratings (the rating-table design, §3): a rating's name,
  /// normalized, and the age it reads as here. Read before the built-in table
  /// ([ratedAgeOf]). It names ratings, not ids, so it is the phone's and is
  /// kept across servers, like [period].
  Map<String, int> placedRatings() => _readMap(_placedKey);

  /// Places [rating] at [age] for this household.
  Future<void> placeRating(String rating, int age) async {
    final map = placedRatings()..[normalizeRatingName(rating)] = age;
    await _prefs.setString(_placedKey, jsonEncode(map));
  }

  /// Puts [rating] back to the built-in table's reading, or to *unplaced*.
  Future<void> unplaceRating(String rating) async {
    final map = placedRatings()..remove(normalizeRatingName(rating));
    await _prefs.setString(_placedKey, jsonEncode(map));
  }

  /// Single titles this household placed (design §2b, T5): an item's id and
  /// the age it reads as here, whatever its rating says, for every child.
  /// Read before the placed ratings. Item ids are a server's, so unlike
  /// [placedRatings] these go with [clearAll].
  Map<String, int> placedTitles() => _readMap(_titlesKey);

  /// Places the title [itemId] at [age] for this household.
  Future<void> placeTitle(String itemId, int age) async {
    final map = placedTitles()..[itemId] = age;
    await _prefs.setString(_titlesKey, jsonEncode(map));
  }

  /// Puts the title [itemId] back to its rating's reading.
  Future<void> unplaceTitle(String itemId) async {
    final map = placedTitles()..remove(itemId);
    await _prefs.setString(_titlesKey, jsonEncode(map));
  }

  /// The age [userId]'s suggestions stay within (*Up to N*, T1), when the
  /// parent set one; null means the age from the birth year.
  int? lineFor(String userId) => _prefs.getInt(_lineKey(userId));

  Future<void> setLine(String userId, int? age) =>
      age == null ? _prefs.remove(_lineKey(userId)) : _prefs.setInt(_lineKey(userId), age);

  /// [userId]'s exceptions: each rating's name, normalized, and the answer
  /// given for it.
  Map<String, RatingAnswer> ratingAnswers(String userId) {
    final out = <String, RatingAnswer>{};
    for (final e in _readMap(_answersKey(userId)).entries) {
      if (e.value >= 0 && e.value < RatingAnswer.values.length) out[e.key] = RatingAnswer.values[e.value];
    }
    return out;
  }

  /// Records [answer] for [rating] and [userId]; null removes the exception.
  Future<void> setRatingAnswer(String userId, String rating, RatingAnswer? answer) async {
    final map = _readMap(_answersKey(userId));
    final key = normalizeRatingName(rating);
    if (answer == null) {
      map.remove(key);
    } else {
      map[key] = answer.index;
    }
    await _prefs.setString(_answersKey(userId), jsonEncode(map));
  }

  /// Films, series or both, per child; films and series together unless the
  /// parent chose otherwise on the child's card.
  SuggestionKinds kinds(String userId) {
    final stored = _prefs.getString(_kindsKey(userId));
    return SuggestionKinds.values.firstWhere((k) => k.name == stored, orElse: () => SuggestionKinds.both);
  }

  Future<void> setKinds(String userId, SuggestionKinds value) => _prefs.setString(_kindsKey(userId), value.name);

  NotNowPeriod get period {
    final stored = _prefs.getString(_periodKey);
    return NotNowPeriod.values.firstWhere((p) => p.name == stored, orElse: () => NotNowPeriod.threeMonths);
  }

  Future<void> setPeriod(NotNowPeriod value) => _prefs.setString(_periodKey, value.name);

  /// The order a batch lists the kinds of suggestion in, as the parent set
  /// it in Settings; [defaultSuggestionOrder] until then, or if what is
  /// stored doesn't name each kind exactly once. The phone's, like [period].
  List<SuggestionGroup> get suggestionOrder {
    final stored = _prefs.getStringList(_orderKey);
    if (stored == null) return defaultSuggestionOrder;
    final order = [for (final name in stored) ...SuggestionGroup.values.where((g) => g.name == name)];
    final complete = order.length == SuggestionGroup.values.length && order.toSet().length == order.length;
    return complete ? List.unmodifiable(order) : defaultSuggestionOrder;
  }

  Future<void> setSuggestionOrder(List<SuggestionGroup> order) =>
      _prefs.setStringList(_orderKey, [for (final g in order) g.name]);

  /// Item ids set aside for [userId] with *Not now*, each with the moment it
  /// may come back. Entries already past are left out, so a caller never has
  /// to compare dates itself.
  Map<String, DateTime> notNow(String userId, {required DateTime now}) {
    final out = <String, DateTime>{};
    for (final entry in _readMap(_notNowKey(userId)).entries) {
      final until = DateTime.fromMillisecondsSinceEpoch(entry.value, isUtc: true);
      if (until.isAfter(now)) out[entry.key] = until;
    }
    return out;
  }

  /// Sets [itemId] aside for [userId] for the current [period]; returns when
  /// it may come back.
  Future<DateTime> putNotNow(String userId, String itemId, {required DateTime now}) async {
    final until = period.until(now.toUtc());
    final map = _readMap(_notNowKey(userId))
      // Expired entries are dropped on every write, so the list never grows
      // with titles that have long since come back.
      ..removeWhere((_, ms) => ms <= now.millisecondsSinceEpoch);
    map[itemId] = until.millisecondsSinceEpoch;
    await _prefs.setString(_notNowKey(userId), jsonEncode(map));
    return until;
  }

  /// Undoes a *Not now*.
  Future<void> clearNotNow(String userId, String itemId) async {
    final map = _readMap(_notNowKey(userId))..remove(itemId);
    await _prefs.setString(_notNowKey(userId), jsonEncode(map));
  }

  /// Item ids never to suggest to [userId], in the order they were set aside.
  List<String> notFor(String userId) {
    final raw = _prefs.getStringList(_notForKey(userId));
    return raw == null ? const [] : List.unmodifiable(raw);
  }

  Future<void> putNotFor(String userId, String itemId) async {
    final list = [...notFor(userId)];
    if (list.contains(itemId)) return;
    list.add(itemId);
    await _prefs.setStringList(_notForKey(userId), list);
  }

  /// Undo from the toast, or from Settings: the title may be suggested again.
  /// It is not given.
  Future<void> clearNotFor(String userId, String itemId) async {
    final list = [...notFor(userId)]..remove(itemId);
    await _prefs.setStringList(_notForKey(userId), list);
  }

  /// The children with at least one title set aside for good, for Settings.
  Set<String> childrenWithNotFor() => {
    for (final key in _prefs.getKeys())
      if (key.startsWith('${_prefix}not_for_') && (_prefs.getStringList(key)?.isNotEmpty ?? false))
        key.substring('${_prefix}not_for_'.length),
  };

  /// Forgets every choice, keeping the period and the household's placed
  /// ratings (the phone's, not a server's). For sign-out and switching
  /// servers: user and item ids are per server.
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix) && k != _periodKey && k != _placedKey);
    for (final key in keys.toList(growable: false)) {
      await _prefs.remove(key);
    }
  }

  Map<String, int> _readMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final e in decoded.entries)
          if (e.key is String && e.value is int) e.key as String: e.value as int,
      };
    } on FormatException {
      return {};
    }
  }
}
