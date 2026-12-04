import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:suivi_budget/models/etats/etat_mise_a_jour.dart';
import 'package:suivi_budget/models/version_application.dart';

/// Service de vérification manuelle des mises à jour via GitHub Releases.
///
/// Aucune requête n'est lancée automatiquement : seule l'action explicite de
/// l'utilisateur dans l'écran Profil déclenche [verifier].
class MiseAJourService {
  static final Uri endpointParDefaut = Uri.parse(
    'https://api.github.com/repos/Idjibo33/suivi_budget/releases/latest',
  );

  static const Duration delaiExpiration = Duration(seconds: 10);

  final http.Client _client;
  final Uri _endpoint;
  final Future<String> Function() _lireVersionLocale;

  MiseAJourService({
    http.Client? client,
    Uri? endpoint,
    Future<String> Function()? lireVersionLocale,
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? endpointParDefaut,
       _lireVersionLocale = lireVersionLocale ?? _versionDepuisPlateforme;

  static Future<String> _versionDepuisPlateforme() async {
    try {
      final PackageInfo info = await PackageInfo.fromPlatform();
      return VersionApplication.formater(info.version, info.buildNumber);
    } catch (_) {
      return VersionApplication.libelleParDefaut;
    }
  }

  /// Interroge GitHub Releases une seule fois et compare à la version locale.
  Future<EtatMiseAJour> verifier() async {
    final String versionLocaleBrute = await _lireVersionLocale();
    final VersionSemantique? versionLocale = VersionSemantique.parser(
      versionLocaleBrute,
    );

    final http.Response reponse;
    try {
      reponse = await _client
          .get(
            _endpoint,
            headers: const <String, String>{
              'Accept': 'application/vnd.github+json',
            },
          )
          .timeout(delaiExpiration);
    } on TimeoutException {
      return const MiseAJourErreur(
        message: 'Le serveur met trop de temps à répondre. Réessayez plus tard.',
      );
    } catch (_) {
      return const MiseAJourErreur(
        message:
            'Impossible de vérifier les mises à jour. Vérifiez votre connexion Internet.',
      );
    }

    if (reponse.statusCode == 404) {
      return const MiseAJourErreur(
        message: 'Aucune version officielle n’est encore publiée.',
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

    final String? tag = donnees['tag_name'] as String?;
    final String? url = donnees['html_url'] as String?;
    if (tag == null || tag.trim().isEmpty || url == null || url.trim().isEmpty) {
      return const MiseAJourErreur(
        message: 'Informations de version incomplètes sur GitHub Releases.',
      );
    }

    final VersionSemantique? versionDistante = VersionSemantique.parser(tag);
    if (versionLocale == null || versionDistante == null) {
      return const MiseAJourErreur(
        message: 'Format de version non reconnu.',
      );
    }

    if (versionDistante.estPlusRecenteQue(versionLocale)) {
      final String? corps = (donnees['body'] as String?)?.trim();
      return MiseAJourDisponible(
        versionLocale: versionLocale.libelle,
        versionDistante: versionDistante.libelle,
        urlTelechargement: url.trim(),
        notes: (corps == null || corps.isEmpty) ? null : corps,
      );
    }

    return MiseAJourAJour(versionLocale: versionLocale.libelle);
  }
}
