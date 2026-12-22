// SPDX-FileCopyrightText: 2026 missing-foss
//
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/active_session.dart';
import '../models/authentication_result.dart';
import '../models/country_lookup.dart';
import '../models/dto_json.dart';
import '../models/jellyfin_user.dart';
import '../models/library_filters.dart';
import '../models/library_item.dart';
import '../models/library_page.dart';
import '../models/media_library.dart';
import '../models/parental_rating.dart';
import '../models/quick_connect.dart';
import 'device_identity.dart';
import 'jellyfin_exception.dart';
import 'media_browser_auth.dart';
import 'session_signals.dart';

/// The Jellyfin HTTP surface Garfin needs to sign in.
///
/// This is the only place in the app that speaks HTTP for authentication.
/// Widgets never call it directly — they go through the providers, which go
/// through `AuthRepository` (`docs/ENGINEERING.md` § Conventions).
///
/// Every method converts `DioException` into [JellyfinException] on the way
/// out, so nothing above this layer has to know about dio and nothing below it
/// can leak a URI with a `?secret=` in it into an error a caller might log.

/// The search half of a library query, built once for every caller.
///
/// **Two queries carry these filters, and they must carry the same ones.** The
/// grid asks `/Items` for a page; the tagged count asks `/Items` for a total
/// that is then *subtracted* from the grid's. A filter on one side and not the
/// other subtracts one population from a different one, and the answer looks
/// perfectly reasonable (#81). Two literal copies of a three-branch condition
/// is how that happens, so there is one copy.
///
/// Which parameter goes out depends on the scope, and each is measured on
/// **both** 10.11.11 and 12.0.0:
///
/// - `searchTerm` — substring, title only, case- and accent-insensitive.
///   **On a stock server.** A server-side search plugin (Meilisearch is one)
///   replaces this for every client: measured on a 12.0.0 server running one,
///   it matched words in any order, read plot summaries, and dropped trailing
///   words to fill the page. `docs/JELLYFIN-API.md` § *A search plugin
///   replaces all of this* has how to recognise one from outside.
/// - `person` — **exact match**, and matches every credit: cast and crew
///   alike. `personTypes` would narrow it to actors but is *ignored* on
///   10.11.11 and *applied* on 12.0.0, so it is deliberately never sent and
///   the two versions behave identically.
/// - `studios` — exact match. Takes `|` and answers 0 to a comma, like
///   `genres` and `tags`; only one value is ever sent here, so no delimiter
///   reaches the wire, but the next person to add multi-select needs the pipe.
///
/// Both exact-match parameters take the name `/Search/Hints` resolved, never
/// what the parent typed: `person=Tautou` returns nothing where
/// `person=Audrey Tautou` returns the film.
Map<String, dynamic> searchQueryParameters(LibraryFilters filters) {
  if (!filters.hasSearch) return const {};
  switch (filters.searchScope) {
    case SearchScope.title:
      // Trimmed and omitted when empty, because whitespace is not a search --
      // the server returns the whole library for it.
      return {'searchTerm': filters.searchTerm!.trim()};
    case SearchScope.castAndCrew:
      final name = filters.resolvedSearchValue;
      return name == null || name.isEmpty ? const {} : {'person': name};
    case SearchScope.studio:
      final name = filters.resolvedSearchValue;
      return name == null || name.isEmpty ? const {} : {'studios': name};
  }
}

class JellyfinApi {
  JellyfinApi(this._dio);

  final Dio _dio;

  String get baseUrl => _dio.options.baseUrl;

  /// Whether the server offers Quick Connect.
  ///
  /// False hides the tab rather than letting `Initiate` fail — a disabled
  /// feature should not look like a broken one.
  Future<bool> quickConnectEnabled() => _call(() async {
    final response = await _dio.get<dynamic>('/QuickConnect/Enabled');
    // The endpoint answers a bare JSON boolean. Some proxies hand it back
    // as the string "true"; accept both rather than reading a stray quote
    // as "Quick Connect is off".
    final data = response.data;
    if (data is bool) return data;
    return data.toString().trim().toLowerCase() == 'true';
  });

  /// Starts a pairing and returns the six-digit code plus the secret.
  ///
  /// **POST, not GET.** `docs/JELLYFIN-API.md` and issue #17 both say
  /// `GET /QuickConnect/Initiate`, and measured against 10.11.11 the GET does
  /// still answer 200 — but the server's own `/api-docs/openapi.json` lists
  /// **only** `post` for this route. GET is an undocumented survivor, so it is
  /// the one that can disappear in a point release. POST is the contract.
  ///
  /// The `Authorization` header matters here even though the call is anonymous:
  /// measured, the server echoes `DeviceId`, `DeviceName`, `AppName` and
  /// `AppVersion` straight back out of it, which is what the user sees when
  /// they are asked to approve the code.
  ///
  /// The caller owns the secret's lifetime and must not persist it — see
  /// [QuickConnectInitiation] and `QuickConnectSession`, which is what actually
  /// holds it.
  Future<QuickConnectInitiation> initiateQuickConnect({CancelToken? cancelToken}) => _call(
    () async {
      final response = await _dio.post<dynamic>('/QuickConnect/Initiate', cancelToken: cancelToken);
      return QuickConnectInitiation.fromJson(_asMap(response.data));
    },
    // A 401 here is not "wrong credentials" — measured, the server answers
    // 401 "Quick connect is disabled" when the feature is off. That happens
    // when it is switched off between the `Enabled` probe and this call, and
    // telling the user their password was wrong would send them off fixing
    // the wrong thing. A missing route means the same to them: no Quick
    // Connect on this server, use the password tab.
    remap: const {
      JellyfinErrorKind.unauthorized: JellyfinErrorKind.quickConnectUnavailable,
      JellyfinErrorKind.notFound: JellyfinErrorKind.quickConnectUnavailable,
    },
  );

  /// One poll of the pairing's state.
  ///
  /// Measured on 10.11.11: an unknown secret answers `404 "Unknown secret"`,
  /// and the feature being switched off mid-pairing answers
  /// `401 "Quick connect is disabled"`. Those are different sentences to the
  /// user — "ask for a new code" against "use a password instead" — so they map
  /// to different kinds rather than to a generic failure.
  Future<QuickConnectStatus> quickConnectStatus(String secret, {CancelToken? cancelToken}) => _call(
    () async {
      final response = await _dio.get<dynamic>(
        '/QuickConnect/Connect',
        queryParameters: {'secret': secret},
        cancelToken: cancelToken,
      );
      return QuickConnectStatus.fromJson(_asMap(response.data));
    },
    remap: const {
      JellyfinErrorKind.notFound: JellyfinErrorKind.quickConnectExpired,
      JellyfinErrorKind.unauthorized: JellyfinErrorKind.quickConnectUnavailable,
    },
  );

