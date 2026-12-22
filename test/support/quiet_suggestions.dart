// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:garfin/models/suggestion.dart';
import 'package:garfin/providers/app_providers.dart';
import 'package:garfin/providers/suggestion_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// For a test that draws a `KidCard` about something other than suggestions:
/// phone preferences to read the films/series choice from, and a batch that
/// never arrives, so the card asks the server for nothing it did not ask for
/// before and the suggestions card isn't drawn. (An empty batch now draws the
/// card, with *Show suggestions*; that is tested in
/// `kid_suggestions_card_test.dart`.)
Future<List<Override>> quietSuggestions() async {
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    kidSuggestionsProvider.overrideWith((ref, request) => Completer<List<Suggestion>>().future),
  ];
}
