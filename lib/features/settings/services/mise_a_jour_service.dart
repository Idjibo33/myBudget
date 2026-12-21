import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:suivi_budget/features/settings/models/etat_mise_a_jour.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/config/version_application.dart';
import 'package:suivi_budget/features/settings/services/navigation_mise_a_jour.dart';

/// Vérifie la version publiée sur le site Web ou dans GitHub Releases.
///
/// Aucune requête n'est lancée automatiquement : seule l'action explicite de
/// l'utilisateur dans l'écran Réglages déclenche [verifier].
class MiseAJourService {
  static final Uri endpointParDefaut = Uri.parse(
    'https://api.github.com/repos/Idjibo33/myBudget/releases/latest',
  );
  static final Uri _endpointDev = Uri.parse(
    'https://api.github.com/repos/Idjibo33/myBudget/releases/tags/dev',
  );
  static final RegExp _titreDev = RegExp(
    r'^MyBudget Dev \((\d+\.\d+\.\d+\+\d+)\)$',
  );

  static const Duration delaiExpiration = Duration(seconds: 10);

  final http.Client _client;
  final Uri _endpoint;
  final Uri? _baseWeb;
  final SaveurApplication _saveur;
  final Future<String> Function() _lireVersionLocale;

  MiseAJourService({
    http.Client? client,
    Uri? endpoint,
    Uri? baseWeb,
    SaveurApplication? saveur,
    Future<String> Function()? lireVersionLocale,
  }) : _client = client ?? http.Client(),
       _saveur = saveur ?? saveurApplication,
       _baseWeb = baseWeb ?? baseApplicationWeb,
       _endpoint =
           endpoint ??
           switch (saveur ?? saveurApplication) {
             SaveurApplication.dev => _endpointDev,
             SaveurApplication.prod => endpointParDefaut,
           },
       _lireVersionLocale =
           lireVersionLocale ??
           ((baseWeb ?? baseApplicationWeb) == null
               ? _versionDepuisPlateforme
               : () async => VersionApplication.versionWebChargee);

  static Future<String> _versionDepuisPlateforme() async {
    final String? compilee = VersionApplication.versionCompilee;
    if (compilee != null) {
      return compilee;
    }
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      return VersionApplication.formater(info.version, info.buildNumber);
    } catch (_) {
      return VersionApplication.libelleParDefaut;
    }
  }

  /// Interroge le canal de la plateforme et compare à la version chargée.
  Future<EtatMiseAJour> verifier() async {
    final String versionLocaleBrute = await _lireVersionLocale();
    final VersionSemantique? versionLocale = VersionSemantique.parser(
      versionLocaleBrute,
    );

    final manifeste = _baseWeb
        ?.resolve('version.json')
        .replace(
          queryParameters: {
            'v': DateTime.now().microsecondsSinceEpoch.toString(),
          },
        );
    final http.Response reponse;
    try {
      reponse = await _client
          .get(
            manifeste ?? _endpoint,
            headers: <String, String>{
              'Accept': manifeste == null
                  ? 'application/vnd.github+json'
                  : 'application/json',
            },
          )
          .timeout(delaiExpiration);
    } on TimeoutException {
      return const MiseAJourErreur(
        message:
            'Le serveur met trop de temps à répondre. Réessayez plus tard.',
      );
    } catch (_) {
      return const MiseAJourErreur(
        message:
            'Impossible de vérifier les mises à jour. Vérifiez votre connexion Internet.',
      );
    }

    if (reponse.statusCode == 404) {
      if (manifeste != null) {
        return const MiseAJourErreur(
          message: 'La version publiée sur ce site est introuvable.',
        );
      }
      return MiseAJourErreur(
        message: switch (_saveur) {
          SaveurApplication.dev =>
            'Aucune préversion Dev n’est encore publiée.',
          SaveurApplication.prod =>
            'Aucune version officielle n’est encore publiée.',
        },
      );
    }

    if (reponse.statusCode != 200) {
      return MiseAJourErreur(
        message:
            'Service de mise à jour indisponible (erreur ${reponse.statusCode}).',
      );
    }

    final Map<String, dynamic> donnees;
    try {
      final Object? decode = jsonDecode(reponse.body);
      if (decode is! Map<String, dynamic>) {
        return const MiseAJourErreur(
          message: 'Réponse de mise à jour invalide.',
        );
      }
      donnees = decode;
    } catch (_) {
      return const MiseAJourErreur(
        message: 'Réponse de mise à jour illisible.',
      );
    }

    if (manifeste != null) {
      return _comparerVersionWeb(versionLocale, donnees);
    }

    final tag = donnees['tag_name'];
    final url = donnees['html_url'];
    if (tag is! String ||
        tag.trim().isEmpty ||
        url is! String ||
        url.trim().isEmpty) {
      return const MiseAJourErreur(
        message: 'Informations de version incomplètes sur GitHub Releases.',
      );
    }

    final titre = donnees['name'];
    final String? numeroDistant = switch (_saveur) {
      SaveurApplication.prod => tag,
      SaveurApplication.dev when tag == 'dev' && titre is String =>
        _titreDev.firstMatch(titre.trim())?.group(1),
      SaveurApplication.dev => null,
    };
    final VersionSemantique? versionDistante = numeroDistant == null
        ? null
        : VersionSemantique.parser(numeroDistant);
    if (versionLocale == null || versionDistante == null) {
      return const MiseAJourErreur(message: 'Format de version non reconnu.');
    }

    if (versionDistante.estPlusRecenteQue(versionLocale)) {
      final corpsBrut = donnees['body'];
      final String? corps = corpsBrut is String ? corpsBrut.trim() : null;
      return MiseAJourDisponible(
        versionLocale: versionLocale.libelle,
        versionDistante: versionDistante.libelle,
        urlTelechargement: url.trim(),
        notes: (corps == null || corps.isEmpty) ? null : corps,
      );
    }

    return MiseAJourAJour(versionLocale: versionLocale.libelle);
  }

  EtatMiseAJour _comparerVersionWeb(
    VersionSemantique? versionLocale,
    Map<String, dynamic> manifeste,
  ) {
    final version = manifeste['version'];
    final build = manifeste['build_number'];
    final versionDistante =
        version is String && (build is String || build is int)
        ? VersionSemantique.parser(
            VersionApplication.formater(version, '$build'),
          )
        : null;
    if (versionLocale == null || versionDistante == null) {
      return const MiseAJourErreur(
        message: 'Format de version Web non reconnu.',
      );
    }
    return versionDistante.estPlusRecenteQue(versionLocale)
        ? MiseAJourWebDisponible(versionDistante: versionDistante.libelle)
        : MiseAJourAJour(versionLocale: versionLocale.libelle);
  }
}