  /// Trades an approved secret for an access token.
  Future<AuthenticationResult> authenticateWithQuickConnect(String secret, {CancelToken? cancelToken}) => _call(
    () async {
      final response = await _dio.post<dynamic>(
        '/Users/AuthenticateWithQuickConnect',
        data: {'Secret': secret},
        cancelToken: cancelToken,
      );
      return AuthenticationResult.fromJson(_asMap(response.data));
    },
    // Measured: trading a secret that has not been approved yet answers
    // 404. That should not happen — the poll gates this call — but if the
    // pairing is raced or the secret has aged out, "ask for a new code" is
    // the right thing to say.
    remap: const {
      JellyfinErrorKind.notFound: JellyfinErrorKind.quickConnectExpired,
      JellyfinErrorKind.unauthorized: JellyfinErrorKind.quickConnectUnavailable,
    },
  );

  /// Approves a Quick Connect code **on another user's behalf** (#40).
  ///
  /// The parent types the six digits their child's device is showing, Garfin
  /// approves it as the administrator, and the child's device exchanges its own
  /// secret for a token belonging to the **child**. Measured on 10.11.11: the
  /// resulting session is the child's, `IsAdministrator: false`, and no password
  /// is typed on the child's device — one the child need never be told.
  ///
  /// **`userId` is the whole feature, and the privilege boundary is the
  /// server's.** A non-admin token pointing `userId` at an administrator is
  /// refused with **403**; the same token approving for itself succeeds. Garfin
  /// does not re-implement that check, because a check it implemented would be
  /// the one that could be wrong.
  ///
  /// This is not a policy write. `Authorize` mints a session; ground rule 8 is
  /// about `POST /Users/{id}/Policy` and its full-object replace, and none of
  /// that risk is in play here.
  ///
  /// **Garfin never sees the secret.** Only the requesting device holds it,
  /// which is also why nothing can be shown about the device being approved —
  /// see the failure map below and `docs/JELLYFIN-API.md`.
  Future<void> approveQuickConnect({required String code, required String userId}) {
    // **`Authorize` fails open to the approving administrator.** Measured on
    // 10.11.11, and it is the reason this guard exists rather than a general
    // validator:
    //
    //     userId=<child>       -> 200, the device gets the CHILD's session
    //     userId=<all zeroes>  -> 200, the device gets the ADMIN's session
    //     userId omitted       -> 200, the device gets the ADMIN's session
    //     userId=              -> 200, the device gets the ADMIN's session
    //
    // No error in any of those, and `JellyfinUser.fromJson` defaults a missing
    // `Id` to the empty string — so one malformed `/Users` row would turn a
    // child's card into a button that hands an administrator session to the
    // tablet, while the sheet says the child was signed in.
    //
    // This is not re-implementing the server's privilege check: that check is
    // the 403 a non-admin gets, and it stays the server's. This is declining to
    // send a request whose meaning Garfin does not intend. Same family as
    // `fullItem` comparing the id it got back with the one it asked for — the
    // all-zero GUID again, on a route that mints sessions instead of returning
    // a folder.
    final trimmed = userId.trim();
    if (trimmed.isEmpty || trimmed.replaceAll('-', '').replaceAll('0', '').isEmpty) {
      return Future.error(
        const JellyfinException(
          JellyfinErrorKind.unusableUserId,
          message: 'refusing to approve without a usable user id',
        ),
      );
    }

    return _call(
      () async {
        await _dio.post<dynamic>(
          '/QuickConnect/Authorize',
          // `trimmed`, not `userId`: the value that was checked and the value
          // that goes out should be the same thing. Whitespace here could
          // only ever produce a server-side 400 — never the fail-open above —
          // but a guard that validates one string and sends another is the
          // shape the next bug takes.
          queryParameters: <String, dynamic>{'code': code, 'userId': trimmed},
        );
      },
      // Measured on 10.11.11, each case on its **own fresh code**:
      //
      //     a code nobody asked for            -> 404
      //     a well-formed but absent user id   -> 400
      //     the same code twice                -> 500
      //
      // An earlier reading of this said the last two both answered 500. That
      // was a confounded measurement — the absent-user case reused a code
      // that a previous step had already spent, so the 500 came from the
      // code, not the id. The UI still offers "it may already have been used"
      // as a reason to check rather than asserting it, because a 500 has no
      // other documented meaning here; the difference is that the doc no
      // longer claims the server cannot tell them apart.
      remap: const {
        JellyfinErrorKind.notFound: JellyfinErrorKind.quickConnectExpired,
        JellyfinErrorKind.unauthorized: JellyfinErrorKind.quickConnectUnavailable,
      },
    );
  }

  /// The password fallback.
  Future<AuthenticationResult> authenticateByName({required String username, required String password}) =>
      _call(() async {
        final response = await _dio.post<dynamic>(
          '/Users/AuthenticateByName',
          // `Pw` is the field Jellyfin reads. `Password` also exists and is the
          // legacy SHA-1 form — sending it would downgrade the exchange.
          data: {'Username': username, 'Pw': password},
        );
        return AuthenticationResult.fromJson(_asMap(response.data));
      });

  /// The user behind the token currently attached by the interceptor.
  ///
  /// Used to re-check `Policy.IsAdministrator` when a stored session is
  /// restored: rights can be taken away on the server between two launches, and
  /// ground rule 7 is about the account Garfin is *using*, not only the one it
  /// signed in with.
  Future<JellyfinUser> currentUser() => _call(() async {
    final response = await _dio.get<dynamic>('/Users/Me');
    return JellyfinUser.fromJson(_asMap(response.data));
  });

  /// Every user on the server, with their policy.
  ///
  /// Measured on 10.11.11: this answers **200 with every user's `Policy`
  /// populated even for a non-admin token** — there is no 403. So nothing here
  /// can be relied on to catch a wrong account; ground rule 7's check at
  /// sign-in is the only thing standing between one and a Kids screen that
  /// looks entirely functional.
  Future<List<JellyfinUser>> users() => _call(() async {
    final response = await _dio.get<dynamic>('/Users');
    final data = response.data;
    if (data is! List) {
      throw const JellyfinException(JellyfinErrorKind.server, message: 'unexpected response shape');
    }
    return data.whereType<Map<String, dynamic>>().map(JellyfinUser.fromJson).toList(growable: false);
  });

  /// The server's parental rating ladder for this install's locale.
  ///
  /// Fetched, never hardcoded — the list differs by locale, and entry zero has
  /// no `Value`. See [ParentalRatingLadder].
  Future<ParentalRatingLadder> parentalRatings() => _call(() async {
    final response = await _dio.get<dynamic>('/Localization/ParentalRatings');
    final data = response.data;
    if (data is! List) {
      throw const JellyfinException(JellyfinErrorKind.server, message: 'unexpected response shape');
    }
    return ParentalRatingLadder.fromJson(data);
  });

