// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Garfin';

  @override
  String get signInTitle => 'Connexion';

  @override
  String get serverStepTitle => 'Quel serveur ?';

  @override
  String get serverAddressLabel => 'Adresse du serveur';

  @override
  String get serverAddressHint => 'http://jellyfin.local:8096';

  @override
  String get serverAddressHelp => 'Garfin la retient, vous ne la tapez qu\'une fois.';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get changeServerLabel => 'Changer de serveur';

  @override
  String get signInMethodQuickConnect => 'Quick Connect';

  @override
  String get signInMethodPassword => 'Mot de passe';

  @override
  String get quickConnectStarting => 'Demande d\'un code au serveur…';

  @override
  String get quickConnectHowTo =>
      'Ouvrez Jellyfin sur n\'importe quel appareil, allez dans Quick Connect et saisissez ce code.';

  @override
  String get quickConnectWaiting => 'En attente de la validation du code…';

  @override
  String get quickConnectNewCode => 'Obtenir un nouveau code';

  @override
  String get usernameLabel => 'Nom d\'utilisateur';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get passwordShowTooltip => 'Afficher le mot de passe';

  @override
  String get passwordHideTooltip => 'Masquer le mot de passe';

  @override
  String get signInAction => 'Se connecter';

  @override
  String signedInAs(String name) {
    return 'Compte connecté : $name';
  }

  @override
  String connectedTo(String server) {
    return 'Relié à $server';
  }

  @override
  String get signOutAction => 'Se déconnecter';

  @override
  String get signOutConfirmTitle => 'Se déconnecter ?';

  @override
  String get signOutConfirmBody =>
      'Ce téléphone oublie votre connexion à Jellyfin et demande au serveur de ne plus l\'accepter. Pour utiliser Garfin à nouveau, il faudra vous reconnecter ou associer de nouveau ce téléphone avec Quick Connect.';

  @override
  String get homeNextUpBody => 'La connexion est faite. Les écrans Enfants et Bibliothèque arrivent ensuite.';

  @override
  String get offlineNotice => 'Garfin n\'arrive pas à joindre le serveur pour le moment. Voici ce qu\'il savait déjà.';

  @override
  String get noticeCredentialsDropped =>
      'Cette adresse contenait un nom d\'utilisateur et un mot de passe. Garfin les a retirés : il ne peut pas se connecter à travers un serveur placé derrière son propre accès.';

  @override
  String get errorMalformedServerAddress =>
      'Cela ne ressemble pas à une adresse web. Essayez plutôt http://jellyfin.local:8096';

  @override
  String errorUnreachable(String server) {
    return 'Garfin n\'a pas pu joindre $server. Vérifiez l\'adresse, et que ce téléphone est sur le même réseau.';
  }

  @override
  String get errorTimeout => 'Le serveur n\'a pas répondu à temps. Réessayez.';

  @override
  String get errorUntrustedCertificate =>
      'Ce téléphone ne fait pas confiance au certificat du serveur. Sur votre réseau local, utilisez son adresse http://, ou installez le certificat du serveur sur ce téléphone.';

  @override
  String get errorUnauthorized => 'Ce nom d\'utilisateur ou ce mot de passe ne correspond pas.';

  @override
  String get errorForbidden => 'Ce compte n\'a pas le droit de faire cela sur le serveur.';

  @override
  String get errorNotFound => 'Quelque chose a répondu à cette adresse, mais ce n\'était pas Jellyfin.';

  @override
  String errorMoved(String address) {
    return 'Ce serveur a changé d\'adresse : $address. Connectez-vous plutôt avec cette adresse.';
  }

  @override
  String get errorMovedNoAddress => 'Ce serveur a changé d\'adresse sans indiquer laquelle. Vérifiez son adresse.';

  @override
  String get errorServer => 'Le serveur a rencontré un problème. Réessayez dans un instant.';

  @override
  String get errorQuickConnectExpired => 'Ce code a expiré. Demandez-en un nouveau.';

  @override
  String get errorQuickConnectUnavailable =>
      'Quick Connect est désactivé sur ce serveur. Utilisez plutôt un mot de passe.';

  @override
  String errorNotAdministrator(String name) {
    return '$name n\'est pas administrateur sur ce serveur. Garfin lit et modifie la liste de chaque compte, il lui faut donc un compte administrateur. Connectez-vous avec un tel compte.';
  }

  @override
  String get errorCancelled => 'L\'opération a été interrompue avant la fin.';

  @override
  String get unlockPromptReason => 'Déverrouiller Garfin';

  @override
  String get unlockTitle => 'Garfin est verrouillé';

  @override
  String get unlockBody =>
      'Garfin se connecte à Jellyfin en tant qu\'administrateur : il demande qui vous êtes avant de s\'ouvrir.';

  @override
  String get unlockAction => 'Déverrouiller';

  @override
  String get unlockFailed => 'Cela ne correspond pas. Réessayez.';

  @override
  String get unlockCancelled => 'Annulé. Touchez Déverrouiller quand vous voulez.';

  @override
  String get unlockTooManyTries => 'Trop d\'essais. Patientez un instant, puis réessayez.';

  @override
  String get unlockUsePinInstead => 'Trop d\'essais avec l\'empreinte. Utilisez le code ou le schéma de l\'appareil.';

  @override
  String get unlockError => 'Le téléphone n\'a pas pu le demander pour le moment. Réessayez.';

  @override
  String get unlockCannotEnforce =>
      'Ce téléphone n\'a ni code, ni schéma, ni empreinte : Garfin ne peut donc rien demander. Configurez-en un dans les réglages du téléphone si vous voulez que Garfin le demande.';

  @override
  String get unlockContinue => 'Continuer';

  @override
  String get settingsUnlockTitle => 'Verrouillage';

  @override
  String get settingsUnlockRequire => 'Demander à l\'ouverture de Garfin';

  @override
  String get settingsUnlockRequireSubtitle => 'Garfin garde une connexion administrateur à votre serveur Jellyfin.';

  @override
  String get settingsAllowScreenshots => 'Autoriser les captures d\'écran';

  @override
  String get settingsAllowScreenshotsSubtitle =>
      'Désactivé par défaut : captures d\'écran, enregistrement et recopie de l\'écran sont tous bloqués.';

  @override
  String get settingsAllowScreenshotsCost =>
      'Sur cette version d\'Android, l\'activer laisse aussi l\'aperçu des applis récentes conserver une image de l\'écran après le verrouillage de Garfin.';

  @override
  String get settingsUnlockTimeout => 'Redemander après';

  @override
  String get settingsUnlockTimeoutSubtitle =>
      'Combien de temps Garfin peut rester en arrière-plan avant de redemander.';

  @override
  String get unlockTimeoutImmediate => 'Immédiatement';

  @override
  String unlockTimeoutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes', one: '1 minute');
    return '$_temp0';
  }

  @override
  String get kidsTitle => 'Enfants';

  @override
  String get kidsWelcomeNoneHeading => 'Personne à accompagner pour l\'instant';

  @override
  String get kidsWelcomeNoneBody =>
      'Garfin s\'occupe des enfants qui ont déjà une liste sur votre serveur Jellyfin. Créez-en une pour le compte d\'un enfant, et il apparaîtra ici.';

  @override
  String get kidsWelcomeNoneLink => 'Le contrôle parental dans la documentation Jellyfin';

  @override
  String get kidsLabelClashHeading => 'Étiquettes à changer';

  @override
  String kidsLabelClashSame(String names, String labels) {
    return '$names ont des étiquettes que Jellyfin peut lire comme une seule : $labels. Tant que c\'est le cas, ce que vous donnez à l\'un parvient aux autres. Des étiquettes qui diffèrent par plus qu\'une ponctuation ou un accent gardent leurs listes distinctes.';
  }

  @override
  String kidsLabelClashCrossing(String names, String labels) {
    return '$names ont des étiquettes que Jellyfin peut lire comme une seule : $labels. Une liste distribue des titres et l\'autre les retient : tant que c\'est le cas, donner un film à l\'un le cache à l\'autre. Des étiquettes qui diffèrent par plus qu\'une ponctuation ou un accent les gardent distinctes.';
  }

  @override
  String get kidsModeConflictingDetail =>
      'Ce compte a une sélection et une liste d\'exclusion en même temps. Corrigez cela dans Jellyfin — Garfin ne peut pas deviner laquelle s\'applique.';

  @override
  String kidsAgeYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(years, locale: localeName, other: '$years ans', one: '$years an');
    return '$_temp0';
  }

  @override
  String get kidsAgeUnknown => 'Ajouter une année de naissance';

  @override
  String get kidsAgeEditHint => 'Modifier l\'année de naissance';

  @override
  String kidsRatingCap(String rating) {
    return 'Jusqu\'à $rating';
  }

  @override
  String kidsRatingCapValue(int value) {
    return 'Limite d\'âge $value';
  }

  @override
  String kidsRatingCapPair(int value, int sub) {
    return 'Limite d\'âge $value/$sub';
  }

  @override
  String get kidsRatingCapNone => 'Aucune limite d\'âge';

  @override
  String kidsLibrariesSection(String name) {
    return '$name a accès à';
  }

  @override
  String kidsSuggestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions',
      one: '$count suggestion',
    );
    return '$_temp0';
  }

  @override
  String kidsSuggestionsSection(String name) {
    return 'Suggestions pour $name';
  }

  @override
  String kidsSuggestionsLead(String name) {
    return 'Sur votre serveur, dans la limite d\'âge fixée pour $name, pas encore partagés avec $name.';
  }

  @override
  String kidsSuggestionsLeadAge(String name) {
    return 'Sur votre serveur, pas encore partagés avec $name et adaptés à son âge.';
  }

  @override
  String get kidsSuggestionsNeedLimit =>
      'Définissez une limite d\'âge ou une année de naissance pour recevoir des suggestions.';

  @override
  String get kidsSuggestionsFilms => 'Films';

  @override
  String get kidsSuggestionsSeries => 'Séries';

  @override
  String get kidsSuggestionsBoth => 'Les deux';

  @override
  String get kidsSuggestionKindFilm => 'Film';

  @override
  String get kidsSuggestionKindSeries => 'Série';

  @override
  String kidsSuggestionWhyWatched(String title, String name) {
    return 'Même genre : $title, regardé par $name';
  }

  @override
  String get kidsSuggestionWhyNew => 'Nouveau sur le serveur';

  @override
  String kidsSuggestionWhyRated(String rating) {
    return 'Noté $rating sur le serveur';
  }

  @override
  String kidsSuggestionWhySet(String set, String name) {
    return 'Fait partie de la collection $set, commencée par $name';
  }

  @override
  String kidsSuggestionWhyWithinAge(String name) {
    return 'Dans son âge, pas encore vu';
  }

  @override
  String kidsSuggestionWhyAboveAge(String name, int age) {
    return 'Un peu au-dessus de son âge ($age+)';
  }

  @override
  String get kidsSuggestionWhyNoRating => 'Sans classification d’âge : à vérifier';

  @override
  String get kidsSuggestionMore => 'Suggérer d’autres';

  @override
  String get kidsSuggestionShow => 'Afficher des suggestions';

  @override
  String kidsSuggestionRefresh(String name) {
    return 'Nouvelles suggestions pour $name';
  }

  @override
  String get kidsSuggestionUpdated => 'Suggestions mises à jour';

  @override
  String kidsSuggestionEmptyTitle(String name) {
    return 'Rien de nouveau pour $name';
  }

  @override
  String kidsSuggestionEmptyBody(String name) {
    return '$name voit déjà tous les titres de son âge sur le serveur, ou ils sont mis de côté.';
  }

  @override
  String kidsSuggestionSetAside(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Mis de côté : $count');
    return '$_temp0';
  }

  @override
  String get kidsSuggestionAdd => 'Ajouter';

  @override
  String get kidsSuggestionNotNow => 'Pas maintenant';

  @override
  String kidsSuggestionNotFor(String name) {
    return 'Pas pour $name';
  }

  @override
  String kidsSuggestionHidden(String period) {
    return 'Masqué pendant $period';
  }

  @override
  String kidsSuggestionNever(String name) {
    return 'Ne sera plus suggéré à $name';
  }

  @override
  String get suggestionsPeriodThreeMonths => '3 mois';

  @override
  String get suggestionsPeriodSixMonths => '6 mois';

  @override
  String get suggestionsPeriodOneYear => '1 an';

  @override
  String get kidsLabelsAllow => 'Liste de sélection basée sur les étiquettes suivantes :';

  @override
  String get kidsLabelsBlock => 'Liste d\'exclusion basée sur les étiquettes suivantes :';

  @override
  String kidsServerSection(String name) {
    return 'Contrôle parental pour $name';
  }

  @override
  String get kidsServerExplainAction => 'Qu\'est-ce qui est défini dans Jellyfin ?';

  @override
  String kidsServerExplainMode(String name) {
    return 'Garfin ajoute et retire des titres de la liste attribuée à $name. La liste elle-même — et le fait qu\'elle soit une liste de sélection ou d\'exclusion — est définie dans Jellyfin.';
  }

  @override
  String kidsServerExplainPolicy(Object name) {
    return 'La limite d\'âge et les horaires sont des réglages Jellyfin propres à $name. Garfin les lit et ne les modifie jamais.';
  }

  @override
  String kidsServerExplainWhere(String name) {
    return 'Pour les modifier, ouvrez Jellyfin et allez dans Tableau de bord → Utilisateurs → $name → Contrôle parental.';
  }

  @override
  String kidsServerExplainApps(String name) {
    return 'Tout ceci suit $name dans chaque application connectée à son compte, sur la télé comme sur un téléphone. Le mode enfant d\'une application TV est un verrou, pas un filtre : activez-le quand l\'application est connectée avec le compte attribué à $name, jamais avec le vôtre. Sur une télé, ne laissez dans l\'application que le compte attribué à $name, ou mettez un code PIN sur les autres comptes.';
  }

  @override
  String get kidsServerExplainBirthYear =>
      'L\'âge ci-dessus n\'en fait pas partie. Jellyfin ne stocke pas d\'année de naissance : Garfin garde sur ce téléphone celle que vous saisissez, et elle ne sert qu\'aux indications de l\'écran Bibliothèque.';

  @override
  String get kidsBirthYearTitle => 'Année de naissance';

  @override
  String get kidsBirthYearHelp =>
      'Jellyfin ne l\'enregistre pas, Garfin la garde donc sur ce téléphone. L\'année suffit.';

  @override
  String kidsBirthYearInvalid(int min, int max) {
    return 'Saisissez une année entre $min et $max.';
  }

  @override
  String get kidsBirthYearClear => 'Supprimer';

  @override
  String kidsPickThisChild(String name) {
    return 'Choisir $name et ouvrir la bibliothèque';
  }

  @override
  String get kidsEmpty => 'Aucun compte sur ce serveur pour le moment.';

  @override
  String get kidsRetry => 'Réessayer';

  @override
  String get saveAction => 'Enregistrer';

  @override
  String get cancelAction => 'Annuler';

  @override
  String get libraryTitle => 'Médiathèque';

  @override
  String libraryPickingForName(String name) {
    return 'Sélection pour $name';
  }

  @override
  String get libraryPickingFor => 'Choix pour';

  @override
  String get libraryEveryone => 'Tout le monde';

  @override
  String libraryNotYetGiven(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres pas encore donnés à $name',
      one: '$count titre pas encore donné à $name',
    );
    return '$_temp0';
  }

  @override
  String libraryWithheld(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres retirés à $name',
      one: '$count titre retiré à $name',
    );
    return '$_temp0';
  }

  @override
  String libraryResultByRelevance(String line) {
    return '$line · triés par pertinence';
  }

  @override
  String libraryItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titres', one: '$count titre');
    return '$_temp0';
  }

  @override
  String get libraryShowToGive => 'Afficher ce qu\'il reste à donner';

  @override
  String libraryNothingGiven(String name) {
    return '$name ne voit encore rien ici.';
  }

  @override
  String get libraryShowShared => 'Afficher les partagés';

  @override
  String get libraryHideShared => 'Masquer les partagés';

  @override
  String get libraryEmpty => 'Rien ici pour le moment.';

  @override
  String get libraryNoMatches => 'Rien ici ne correspond à ces filtres.';

  @override
  String libraryNoMatchesFor(String query) {
    return 'Rien ici ne correspond à « $query ».';
  }

  @override
  String libraryNothingLeft(String name) {
    return '$name a déjà tout.';
  }

  @override
  String get libraryBadgeGiven => 'Donné';

  @override
  String get libraryBadgeBlocked => 'Bloqué';

  @override
  String get libraryBadgeHeldBack => 'Retenu';

  @override
  String libraryHeldBackExplanation(String name) {
    return '$name a ce titre, mais le serveur ne le lui montre pas. La limite d\'âge en est la raison habituelle.';
  }

  @override
  String libraryCollectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titres', one: '$count titre');
    return '$_temp0';
  }

  @override
  String libraryEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count épisodes', one: '$count épisode');
    return '$_temp0';
  }

  @override
  String librarySemanticSeries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Série, $count épisodes',
      one: 'Série, $count épisode',
    );
    return '$_temp0';
  }

  @override
  String get librarySemanticSeriesAlone => 'Série';

  @override
  String librarySemanticCollection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collection, $count titres',
      one: 'Collection, $count titre',
    );
    return '$_temp0';
  }

  @override
  String get librarySemanticCollectionAlone => 'Collection';

  @override
  String collectionTitleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres dans cette collection',
      one: '$count titre dans cette collection',
    );
    return '$_temp0';
  }

  @override
  String get collectionGiveWholeSet => 'Donner tout l\'ensemble';

  @override
  String get collectionEmpty => 'Cette collection est vide.';

  @override
  String libraryHolders(String names) {
    return 'Titre donné à $names';
  }

  @override
  String libraryHoldersMore(int count) {
    return '+$count';
  }

  @override
  String get libraryRetry => 'Réessayer';

  @override
  String libraryHintAboveAge(String name) {
    return 'Au-dessus de l\'âge prévu pour $name';
  }

  @override
  String get libraryHintUnknownAge => 'Pas de classification';

  @override
  String get detailCountry => 'Pays';

  @override
  String get librarySearchInCollection => 'Contient un résultat';

  @override
  String get detailRating => 'Classification';

  @override
  String detailRatingWithCountry(String rating, String country) {
    return '$rating ($country)';
  }

  @override
  String get detailAudience => 'Spectateurs';

  @override
  String get detailCritics => 'Critique';

  @override
  String detailGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Genres', one: 'Genre');
    return '$_temp0';
  }

  @override
  String detailStudios(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Studios', one: 'Studio');
    return '$_temp0';
  }

  @override
  String get assignTitle => 'Pour qui ?';

  @override
  String get libraryTileAssignHint => 'Choisir pour qui';

  @override
  String get libraryTileOpenHint => 'Ouvrir la collection';

  @override
  String assignSees(String name, int visible, int total) {
    return '$name voit $visible sur $total';
  }

  @override
  String get assignChangesHeading => 'Modifications à venir';

  @override
  String assignWillGive(String name) {
    return 'Donner à $name';
  }

  @override
  String assignWillTake(String name) {
    return 'Retirer à $name';
  }

  @override
  String get assignApply => 'Appliquer';

  @override
  String assignLastItemTitle(String name) {
    return '$name ne verrait plus rien';
  }

  @override
  String assignLastItemBody(Object name) {
    return 'C\'est le dernier titre étiqueté pour $name. Si vous le retirez, sa liste ne correspond à rien : sa médiathèque sera vide, et non complète.';
  }

  @override
  String get assignLastItemConfirm => 'Retirer quand même';

  @override
  String assignResult(String name, int visible, int total) {
    return '$name voit maintenant $visible sur $total';
  }

  @override
  String get assignUndo => 'Annuler';

  @override
  String get assignUndone => 'Rétabli';

  @override
  String get assignNoChildren => 'Aucun enfant n\'a encore de sélection configurée.';

  @override
  String assignCollectionNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les étiquettes sont posées sur les $count titres de la collection, et sur la collection elle-même.',
      one: 'Les étiquettes sont posées sur le $count titre de la collection, et sur la collection elle-même.',
    );
    return '$_temp0';
  }

  @override
  String assignPartOfSet(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fait partie de la collection $name — $count titres dans l\'ensemble.',
      one: 'Fait partie de la collection $name — $count titre dans l\'ensemble.',
    );
    return '$_temp0';
  }

  @override
  String get assignSetTogetherTitle => 'Garder l\'ensemble complet ?';

  @override
  String assignSetTogetherBody(String title, String name) {
    return '$title fait partie de la collection $name. Le reste de l\'ensemble peut suivre en même temps.';
  }

  @override
  String assignSetTogetherSetAppears(String name) {
    return 'Dans les deux cas, $name apparaît dans sa bibliothèque, avec ce que vous en avez donné.';
  }

  @override
  String get assignSetTogetherJustThis => 'Seulement celui-ci';

  @override
  String assignSetTogetherAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Les $count', one: 'Le $count');
    return '$_temp0';
  }

  @override
  String assignBatchPartial(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done titres modifiés sur $total.',
      one: '$done titre modifié sur $total.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les $count titres ont été modifiés, mais pas la collection elle-même.',
      one: 'Le $count titre a été modifié, mais pas la collection elle-même.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncompleteAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les $count titres sont étiquetés, mais pas la collection elle-même. Les films sont là ; l\'ensemble ne l\'est pas.',
      one:
          'Le $count titre est étiqueté, mais pas la collection elle-même. Le film est là ; l\'ensemble ne l\'est pas.',
    );
    return '$_temp0';
  }

  @override
  String assignBatchSetIncompleteRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les étiquettes ont été retirées des $count titres, mais pas de la collection. Les films ne sont plus là ; l\'ensemble y est encore, et il paraîtra vide.',
      one:
          'L\'étiquette a été retirée du $count titre, mais pas de la collection. Le film n\'est plus là ; l\'ensemble y est encore, et il paraîtra vide.',
    );
    return '$_temp0';
  }

  @override
  String get assignBatchPutBack => 'Tout remettre';

  @override
  String get assignBatchFinish => 'Terminer le reste';

  @override
  String get assignBatchRemoveAll => 'Tout retirer';

  @override
  String assignBatchPreflightFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Rien n\'a été modifié. $count titres de cet ensemble n\'ont pas pu être lus : Garfin a laissé l\'ensemble intact.',
      one:
          'Rien n\'a été modifié. $count titre de cet ensemble n\'a pas pu être lu : Garfin a laissé l\'ensemble intact.',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsSectionServer => 'Serveur';

  @override
  String get settingsSectionLabels => 'Étiquettes';

  @override
  String get settingsSectionPicking => 'Choix';

  @override
  String get settingsSectionLooks => 'Apparence';

  @override
  String get settingsSectionAbout => 'À propos';

  @override
  String get settingsRefreshCache => 'Actualiser ce que Garfin a en mémoire';

  @override
  String get settingsRefreshCacheDone => 'Nouvelle interrogation du serveur';

  @override
  String get settingsCollectionPrompt => 'Quand un titre fait partie d\'une collection';

  @override
  String get settingsCollectionPromptAsk => 'Demander à chaque fois';

  @override
  String get settingsCollectionPromptAlways => 'Donner tout l\'ensemble';

  @override
  String get settingsCollectionPromptNever => 'Seulement le titre choisi';

  @override
  String get settingsRefreshAfterWrite => 'Actualiser le titre après l\'avoir étiqueté';

  @override
  String get settingsRefreshAfterWriteSubtitle => 'Plus lent. La modification apparaît tout de suite dans Jellyfin.';

  @override
  String get settingsHideShared => 'Masquer ce qu\'un enfant a déjà';

  @override
  String get settingsSectionRatings => 'Classifications d\'âge';

  @override
  String get ratingsHowRead => 'Lire les classifications';

  @override
  String get ratingsNew => 'NOUVEAU';

  @override
  String ratingsHouseholdSub(String ratings, String toPlace) {
    return 'Table du foyer · $ratings · $toPlace';
  }

  @override
  String ratingsHouseholdSubPlaced(String ratings) {
    return 'Table du foyer · $ratings';
  }

  @override
  String get ratingsHouseholdSubLoading => 'Table du foyer';

  @override
  String ratingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classifications',
      one: '1 classification',
      zero: 'aucune classification',
    );
    return '$_temp0';
  }

  @override
  String ratingsToPlaceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count à placer', one: '1 à placer');
    return '$_temp0';
  }

  @override
  String ratingsLineUpTo(int age) {
    return 'Jusqu\'à $age ans';
  }

  @override
  String ratingsLineWithExceptions(int age, String exceptions) {
    return 'Jusqu\'à $age ans · $exceptions';
  }

  @override
  String ratingsExceptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count exceptions', one: '1 exception');
    return '$_temp0';
  }

  @override
  String get ratingsLineNone => 'Pas encore d\'âge : indiquez une année de naissance sur sa carte';

  @override
  String ratingsLinePickTitle(String name) {
    return 'Suggestions pour $name : jusqu\'à';
  }

  @override
  String ratingsLineFromBirthYear(int age) {
    return 'Selon l\'année de naissance (jusqu\'à $age ans)';
  }

  @override
  String get ratingsLineFromBirthYearUnset => 'Selon l\'année de naissance (pas encore indiquée)';

  @override
  String get ratingsNote =>
      'Seulement ce que Garfin suggère. Les limites et étiquettes du serveur décident toujours de ce qu\'un enfant peut ouvrir.';

  @override
  String get ratingsTableLead =>
      'Comment ce foyer lit les classifications, réglé une fois. Cela ne change que ce que Garfin suggère : un titre masqué par le serveur reste masqué.';

  @override
  String get ratingsToPlace => 'À placer';

  @override
  String get ratingsPlaced => 'Placées ici';

  @override
  String get ratingsSwiss => 'Suisse';

  @override
  String get ratingsFrenchCinema => 'Cinéma (France)';

  @override
  String get ratingsFrenchTv => 'Télévision (France)';

  @override
  String get ratingsGerman => 'Allemagne';

  @override
  String get ratingsBritish => 'Royaume-Uni';

  @override
  String get ratingsUsFilm => 'Cinéma (États-Unis)';

  @override
  String get ratingsUsTv => 'Télévision (États-Unis)';

  @override
  String get ratingsFromName => 'Lues dans le nom';

  @override
  String get ratingsFromServer => 'Du serveur';

  @override
  String get ratingsFromServerSub => 'Seulement pour une classification absente de cette table';

  @override
  String ratingsTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count titres', one: '1 titre');
    return '$_temp0';
  }

  @override
  String get ratingsPlace => 'Placer';

  @override
  String get ratingsAllAges => 'tous âges';

  @override
  String ratingsAgePlus(int age) {
    return '$age+';
  }

  @override
  String ratingsPlaceTitle(String rating) {
    return '$rating : pour quel âge ?';
  }

  @override
  String get ratingsPutBack => 'Remettre';

  @override
  String get ratingsLoadError => 'Impossible de lire les classifications de la bibliothèque.';

  @override
  String get ratingsEmpty => 'Aucun titre de la bibliothèque n\'a encore de classification d\'âge.';

  @override
  String get ratingsOpenRuler => 'Ouvrir la règle';

  @override
  String get ratingsTunePosters => 'Régler avec des affiches';

  @override
  String get postersWhichChild => 'Régler pour quel enfant ?';

  @override
  String postersQuestion(String name) {
    return 'Est-ce bien pour $name ?';
  }

  @override
  String postersProgress(int position, int total) {
    return '$position sur $total';
  }

  @override
  String get postersShowRating => 'Voir sa classification';

  @override
  String get postersNo => 'Non';

  @override
  String get postersBitYoung => 'Un peu jeune';

  @override
  String get postersYes => 'Oui';

  @override
  String get postersHint =>
      'Chaque réponse place une classification, pas seulement ce film : les affiches suivantes viennent d\'autres classifications.';

  @override
  String postersOpenBanner(String rating) {
    return 'Classé $rating : aucune loi ne le restreint, ce qui n\'en fait pas un film pour enfants. Votre réponse vaut pour ce film seulement.';
  }

  @override
  String postersOpenHint(String rating) {
    return 'Pour une affiche $rating, la réponse place le film, pas $rating : l\'affiche suivante vient d\'une autre classification.';
  }

  @override
  String postersDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classifications réglées pour $name.',
      one: '1 classification réglée pour $name.',
      zero: 'Aucune classification réglée pour $name.',
    );
    return '$_temp0';
  }

  @override
  String postersNothingLeft(String name) {
    return 'Chaque classification de cette bibliothèque a déjà une réponse pour $name.';
  }

  @override
  String get postersDoneNote =>
      'La règle les montre toutes et permet d\'en changer une. Cela ne change que ce que Garfin propose.';

  @override
  String get postersFinish => 'Terminé';

  @override
  String get ratingsRulerTitle => 'La règle des âges';

  @override
  String get ratingsRulerLead =>
      'Chaque classification trouvée dans votre bibliothèque, avec son nombre de titres. Faites glisser une pastille pour la déplacer, ou touchez-la.';

  @override
  String ratingsRulerLine(String name, int age) {
    return '$name · jusqu\'à $age ans';
  }

  @override
  String get ratingsNotPlaced => 'Pas encore placées';

  @override
  String ratingsSuggestable(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres peuvent être proposés pour $name',
      one: '1 titre peut être proposé pour $name',
    );
    return '$_temp0';
  }

  @override
  String ratingsRulerNoLine(String name) {
    return '$name n\'a pas encore de ligne : indiquez une année de naissance ou un âge dans les Réglages';
  }

  @override
  String get settingsSectionSuggestions => 'Suggestions';

  @override
  String get ratingsOpenNote =>
      'TP dit seulement qu\'aucune loi ne restreint un film, pas qu\'il est fait pour les enfants. Un titre TP n\'est proposé qu\'avec un signe « enfants » (un genre ou une bibliothèque pour enfants), tant que vous ne placez pas TP à un âge.';

  @override
  String get titleReadsHere => 'Comment il se lit ici';

  @override
  String titleReadsLine(String rating, String reading) {
    return '$rating · $reading';
  }

  @override
  String get titleReadsOpen => 'tous âges, seulement avec un signe « enfants »';

  @override
  String get titleReadsUnrated => 'proposé seulement avec un signe « enfants »';

  @override
  String get titleReadsUnknown => 'aucun âge connu ici : laissé hors des suggestions';

  @override
  String get titleNoRating => 'Sans classification';

  @override
  String titleReadsPlaced(String age) {
    return 'placé ici : $age';
  }

  @override
  String get placeTitle => 'Placer ce titre';

  @override
  String get placeTitleNote =>
      'Pour ce titre seulement, pour chaque enfant, gardé sur ce téléphone. Les limites du serveur décident toujours de ce qu\'un enfant peut ouvrir.';

  @override
  String placeTitleHeading(String title) {
    return '$title : pour quel âge ?';
  }

  @override
  String get settingsNotNowLasts => '« Pas maintenant » dure';

  @override
  String get settingsNotForList => 'Titres écartés pour un enfant';

  @override
  String get settingsSuggestionOrder => 'Ordre des suggestions';

  @override
  String settingsSuggestionOrderSub(String kind) {
    return 'D\'abord : $kind';
  }

  @override
  String get settingsSuggestionOrderLead =>
      'Chaque enfant reçoit cinq suggestions à la fois, prises dans cet ordre. Faites glisser un type pour le déplacer. Dans un même type, l\'ordre reste le même.';

  @override
  String get settingsSuggestionOrderReset => 'Revenir à l\'ordre par défaut';

  @override
  String get suggestionGroupWithinAge => 'Dans leur âge';

  @override
  String get suggestionGroupAboveAge => 'Un peu au-dessus de leur âge';

  @override
  String get suggestionGroupSameGenre => 'Même genre que ce qu\'ils ont regardé';

  @override
  String get suggestionGroupUnrated => 'Sans classification d\'âge';

  @override
  String settingsNotForCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titres, gardés sur ce téléphone',
      one: '$count titre, gardé sur ce téléphone',
      zero: 'Aucun pour l\'instant, gardés sur ce téléphone',
    );
    return '$_temp0';
  }

  @override
  String get notForTitle => 'Titres écartés';

  @override
  String get notForLead =>
      'Ils ne sont jamais suggérés à cet enfant. Annuler remet un titre parmi les suggestions ; cela ne le donne pas.';

  @override
  String get notForKeptHere => 'Gardé sur ce téléphone. Le téléphone d\'un autre parent a sa propre liste.';

  @override
  String get notForEmpty => 'Aucun titre écarté.';

  @override
  String get notForGone => 'N\'est plus sur le serveur';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get settingsThemeSystem => 'Suivre le téléphone';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsDynamicColour => 'Utiliser les couleurs du téléphone';

  @override
  String get settingsPosterSize => 'Taille des affiches';

  @override
  String get settingsPosterLarge => 'Grandes';

  @override
  String get settingsPosterRegular => 'Normales';

  @override
  String get settingsPosterSmall => 'Petites';

  @override
  String get settingsLibrarySort => 'Trier la bibliothèque par';

  @override
  String get settingsLibrarySortDateAdded => 'Date d\'ajout';

  @override
  String get settingsLibrarySortReleaseDate => 'Date de sortie';

  @override
  String get settingsLibrarySortName => 'Nom';

  @override
  String get settingsLibrarySortAscending => 'Les plus anciens et A en premier';

  @override
  String get settingsLibrarySortDescending => 'Les plus récents et Z en premier';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLicence => 'GPL-3.0-or-later. Garfin est un logiciel libre, fourni sans aucune garantie.';

  @override
  String get settingsNotAffiliated =>
      'Sans affiliation avec le projet Jellyfin. Jellyfin est une marque de Jellyfin, Inc.';

  @override
  String get settingsSource => 'Code source';

  @override
  String get aboutOurPackages => 'Paquets utilisés par Garfin';

  @override
  String aboutOurPackagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choisis ici — les autres viennent avec Flutter',
      one: '$count choisi ici — les autres viennent avec Flutter',
    );
    return '$_temp0';
  }

  @override
  String get settingsLicences => 'Licences des logiciels libres utilisés';

  @override
  String get assignSeriesNote => 'Tout ce que contient la série suit — saisons et épisodes compris.';

  @override
  String get filterAll => 'Filtres';

  @override
  String get filterReset => 'Réinitialiser';

  @override
  String get filterAny => 'Tous';

  @override
  String get filterType => 'Type';

  @override
  String get filterTypeMovie => 'Films';

  @override
  String get filterTypeSeries => 'Séries';

  @override
  String get filterTypeCollection => 'Collections';

  @override
  String get filterGenre => 'Genre';

  @override
  String get filterDecade => 'Décennie';

  @override
  String filterDecadeValue(int decade) {
    final intl.NumberFormat decadeNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String decadeString = decadeNumberFormat.format(decade);

    return 'Années $decadeString';
  }

  @override
  String filterWithinCap(String name) {
    return 'Dans la limite fixée pour $name';
  }

  @override
  String filterActiveCount(int count) {
    return '$count';
  }

  @override
  String get activityTitle => 'Activité';

  @override
  String get activityEmpty => 'Rien n\'a encore été donné.';

  @override
  String get activityScope =>
      'Voici ce que Garfin a fait depuis ce téléphone. Les modifications faites dans Jellyfin, ou depuis un autre téléphone, n\'y figurent pas.';

  @override
  String activityHandedTo(String name) {
    return 'Donné à $name';
  }

  @override
  String activityTakenFrom(String name) {
    return 'Retiré à $name';
  }

  @override
  String get activityJustNow => 'À l\'instant';

  @override
  String activityMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count minutes',
      one: 'il y a 1 minute',
    );
    return '$_temp0';
  }

  @override
  String activityHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count heures',
      one: 'il y a 1 heure',
    );
    return '$_temp0';
  }

  @override
  String activityDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'il y a $count jours', one: 'Hier');
    return '$_temp0';
  }

  @override
  String activityWhenCollection(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$when · $count titres',
      one: '$when · $count titre',
    );
    return '$_temp0';
  }

  @override
  String get activityUndoUnknown =>
      'Ce compte n\'a plus de sélection : Garfin ne peut pas savoir ce que défaire signifierait.';

  @override
  String get deviceSignInAction => 'Connecter un appareil';

  @override
  String deviceSignInTitle(String name) {
    return 'Connecter un appareil pour $name';
  }

  @override
  String get deviceSignInHow =>
      'Sur son appareil, ouvrez Jellyfin et choisissez Quick Connect. Saisissez ici les six chiffres affichés.';

  @override
  String get deviceSignInCodeLabel => 'Code à six chiffres';

  @override
  String get deviceSignInApprove => 'Approuver';

  @override
  String deviceSignInConfirmTitle(String name) {
    return 'Connecter $name ?';
  }

  @override
  String deviceSignInConfirmCode(String code) {
    return 'Code $code';
  }

  @override
  String deviceSignInUnverified(String name) {
    return 'Garfin ne peut pas vérifier de quel appareil vient ce code. N\'approuvez qu\'un code que vous venez de voir sur l\'écran qu\'utilise $name.';
  }

  @override
  String deviceSignInDone(Object name) {
    return '$name est connecté sur cet appareil.';
  }

  @override
  String get errorQuickConnectRefused =>
      'Le serveur a refusé ce code. S\'il a déjà servi, demandez-en un nouveau sur son appareil.';

  @override
  String get errorUnusableUserId =>
      'Garfin n\'a pas d\'identifiant utilisable pour cet enfant : rien n\'a été approuvé. Actualisez ce que Garfin a en mémoire, dans les Réglages, puis réessayez.';

  @override
  String get kidsScheduleNone => 'Peut regarder à toute heure.';

  @override
  String kidsScheduleServerTime(String windows) {
    return '$windows — heures du serveur';
  }

  @override
  String kidsScheduleWindow(String day, String start, String end) {
    return '$day $start–$end';
  }

  @override
  String get kidsScheduleEveryday => 'Tous les jours';

  @override
  String get kidsScheduleWeekday => 'En semaine';

  @override
  String get kidsScheduleWeekend => 'Le week-end';

  @override
  String deviceSignInOutsideHours(String name) {
    return '$name a des horaires définis. L\'approbation fonctionne en dehors, mais son appareil ne fonctionnera qu\'au début de ses horaires.';
  }

  @override
  String get sessionsHeading => 'Connectés en ce moment';

  @override
  String sessionsOn(String device) {
    return 'sur $device';
  }

  @override
  String sessionsWatching(String title) {
    return 'Regarde $title';
  }

  @override
  String sessionsPaused(String title) {
    return 'En pause — $title';
  }

  @override
  String get sessionsNotPlaying => 'Ne regarde rien';

  @override
  String get sessionsMessage => 'Envoyer un message';

  @override
  String get sessionsMessageHint => 'Encore dix minutes';

  @override
  String get sessionsMessageSend => 'Envoyer';

  @override
  String sessionsMessageSent(String device) {
    return 'Envoyé à $device.';
  }

  @override
  String get sessionsStop => 'Arrêter la lecture';

  @override
  String sessionsStopConfirm(String name) {
    return 'Arrêter ce que regarde $name ?';
  }

  @override
  String sessionsStopSent(Object device) {
    return 'Demande d\'arrêt envoyée à $device.';
  }

  @override
  String sessionsStopStopped(String device) {
    return '$device a arrêté la lecture.';
  }

  @override
  String sessionsStopIgnored(String device) {
    return 'Demande d\'arrêt envoyée à $device, mais la lecture continue.';
  }

  @override
  String get sessionsEnd => 'Fermer la session';

  @override
  String sessionsEndConfirm(String name, String device) {
    return 'Déconnecter $name de l\'appareil $device ?';
  }

  @override
  String get sessionsEndExplain =>
      'Garfin demande à l\'appareil d\'arrêter la lecture, puis le déconnecte. Un appareil qui ignore la demande continue de lire, et un appareil qui a gardé ses identifiants peut se reconnecter tout seul.';

  @override
  String get sessionsEndExplainUncontrollable =>
      'Cet appareil n\'accepte pas les commandes à distance : le déconnecter n\'arrêtera pas le film. La lecture continue, et un appareil qui a gardé ses identifiants peut se reconnecter tout seul.';

  @override
  String sessionsEnded(String device) {
    return '$device est déconnecté.';
  }

  @override
  String sessionsEndReturned(String device) {
    return '$device a été déconnecté, puis s\'est immédiatement reconnecté.';
  }

  @override
  String sessionsEndStoppedAndOut(String device) {
    return '$device a arrêté la lecture et est déconnecté.';
  }

  @override
  String sessionsEndOutStillPlaying(String device) {
    return '$device est déconnecté, mais la lecture continue.';
  }

  @override
  String sessionsEndStoppedThenReturned(String device) {
    return '$device a arrêté la lecture, puis s\'est immédiatement reconnecté.';
  }

  @override
  String sessionsEndReturnedStillPlaying(String device) {
    return '$device s\'est immédiatement reconnecté, et la lecture continue.';
  }

  @override
  String get sessionsUncontrollable =>
      'Cet appareil indique ne pas accepter les commandes à distance. Le déconnecter n\'arrêtera pas la lecture en cours.';

  @override
  String get librarySearchHint => 'Rechercher un titre';

  @override
  String get librarySearchScope => 'Que rechercher';

  @override
  String get librarySearchScopeTitle => 'Titre';

  @override
  String get librarySearchScopeCastAndCrew => 'Distribution';

  @override
  String get librarySearchScopeStudio => 'Studio';

  @override
  String get librarySearchHintCastAndCrew => 'Rechercher une personne';

  @override
  String get librarySearchHintStudio => 'Rechercher un studio';

  @override
  String get librarySearchClear => 'Effacer la recherche';

  @override
  String get aboutTitle => 'À propos';

  @override
  String get aboutCheckUpdates => 'Rechercher des mises à jour';

  @override
  String aboutUpdateAvailable(Object tag) {
    return '$tag est disponible';
  }

  @override
  String get aboutUpdateUpToDate => 'Garfin est à jour';

  @override
  String get aboutUpdateNone => 'Aucune version publiée pour l\'instant';

  @override
  String get aboutUpdateRateLimited => 'GitHub limite les requêtes depuis cette connexion. Réessayez plus tard.';

  @override
  String get aboutUpdateOffline => 'Impossible de joindre GitHub.';

  @override
  String get aboutUpdateFailed => 'Impossible de lire la réponse de GitHub.';

  @override
  String get aboutOpenRelease => 'Ouvrir';

  @override
  String get aboutSectionLinks => 'Liens';

  @override
  String get aboutSectionLicences => 'Licences';

  @override
  String get aboutDocs => 'Documentation';

  @override
  String get aboutIssues => 'Signaler un problème';

  @override
  String get aboutReleases => 'Versions';

  @override
  String get aboutSupport => 'Soutenir sur Ko-fi';

  @override
  String get aboutSupportPays =>
      'Le soutien paie les appareils de test, l\'infrastructure et Claude. Surtout, il offre un bon café et entretient la motivation pour les prochains projets.';

  @override
  String supportCardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Garfin a enregistré $count modifications d\'étiquettes pour vous. S\'il vous est utile, un café aide.',
      one: 'Garfin a enregistré $count modification d\'étiquette pour vous. S\'il vous est utile, un café aide.',
    );
    return '$_temp0';
  }

  @override
  String get supportCardLater => 'Plus tard';

  @override
  String get aboutOpenFailed => 'Impossible d\'ouvrir ce lien.';

  @override
  String get settingsAbout => 'À propos de Garfin';

  @override
  String get unlockChoiceTitle => 'Demander votre empreinte avant d\'ouvrir Garfin ?';

  @override
  String get unlockChoiceBody =>
      'Garfin reste connecté à votre serveur en tant qu\'administrateur. C\'est le téléphone que vous confiez à vos enfants : il peut donc demander qui vous êtes avant de s\'ouvrir.';

  @override
  String get unlockChoiceChangeable => 'Vous pouvez changer cela à tout moment dans les réglages.';

  @override
  String get unlockChoiceAsk => 'Demander à chaque fois';

  @override
  String get unlockChoiceNotNow => 'Pas maintenant';

  @override
  String assignDonePendingAdded(Object name) {
    return 'Partagé avec $name';
  }

  @override
  String assignDonePendingRemoved(Object name) {
    return 'Repris à $name';
  }

  @override
  String get assignDonePendingMixed => 'Modifications appliquées';

  @override
  String get assignPanelEmpty => 'Choisissez un titre : ce que cela changerait s\'affichera ici.';

  @override
  String collectionRepairLoose(String name) {
    return '$name a des titres de cette collection, mais pas la collection elle-même — elle n\'apparaît donc pas dans sa bibliothèque et ces titres arrivent isolés.';
  }

  @override
  String get collectionRepairAction => 'Lui montrer la collection';

  @override
  String collectionGivenNone(String name) {
    return 'Rien ici n\'est encore à $name';
  }

  @override
  String collectionGivenSome(int given, int total, String name) {
    return '$given sur $total partagés avec $name';
  }

  @override
  String collectionGivenFraction(int given, int total) {
    return '$given/$total';
  }

  @override
  String collectionGivenAll(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Les $total partagés avec $name',
      one: 'Le $total titre partagé avec $name',
    );
    return '$_temp0';
  }

  @override
  String collectionKeptNone(String name) {
    return 'Rien ici n\'est retiré à $name';
  }

  @override
  String collectionKeptSome(int kept, int total, String name) {
    return '$kept sur $total retirés à $name';
  }

  @override
  String collectionKeptAll(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Les $total retirés à $name',
      one: 'Le $total titre retiré à $name',
    );
    return '$_temp0';
  }
}