  /// The server's country list: the two-letter codes it recognises, and the
  /// code for each country name it knows.
  ///
  /// Two uses. The item sheet turns an item's `ProductionLocations` names into
  /// flags through it — see [CountryLookup]. And the codes are **what tells a
  /// certification prefix from a rating rung.** An
  /// `OfficialRating` is a bare string, and some of them name a system —
  /// `FR-12`, `SE-BTL` — while most do not. Reading any `XX-` as a country is
  /// wrong twice over: measured 2026-09-17 on 12.1.0, **48 of the US ladder's
  /// 56 rungs are hyphenated** (`TV-G`, `TV-PG-D`, and `PG-13` itself), so that
  /// rule calls them Tuvalu and Papua New Guinea, and `NR-17` would be Nauru.
  ///
  /// `GET /Localization/Countries` answers 140 entries and contains `FR`, `SE`,
  /// `PT`, `US` and `DE` — and **not** `TV`, `PG` or `NR`. So the server itself
  /// settles the question rather than a table shipped in here. See
  /// `docs/JELLYFIN-API.md` § Which certification system a rating names.
  Future<CountryLookup> countries() => _call(() async {
    final response = await _dio.get<dynamic>('/Localization/Countries');
    final data = response.data;
    if (data is! List) {
      throw const JellyfinException(JellyfinErrorKind.server, message: 'unexpected response shape');
    }
    return CountryLookup.fromRows(data.whereType<Map<String, dynamic>>());
  });

  /// The libraries [userId] can open.
  ///
  /// **Ask as the child, not once as the administrator.** Measured 2026-09-05
  /// on 10.11.11: a library both users can open has the same name and id for
  /// each, but the *set* differs — five libraries for the administrator, one
  /// for a child enabled on one. Re-measured on 12.1.0: the ids still match.
  /// See `docs/JELLYFIN-API.md` § Counting per library.
  Future<List<MediaLibrary>> libraries({required String userId}) => _call(() async {
    final response = await _dio.get<dynamic>('/UserViews', queryParameters: <String, dynamic>{'userId': userId});
    final items = readField(_asMap(response.data), 'Items');
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(MediaLibrary.fromJson)
        .whereType<MediaLibrary>()
        .toList(growable: false);
  });

  /// What one child can see inside one library.
  ///
  /// The same question [visibleItemCount] asks, narrowed by `parentId`, and it
  /// carries the same cost warning: the work tracks the **result set**, so a
  /// library a child can see a lot of is slower than one they can see little
  /// of. Each of these covers a subset of what the whole-library count covers,
  /// so an individual call is cheaper than that total while there are more of
  /// them — which is the argument for fetching them only when asked, not a
  /// measurement that doing so is fast.
  ///
  /// **`parentId` is honoured, not merely accepted** — measured 2026-09-05, a
  /// bogus or absent id answers **400** rather than the whole library. That is
  /// worth knowing here because `/Sessions` in this same API takes `userId` and
  /// ignores it, so "the filter was applied" is not an assumption this codebase
  /// gets to make for free.
  ///
  /// `IncludeItemTypes` matches [visibleItemCount] deliberately: the per-library
  /// numbers are shown beside that total, and a different filter would make
  /// them fail to add up for a reason nobody could see.
  /// [itemTypes] is the library's own — `Movie` for a movies library, `Series`
  /// for a tvshows one. Measured 2026-09-05 on 10.11.11: sending `Movie,Series`
  /// at every library regardless answered **0** for a music, book or home-video
  /// library that was not empty, because it asked each of them for something
  /// they cannot contain.
  Future<int> visibleItemCountIn({required String userId, required String libraryId, required String itemTypes}) =>
      _call(() async {
        final response = await _dio.get<dynamic>(
          '/Items',
          queryParameters: <String, dynamic>{
            'userId': userId,
            'parentId': libraryId,
            'Recursive': true,
            'Limit': 0,
            'IncludeItemTypes': itemTypes,
          },
        );
        return readInt(_asMap(response.data), 'TotalRecordCount') ?? 0;
      });

  /// How many items [userId] can see, **as the server counts them**.
  ///
  /// Ground rule 4: never compute visibility client-side. This asks the server
  /// twice — once as the admin for the total, once as the child — and lets it
  /// apply the policy, including the rating cap that silently overrides tags.
  /// `Limit=0` returns no items at all, just the count. **That makes the
  /// payload small, not the work** — this comment used to draw the second
  /// conclusion from the first and say it was "cheap enough to do per child",
  /// which was never measured and is false. Measured on 10.11.11: 19 ms when
  /// the child can see 1 title, 214 ms at 1000, 538 ms at 2000, and the same
  /// again for the administrator, who sees everything. The cost tracks the
  /// **result set**, so it grows as a parent shares more. See
  /// `docs/JELLYFIN-API.md` § Counting what a user can see.
  ///
  /// `Recursive=true` is required or the count covers only top-level items.
  Future<int> visibleItemCount({required String userId}) => _call(() async {
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'Recursive': true,
        'Limit': 0,
        // Folders and collections would inflate the number with things a
        // parent does not think of as "titles".
        'IncludeItemTypes': 'Movie,Series',
      },
    );
    return readInt(_asMap(response.data), 'TotalRecordCount') ?? 0;
  });

  /// Every age rating in the library [userId] sees, with how many films and
  /// series carry it, and how many carry none ([RatingCounts.unrated]). For
  /// the household's rating table (`docs/design/rating-table.md` §2).
  ///
  /// **One pass, a thousand titles a page, `OfficialRating` alone.** Measured
  /// on 10.11.11 and 12.4.0 with 620 films over 13 ratings: 146 ms and 66 ms
  /// in one page, against 450 ms for one count per rating (which also needs
  /// the rating list from `/Items/Filters` first). `/Items/Filters2` has no
  /// ratings. The counts matched the fixture exactly on both. See
  /// `docs/JELLYFIN-API.md` § Ratings in a library.
  Future<RatingCounts> ratingCounts({required String userId}) => _call(() async {
    final rated = <String, int>{};
    var unrated = 0;
    var start = 0;
    while (true) {
      final response = await _dio.get<dynamic>(
        '/Items',
        queryParameters: <String, dynamic>{
          'userId': userId,
          'Recursive': true,
          'IncludeItemTypes': 'Movie,Series',
          'Fields': 'OfficialRating',
          'EnableImages': false,
          'EnableUserData': false,
          'StartIndex': start,
          'Limit': ratingCountsPage,
        },
      );
      final items = _itemsOf(response.data);
      for (final item in items) {
        final name = item.officialRating?.trim() ?? '';
        if (name.isEmpty) {
          unrated++;
        } else {
          rated[name] = (rated[name] ?? 0) + 1;
        }
      }
      start += items.length;
      final total = readInt(_asMap(response.data), 'TotalRecordCount') ?? 0;
      // An empty page ends it too: a server that ignored StartIndex would
      // otherwise be read forever.
      if (items.isEmpty || start >= total) break;
    }
    return RatingCounts(rated: rated, unrated: unrated);
  });

  /// How many titles [ratingCounts] reads per request.
  static const ratingCountsPage = 1000;

  /// One page of the library, as a given user sees it.
  ///
  /// `Fields=Tags` is not optional: without it the `Tags` key is **absent**
  /// from every item, and the grid's whole shared/not-shared partition is
  /// computed from it. Measured on 10.11.11.
  ///
  /// [filters] are applied by the **server**. The delimiters are measured, not
  /// guessed, and they disagree with each other: `genres=` takes `|` and reads a
  /// comma as part of the value (`genres=Family,Comedy` answers **0**), while
  /// `years=` takes a comma and answers **400** to a pipe. `IncludeItemTypes`
  /// takes a comma. One wrong delimiter fails loudly and the other silently, so
  /// each is pinned by a test.
  Future<LibraryPage> libraryPage({
    required String userId,
    required int startIndex,
    required int limit,
    List<String> itemTypes = const ['Movie', 'Series', 'BoxSet'],
    LibraryFilters filters = const LibraryFilters(),
    int? maxParentalRating,
    // The grid's order is a setting; this is the one query it governs, and the
    // defaults are what every call sent before it existed.
    String sortBy = 'SortName',
    String sortOrder = 'Ascending',
  }) => _call(() async {
    // A search that resolved to nothing answers empty WITHOUT asking the
    // server. Letting it through would send a query carrying no person or
    // studio parameter at all -- `searchQueryParameters` has nothing to
    // add -- and the server would return the whole library. A name nobody
    // is credited under would then look identical to no search at all,
    // which is the one outcome this screen exists to prevent.
    if (filters.isImpossible) return const LibraryPage.empty();
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'Recursive': true,
        'StartIndex': startIndex,
        'Limit': limit,
        'IncludeItemTypes': (filters.type == null ? itemTypes : [filters.type!]).join(','),
        // Title, cast-and-crew or studio, decided by the scope and built
        // in one place so this query and the count subtracted from it
        // cannot drift. `Recursive` above is load-bearing for the title
        // case: without it the same query answers with folders, not films.
        ...searchQueryParameters(filters),
        if (filters.genre != null) 'genres': filters.genre,
        if (filters.decade != null) 'years': filters.decadeYears.join(','),
        // The child's cap goes out as the **number** from their policy.
        // Measured: `maxOfficialRating` accepts the numeric value as well
        // as a name, and this locale's ladder has five names sharing value
        // 0 — so a name would mean choosing one of them arbitrarily. It
        // also fails safe against the other measured behaviour: a value the
        // server cannot parse filters *nothing*, silently.
        if (filters.withinCap && maxParentalRating != null) 'maxOfficialRating': maxParentalRating,
        // `ChildCount` is **absent** without asking for it, the same way
        // `Tags` is. Measured on 10.11.11: `Fields=Tags` alone returns no
        // `ChildCount` at all, so `LibraryItem.childCount` was always null
        // and the collection count badge `docs/UI-SPEC.md` asks for — which
        // `library_tile.dart` guards on that field being non-null — had
        // never once rendered.
        //
        // `RecursiveItemCount` is absent on the same terms and is asked for
        // because `ChildCount` counts **one level down**: a two-season,
        // five-episode show reports `ChildCount: 2`, which as a badge would
        // read "2 titles". The recursive count is the 5. Measured to cost
        // nothing — mean of five runs, 21.6 ms without the field and
        // 18.9 ms with it, a difference that is noise and the wrong sign to
        // be a cost.
        //
        // `ProductionLocations` joins them for the detail view, on the same
        // terms: measured 2026-09-17 on 12.1.0, the key is **absent** from a
        // list row until it is asked for, while `RunTimeTicks` arrives
        // unasked whenever the item has media. So one of the two fields the
        // detail view wants is free and the other is a name in this list.
        //
        // `Genres` and `Studios` join them for #160 on the same terms —
        // measured 2026-09-18 on 12.1.0, both absent from a list row until
        // named here — while `CommunityRating` and `CriticRating` arrive
        // unasked.
        'Fields': _gridFields,
        'SortBy': sortBy,
        'SortOrder': sortOrder,
      },
    );
    final data = _asMap(response.data);
    final items = readField(data, 'Items');
    return LibraryPage(
      items: items is List
          ? items.whereType<Map<String, dynamic>>().map(LibraryItem.fromJson).toList(growable: false)
          : const [],
      totalRecordCount: readInt(data, 'TotalRecordCount') ?? 0,
      startIndex: startIndex,
    );
  });

  /// Titles that could be suggested to a child, before any are dropped.
  ///
  /// Asked as the **administrator** ([adminUserId]): the point is what the
  /// child cannot see yet. The child's cap goes out as the number from their
  /// policy, as in [libraryPage]; [parentId] narrows to one library the child
  /// can open. Newest first (`SortBy=DateCreated`), which the server honours;
  /// [limit] keeps the query small whatever the library's size.
  ///
  /// What the server does **not** do, measured 2026-11-15 on 10.11.11 and
  /// 12.1.0: `excludeTags` and `minDateCreated` are both
  /// **ignored** — every item came back — while `tags=` and
  /// `minCommunityRating` are applied. So "not tagged for this child" and
  /// "added in the last 30 days" are decided by the caller from `Tags` and
  /// `DateCreated`, both asked for here.
  ///
  /// [genres] goes out `|`-joined, the delimiter `genres=` takes (a comma
  /// answers 0, see [libraryPage]).
  Future<List<LibraryItem>> suggestionCandidates({
    required String adminUserId,
    required String parentId,
    required List<String> itemTypes,
    required int limit,
    int startIndex = 0,
    int? maxParentalRating,
    List<String> genres = const [],
    double? minCommunityRating,
  }) => _call(() async {
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': adminUserId,
        'parentId': parentId,
        'Recursive': true,
        'IncludeItemTypes': itemTypes.join(','),
        'Limit': limit,
        if (startIndex > 0) 'StartIndex': startIndex,
        'maxOfficialRating': ?maxParentalRating,
        if (genres.isNotEmpty) 'genres': genres.join('|'),
        'minCommunityRating': ?minCommunityRating,
        'Fields': '$_gridFields,DateCreated',
        'SortBy': 'DateCreated,SortName',
        'SortOrder': 'Descending',
      },
    );
    return _itemsOf(response.data);
  });

  /// What a child has watched or marked as a favourite, most recent first.
  ///
  /// Asked with the administrator's token and `userId=` the child: measured
  /// 2026-11-15 on 10.11.11 and 12.1.0, the server answers
  /// with the child's own `UserData` — the admin's plays do not leak in, and a
  /// child's token asking for the admin's answers 403. `filters=` takes one
  /// filter here, so played and favourites are two requests.
  Future<List<LibraryItem>> watchedOrFavourite({required String childUserId, required int limit}) => _call(() async {
    Future<List<LibraryItem>> ask(String filter, String sortBy) async {
      final response = await _dio.get<dynamic>(
        '/Items',
        queryParameters: <String, dynamic>{
          'userId': childUserId,
          'Recursive': true,
          'IncludeItemTypes': 'Movie,Series',
          'filters': filter,
          'Limit': limit,
          'Fields': 'Genres',
          'SortBy': sortBy,
          'SortOrder': 'Descending',
        },
      );
      return _itemsOf(response.data);
    }

    final played = await ask('IsPlayed', 'DatePlayed');
    final favourites = await ask('IsFavorite', 'DateCreated');
    final seen = <String>{};
    return [
      for (final item in [...played, ...favourites])
        if (seen.add(item.id)) item,
    ];
  });

  /// The genres present in this library, for the filter chip.
  ///
  /// Measured: this is an **index**, not a scan of the items — after writing
  /// genres onto items directly it answered empty until a library refresh ran,
  /// then listed them within five seconds. So an empty answer means "nothing
  /// indexed", which is not the same as "no genres", and the chip hides itself
  /// rather than claiming the library has none.
  Future<List<String>> genres({required String userId}) => _call(() async {
    final response = await _dio.get<dynamic>(
      '/Genres',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'Recursive': true,
        'IncludeItemTypes': 'Movie,Series',
        'SortBy': 'SortName',
      },
    );
    return _itemsOf(response.data).map((item) => item.name).where((name) => name.isNotEmpty).toList(growable: false);
  });

  /// Turns what a parent typed into the exact name `person=` / `studios=` need.
  ///
  /// **Both of those are exact-match, measured on 10.11.11 and 12.0.0**:
  /// `person=Tautou` returns nothing where `person=Audrey Tautou` returns the
  /// film. A parent types three letters, so the typed text can never go
  /// straight to the grid query in those modes — something has to resolve it,
  /// and this is that step.
  ///
  /// **`/Search/Hints` rather than `/Persons` or `/Studios`**, for two reasons
  /// that are worth keeping:
  ///
  /// - It is **typed**, so one call separates a person from a studio from a
  ///   title. The `ItemByName` routes need one call each and you must already
  ///   know which you wanted.
  /// - `/Persons` and `/Studios` are the `ItemByName` family, the one 12.0's
  ///   release notes call "restricted" without defining the word. `#125` found
  ///   no narrowing for `/Genres`, and `/Search/Hints` returned the same
  ///   answers on both versions here — but depending on the family we have
  ///   least confidence in, when a typed route answers the same question, is a
  ///   choice with nothing to recommend it.
  ///
  /// Returns null when nothing matches. **That is not "no filter"** — the
  /// caller must show an empty grid rather than drop the parameter, or a name
  /// nobody is credited under returns the whole library. `LibraryFilters`
  /// keeps those apart with `isImpossible`.
  ///
  /// The first hint of the right type wins. The server sorts them by its own
  /// relevance and this is a parent finding one film, not a disambiguation UI.
  Future<String?> resolveSearchName({required String userId, required String term, required SearchScope scope}) {
    final wanted = switch (scope) {
      SearchScope.castAndCrew => 'Person',
      SearchScope.studio => 'Studio',
      // Title needs no resolving -- the server takes the substring itself.
      SearchScope.title => null,
    };
    if (wanted == null || term.trim().isEmpty) return Future.value(null);
    return _call(() async {
      final response = await _dio.get<dynamic>(
        '/Search/Hints',
        queryParameters: <String, dynamic>{
          'userId': userId,
          'searchTerm': term.trim(),
          // Asked for explicitly rather than relying on the defaults, which
          // differ between the two versions this app supports.
          'includePeople': scope == SearchScope.castAndCrew,
          'includeStudios': scope == SearchScope.studio,
          'includeMedia': false,
          'includeGenres': false,
          'includeArtists': false,
        },
      );
      final hints = readField(_asMap(response.data), 'SearchHints');
      if (hints is! List) return null;
      for (final hint in hints.whereType<Map<String, dynamic>>()) {
        if (readString(hint, 'Type') != wanted) continue;
        final name = readString(hint, 'Name');
        if (name != null && name.isNotEmpty) return name;
      }
      return null;
    });
  }

  /// The production years present, which the Decade chip groups by ten.
  Future<List<int>> years({required String userId}) => _call(() async {
    final response = await _dio.get<dynamic>(
      '/Years',
      queryParameters: <String, dynamic>{'userId': userId, 'Recursive': true, 'SortBy': 'SortName'},
    );
    return _itemsOf(response.data).map((item) => int.tryParse(item.name)).whereType<int>().toList(growable: false);
  });

  /// The items named by [ids], as [userId] (the administrator) sees them:
  /// their names and posters, for the *Not for this child* list in Settings,
  /// which keeps ids only. An id the server no longer has is simply absent.
  ///
  /// No `Recursive`, as [visibleIds] explains: `ids=` is its own lookup.
  Future<List<LibraryItem>> itemsByIds({required String userId, required List<String> ids}) => _call(() async {
    if (ids.isEmpty) return const [];
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'ids': ids.join(','),
        'Limit': ids.length,
        'enableUserData': false,
      },
    );
    return _itemsOf(response.data);
  });

  /// Up to [limit] titles rated exactly [rating], in no set order, for the
  /// rating posters (`docs/design/rating-table.md` §2, T3).
  ///
  /// `OfficialRatings=` is matched **exactly and case-sensitively**, and
  /// several ratings would be `|`-joined: measured on 12.4.0, `TP` answered
  /// 120 of 120, `tp` and `TP,-12` answered 0, `TP|-12` 200. Only one is
  /// asked here, and the answer is filtered again by rating, so a server that
  /// ignored the filter shows no wrong poster: it shows none.
  Future<List<LibraryItem>> itemsRated({required String userId, required String rating, int limit = 6}) =>
      _call(() async {
        final response = await _dio.get<dynamic>(
          '/Items',
          queryParameters: <String, dynamic>{
            'userId': userId,
            'Recursive': true,
            'IncludeItemTypes': 'Movie,Series',
            'OfficialRatings': rating,
            'SortBy': 'Random',
            'Limit': limit,
            'Fields': _gridFields,
            'EnableUserData': false,
          },
        );
        return [
          for (final item in _itemsOf(response.data))
            if (item.officialRating?.trim() == rating) item,
        ];
      });

  /// Of [ids], the ones the server shows to [userId].
  ///
  /// **This is how visibility is decided, and it is the server deciding.**
  /// Ground rule 4 forbids working it out from the item's rating and the
  /// child's cap, which fails silently on unrated items, on a non-US ladder,
  /// and on anything hidden for a reason that is not the cap at all — a folder
  /// permission looks identical from here.
  ///
  /// Bounded by the page: `ids` is comma-delimited, so this asks about the
  /// twenty-odd items on screen rather than the whole library.
  ///
  /// **No `Recursive=true`, deliberately.** Every other `/Items` call here
  /// passes it, so its absence looks like an oversight — it is not. `ids=` is
  /// its own lookup and does not consult the recursion flag. Measured on
  /// 10.11.11 with items nested inside a library: three ids in, three back for
  /// the admin and two for a capped child, identical with and without it.
  ///
  /// Adding it would be harmless but would enshrine a wrong reason, and the
  /// failure it would appear to fix is worth knowing: had `ids=` needed
  /// recursion, this would return an empty set — a *successful* empty response,
  /// which the caller's fallback does not catch — and every labelled item on
  /// the grid would render as held back.
  Future<Set<String>> visibleIds({required String userId, required List<String> ids}) => _call(() async {
    if (ids.isEmpty) return <String>{};
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'ids': ids.join(','),
        'Limit': ids.length,
        // Nothing here is rendered — only membership is read — so ask for
        // as little as the endpoint will send.
        'enableImages': false,
        'enableUserData': false,
      },
    );
    final data = _asMap(response.data);
    final items = readField(data, 'Items');
    if (items is! List) return <String>{};
    return items
        .whereType<Map<String, dynamic>>()
        .map((item) => readString(item, 'Id') ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  });

  /// How many items carry [tag], as the server counts them.
  ///
  /// A library query, not a visibility computation — the same distinction
  /// ground rule 1 draws for the last-item warning. No cap enters into it.
  ///
  /// **[itemTypes] is load-bearing and its default must not be widened.**
  /// Measured on 10.11.11 (#53): a label written to one *series* is inherited
  /// by its seasons and episodes, which report it and are matched by `tags=`.
  /// One write to one six-episode series answers:
  ///
  ///     Movie,Series,BoxSet -> 1        Season -> 2
  ///     Episode             -> 6        no type filter -> 9
  ///
  /// This count is what ground rule 1's last-item hard warning is built on —
  /// the warning that stops a parent taking a label off the last item carrying
  /// it and leaving the child seeing *nothing*. Include `Episode` or `Season`
  /// and one series contributes nine instead of one, `count <= 1` stops being
  /// reachable in any library that has a series in it, and the warning silently
  /// never fires again. `test/tagged_item_count_test.dart` pins it.
  /// **[tags] go out as one `|`-joined query, never one request per tag.**
  /// Measured (§ *`tags=` takes `|`, not `,`*): `tags=a|b` is an OR, which is
  /// the server's own shortlist semantics, and a sum of two requests would
  /// double-count an item carrying both. A comma is not a separator — the
  /// whole string becomes one tag name and the count silently answers 0.
  ///
  /// [filters] and [maxParentalRating] default to none, which is what the
  /// last-item warning wants: that warning is about the **whole library**, and
  /// narrowing it to whatever the grid happens to be showing would let the
  /// warning miss the last tagged item because a genre chip was set.
  Future<int> taggedItemCount({
    required String userId,
    required List<String> tags,
    List<String> itemTypes = const ['Movie', 'Series', 'BoxSet'],
    LibraryFilters filters = const LibraryFilters(),
    int? maxParentalRating,
  }) => _call(() async {
    // Same short-circuit as the grid query, and it has to be the same:
    // this total is subtracted from that one. If the grid answers empty
    // and this answered a full-library count, the subtraction would go
    // negative on a search that simply found nobody.
    if (filters.isImpossible) return 0;
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'Recursive': true,
        'Limit': 0,
        'tags': tags.join('|'),
        'IncludeItemTypes': (filters.type == null ? itemTypes : [filters.type!]).join(','),
        // The same filters the grid's own query carries, because this
        // count is subtracted from that query's total (#81). A filter on
        // one side and not the other subtracts one population from a
        // different one, and the answer looks perfectly reasonable.
        ...searchQueryParameters(filters),
        if (filters.genre != null) 'genres': filters.genre,
        if (filters.decade != null) 'years': filters.decadeYears.join(','),
        if (filters.withinCap && maxParentalRating != null) 'maxOfficialRating': maxParentalRating,
      },
    );
    return readInt(_asMap(response.data), 'TotalRecordCount') ?? 0;
  });

  /// The ids of the items carrying any of [tags], at most [limit] of them.
  ///
  /// The other half of the last-item warning. [taggedItemCount] says how many
  /// items carry a label; when that is no more than a write touches, this says
  /// **which** — and the warning fires only if every one of them is being
  /// written. The same population as the count, whole library and no filters,
  /// so the two answers are about the same items.
  Future<List<String>> taggedItemIds({
    required String userId,
    required List<String> tags,
    required int limit,
    List<String> itemTypes = const ['Movie', 'Series', 'BoxSet'],
  }) => _call(() async {
    final response = await _dio.get<dynamic>(
      '/Items',
      queryParameters: <String, dynamic>{
        'userId': userId,
        'Recursive': true,
        'Limit': limit,
        'tags': tags.join('|'),
        'IncludeItemTypes': itemTypes.join(','),
      },
    );
    return _itemsOf(response.data).map((item) => item.id).toList(growable: false);
  });

  /// The server's version, from the one endpoint that answers without a token.
  ///
  /// Null when the field is absent. Read once at sign-in, for the log — see
  /// `isTestedServerVersion`.
  Future<String?> serverVersion() => _call(() async {
    final response = await _dio.get<dynamic>('/System/Info/Public');
    return readString(_asMap(response.data), 'Version');
  });

  /// Every BoxSet on the server, for the reverse index a sheet needs.
  ///
  /// **Every one, page by page** — one call per 500 sets (see [_everyPage]);
  /// the members come from [collectionMembers], the same way, per set.
  Future<List<LibraryItem>> collections({required String userId, int pageSize = _listingPage}) => _call(
    () => _everyPage(<String, dynamic>{
      'userId': userId,
      'Recursive': true,
      'IncludeItemTypes': 'BoxSet',
      'Fields': 'Tags,ChildCount',
      'SortBy': 'SortName',
      'SortOrder': 'Ascending',
    }, pageSize: pageSize),
  );

  /// What is inside a collection.
  ///
  /// Measured on 10.11.11: `userId` and `Recursive=true` change nothing here —
  /// `parentId` is its own lookup — but `Fields=Tags` is required exactly as it
  /// is elsewhere, and without it the `Tags` key is **absent** rather than
  /// empty, which would report every member as unlabelled.
  ///
  /// The rows carry `Name`, `ProductionYear` and `OfficialRating` unasked, so
  /// the "keep the set together?" dialog can list the other members with their
  /// ratings off this one query.
  ///
  /// **These rows are for reading only.** They are list results — 16 fields
  /// against 41 from a single-item `GET` on a BoxSet — and posting one back is
  /// the wipe ground rule 2 exists to prevent. Nothing in the write path
  /// accepts them; it takes ids. See [replaceItem].
  ///
  /// **Every member, page by page** — see [_everyPage]. A set's members are
  /// what a collection write labels, so a short list is a half-labelled set.
  Future<List<LibraryItem>> collectionMembers({
    required String userId,
    required String collectionId,
    int pageSize = _listingPage,
    String sortBy = 'SortName',
    String sortOrder = 'Ascending',
  }) => _call(
    () => _everyPage(<String, dynamic>{
      'userId': userId,
      'parentId': collectionId,
      // **The same fields the grid asks for, because these are the same
      // tiles.** `collection_screen.dart` renders members through
      // `LibraryGrid`, so a member is drawn by exactly the widget the
      // library grid uses — and a field absent here is a badge missing
      // there, silently, on a tile that has one two taps away.
      //
      // `Tags` alone was enough while only per-child state was drawn.
      // It stopped being enough the moment a count went on a tile: a
      // series inside a set lost its episode count, and a set inside a
      // set had been losing its "{count} titles" for longer than that.
      //
      // The detail head is the same lesson a third time: a film opened
      // from inside a set is drawn by the same sheet, and without
      // `ProductionLocations` here it said *Unknown* for a country it
      // had. So this is the grid's list, not a copy of it.
      'Fields': _gridFields,
      // Same tiles, same order as the grid they came from: browsing a set
      // is the library narrowed to one container, so a parent who chose
      // an order chose it here too.
      'SortBy': sortBy,
      'SortOrder': sortOrder,
    }, pageSize: pageSize),
  );

  /// One `Limit` of a listing that is read whole.
  static const _listingPage = 500;

  /// Every item an `/Items` listing has, not its first page.
  ///
  /// [collections] and [collectionMembers] used to ask for 500 and drop
  /// `TotalRecordCount`, so a set of 600 came back as 500 with nothing to say
  /// so — and a collection write labelled those 500, saw no failures, and
  /// marked the container: the half-labelled set `docs/DECISIONS.md`
  /// § Collections exists to prevent, made by the read path, silently.
  ///
  /// Pages by `StartIndex` until the items reach `TotalRecordCount`. Measured
  /// on 10.11.11 and 12.1 for both listings — a set's members by `parentId`,
  /// and the BoxSets themselves: pages of 2 over five members answered 2, 2,
  /// 1, then 0, `TotalRecordCount` 5 on every page, each member exactly once.
  ///
  /// **A listing that stops short throws** rather than returning what it has:
  /// an empty page before the total is reached means the server's answer
  /// changed under the read, and a partial membership is the one thing the
  /// write path must never be handed. The sheet already refuses to write a
  /// set whose membership could not be read.
  ///
  /// **So does one that stops advancing**: a page holding nothing new — the
  /// same items again, from something that ignores `StartIndex` — would
  /// otherwise be read until the duplicates reached the total, and hand over
  /// a membership made of repeats.
  Future<List<LibraryItem>> _everyPage(Map<String, dynamic> query, {required int pageSize}) async {
    final items = <LibraryItem>[];
    final seen = <String>{};
    // The first page's total, held to on every page after it.
    int? expected;
    var first = true;
    while (true) {
      final response = await _dio.get<dynamic>(
        '/Items',
        queryParameters: <String, dynamic>{...query, 'StartIndex': items.length, 'Limit': pageSize},
      );
      final page = _itemsOf(response.data);
      final total = readInt(_asMap(response.data), 'TotalRecordCount');
      // **A total that moves means the listing moved under the read.** A
      // member removed between two pages shifts every later one left: the
      // next page starts one item late and skips a member that still exists,
      // and the total drops by the same one — so "items reached the total"
      // holds on a membership one short, and nothing else would notice. Added
      // members shift the other way and repeat one. Either way the read is of
      // no single moment, and the write path must not be handed it.
      if (first) {
        expected = total;
        first = false;
      } else if (total != expected) {
        throw JellyfinException(
          JellyfinErrorKind.server,
          message: 'listing changed during the read: $expected then $total',
        );
      }
      final fresh = [
        for (final item in page)
          if (seen.add(item.id)) item,
      ];
      if (page.isNotEmpty && fresh.isEmpty) {
        throw JellyfinException(JellyfinErrorKind.server, message: 'listing did not advance past ${items.length}');
      }
      items.addAll(fresh);
      // No total at all: the page size is the only signal there is.
      if (total == null) {
        if (page.length < pageSize) return items;
        continue;
      }
      if (items.length >= total) return items;
      if (page.isEmpty) {
        throw JellyfinException(JellyfinErrorKind.server, message: 'listing stopped at ${items.length} of $total');
      }
    }
  }

  /// Every signed-in device the server knows about.
  ///
  /// **`userId` does not filter this.** Measured on 10.11.11:
  /// `/Sessions?userId={child}` answers with *every* session, the admin's
  /// included — another parameter that is accepted and ignored rather than
  /// rejected, like `ancestorIds` on `/Items`. So the caller filters by
  /// `UserId` itself, and a screen that trusted the parameter would show one
  /// child's card with somebody else's session under it.
  ///
  /// `activeWithinSeconds` **does** work, and is a recency filter rather than a
  /// liveness one: at 1 second the idle admin session drops out while the
  /// child's remains.
  Future<List<ActiveSession>> sessions() => _call(() async {
    final response = await _dio.get<dynamic>('/Sessions');
    final data = response.data;
    if (data is! List) {
      throw const JellyfinException(JellyfinErrorKind.server, message: 'unexpected response shape');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(ActiveSession.fromJson)
        .whereType<ActiveSession>()
        .toList(growable: false);
  });

  /// Puts a line of text on a session's screen.
  ///
  /// **A 204 means the server accepted it, not that anybody saw it.** Measured:
  /// this answers 204 against a session whose `SupportsRemoteControl` is false
  /// and which cannot display anything. The copy says what was sent.
  Future<void> sendSessionMessage({required String sessionId, required String text, required String header}) =>
      _call(() async {
        await _dio.post<dynamic>(
          '/Sessions/$sessionId/Message',
          data: <String, dynamic>{'Text': text, 'Header': header, 'TimeoutMs': 8000},
        );
      });

  /// Revokes the token this client sends: Garfin's own sign-out.
  ///
  /// Measured on 10.11.11 and 12.1: **204**, and that token answers **401**
  /// from then on — while a second token for the same account, from another
  /// device, keeps answering 200. So it ends this sign-in and no other. A
  /// second call with the dead token answers 401, as does one with none.
  Future<void> logout() => _call(() async {
    await _dio.post<dynamic>('/Sessions/Logout');
  });

  /// Asks a session to stop whatever it is playing.
  ///
  /// Same caveat as [sendSessionMessage]: 204 is acceptance, not compliance.
  Future<void> stopSessionPlayback({required String sessionId}) => _call(() async {
    await _dio.post<dynamic>('/Sessions/$sessionId/Playing/Stop');
  });

  /// Ends a session by revoking its device.
  ///
  /// Measured: the token goes from 200 to **401** and the session disappears
  /// from `/Sessions`. Keyed on the **device**, not the session id — an unknown
  /// id, session id or nonsense alike, answers **404** and ends nothing.
  ///
  /// **Not a policy write** — no full-object replace, so ground rule 8 is
  /// untouched, the same as the Quick Connect approval.
  ///
  /// It works on *any* device, including the one Garfin is running on:
  /// measured, an admin deleting its own device gets 204 and its very next
  /// request answers 401. The caller must never offer this for
  /// `DeviceIdentity.deviceId`.
  Future<void> endSession({required String deviceId}) => _call(() async {
    await _dio.delete<dynamic>('/Devices', queryParameters: <String, dynamic>{'id': deviceId});
  });

  /// The complete item, as the only legal source for a write.
  ///
  /// **Ground rule 2 starts here.** `POST /Items/{id}` replaces the whole
  /// object, so the thing posted back has to be the whole object. Measured on
  /// 10.11.11: this returns **52 fields with no `Fields` parameter** — asking
  /// for every field explicitly adds nothing — while a *list* query returns
  /// **19 of 52**, dropping `Overview`, `ProviderIds`, `Genres`, `People`,
  /// `Studios`, `Tags`, `Path`, `SortName` and 25 more.
  ///
  /// Posting a list result back is the wipe the rule exists to prevent. That is
  /// why nothing in the write path accepts an item object — see [replaceItem].
  ///
  /// **It also checks that the item it got back is the one it asked for**, which
  /// is not paranoia about a well-behaved endpoint. Measured on 10.11.11: a
  /// well-formed GUID that does not exist answers 404 — *except* the all-zero
  /// one, which answers **200 with the root "Media Folders" object**. A caller
  /// that trusted the status, or trusted that a JSON object came back, would
  /// then post the root folder's body to `/Items/00000…`. Comparing the `Id` is
  /// one line and it fails closed.
  ///
  /// **[itemId] must be canonical** — 32 hex digits, lower case, no dashes, as
  /// every id in this app is, because every one of them came out of a server
  /// response. Jellyfin accepts a dashed or upper-case GUID and answers with the
  /// canonical form, so the string comparison below would reject a *correct*
  /// item. That fails closed — a refused read, never a wrong write — but it
  /// would be a puzzling afternoon for whoever first hands this an id typed by
  /// hand or lifted out of a deep link.
  Future<Map<String, dynamic>> fullItem({required String userId, required String itemId}) => _call(() async {
    final response = await _dio.get<dynamic>('/Users/$userId/Items/$itemId');
    final item = _asMap(response.data);
    if (readString(item, 'Id') != itemId) {
      throw const JellyfinException(JellyfinErrorKind.notFound, message: 'the server answered with a different item');
    }
    return item;
  });

  /// Posts a complete item back.
  ///
  /// Takes the raw map deliberately, and never a typed model: a typed model is
  /// exactly how a field goes missing from a full-object replace. Whatever came
  /// back from [fullItem] goes back unchanged apart from the one key being
  /// altered, with **one exception: `Trickplay` is left out**.
  ///
  /// Jellyfin cannot read back its own `Trickplay`: measured on 10.11.11 and
  /// 12.4.0, an item that has trickplay images answers **500** to its own body
  /// and saves nothing. The key describes images the server made; an item
  /// update does not use it, and without it the write answers 204 and the item
  /// still has its `Trickplay` afterwards. Leave out no other key: a missing
  /// one is how a full-object replace wipes a field.
  ///
  /// Measured round-trip on 10.11.11 — `GET`, add one tag, `POST`, re-`GET`:
  /// 52 fields before and after, none lost, none gained, and only `Tags` and
  /// the server's own `Etag` different. Removal is symmetric.
  Future<void> replaceItem({required String itemId, required Map<String, dynamic> item}) => _call(() async {
    await _dio.post<dynamic>('/Items/$itemId', data: <String, dynamic>{...item}..remove('Trickplay'));
  });

  /// Asks the server to re-read an item's metadata after a write.
  ///
  /// Settings → Labels → *refresh metadata after write*, and it is optional
  /// because it is slow, not because it is risky — **as long as it stays this
  /// exact call**. Measured on 10.11.11:
  ///
  /// | call | Garfin's tag |
  /// |---|---|
  /// | `Refresh?metadataRefreshMode=FullRefresh` | **survives** |
  /// | the same, plus `replaceAllMetadata=true` | **wiped** |
  ///
  /// So the dangerous parameter is not a flag on this method, not a default,
  /// and not reachable from a caller: it is absent. A refresh that deleted the
  /// label the write had just created would be the app undoing its own work,
  /// silently, and the only sign would be a child who cannot see the film they
  /// were just given.
  Future<void> refreshItem({required String itemId}) => _call(() async {
    await _dio.post<dynamic>(
      '/Items/$itemId/Refresh',
      queryParameters: <String, dynamic>{'metadataRefreshMode': 'FullRefresh'},
    );
  });

  /// Runs one call, converting dio's exception into Garfin's.
  ///
  /// [remap] lets an endpoint say what a status code means *there*. The same
  /// 401 is "wrong password" on `AuthenticateByName` and "Quick Connect is
  /// switched off" on the Quick Connect routes, and the user needs to be told
  /// the second one, not the first.
  Future<T> _call<T>(Future<T> Function() body, {Map<JellyfinErrorKind, JellyfinErrorKind>? remap}) async {
    try {
      return await body();
    } on DioException catch (error) {
      final mapped = JellyfinException.fromDio(error);
      final remapped = remap?[mapped.kind];
      return Future.error(remapped == null ? mapped : JellyfinException(remapped, message: mapped.message));
    }
  }

  /// The fields every tile asks for, shared by the grid and a set's members
  /// because both are drawn by the same tile and open the same sheet.
  static const _gridFields = 'Tags,ChildCount,RecursiveItemCount,ProductionLocations,Genres,Studios';

  /// The `Items` array of a list response, as models.
  static List<LibraryItem> _itemsOf(dynamic data) {
    final items = readField(_asMap(data), 'Items');
    if (items is! List) return const [];
    return items.whereType<Map<String, dynamic>>().map(LibraryItem.fromJson).toList(growable: false);
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    // A body that is not the JSON object we expected means we are talking to
    // something that is not this endpoint — a captive portal, a reverse proxy
    // error page, or a different product entirely.
    throw const JellyfinException(JellyfinErrorKind.server, message: 'unexpected response shape');
  }
}

/// Builds a [JellyfinApi] against a given server, wiring the one auth
/// interceptor.
///
/// A factory rather than a single long-lived client because the server address
/// is not known until the user types it, and it can change afterwards from
/// Settings.
class JellyfinApiFactory {
  const JellyfinApiFactory({
    required this.identity,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 20),
    this.adapter,
    this.signals,
  });

  final DeviceIdentity identity;

  /// Told about every authenticated call's 2xx and 401; see [SessionSignals].
  /// Null in tests that are not about the session.
  final SessionSignals? signals;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  /// Replaces dio's transport.
  ///
  /// Exists so tests can drive the real client — interceptor, query building,
  /// parsing and error mapping — against scripted responses instead of stubbing
  /// [JellyfinApi] itself. Stubbing the API class would leave exactly the layer
  /// the ground rules live in untested: whether the `Authorization` header is
  /// attached once, and whether the Quick Connect secret goes where it should.
  @visibleForTesting
  final HttpClientAdapter? adapter;

  JellyfinApi create({required String baseUrl, TokenReader? readToken}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        // Jellyfin answers JSON everywhere Garfin looks. Being explicit stops a
        // reverse proxy content-negotiating us into XML.
        headers: const {'Accept': 'application/json'},
        responseType: ResponseType.json,
        // A 30x is reported, never followed: see `JellyfinErrorKind.moved`.
        followRedirects: false,
      ),
    );
    if (adapter != null) dio.httpClientAdapter = adapter!;
    dio.interceptors.add(MediaBrowserAuthInterceptor(identity: identity, readToken: readToken ?? () => null));
    // Only where a token is sent: a 401 without one is a wrong password.
    if (readToken != null && signals != null) {
      dio.interceptors.add(SessionSignalInterceptor(signals!));
    }
    return JellyfinApi(dio);
  }
}

/// The age ratings in a library: each rating's name as the server gives it,
/// with how many titles carry it, and how many carry none.
class RatingCounts {
  const RatingCounts({required this.rated, required this.unrated});

  final Map<String, int> rated;
  final int unrated;
}
