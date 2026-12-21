/// Version affichée dans le profil lorsque la plateforme ne peut pas fournir
/// `PackageInfo` (tests, environnement sans canal de plateforme).
///
/// Elle doit rester synchronisée avec le champ `version` du `pubspec.yaml`.
/// En production, `PackageInfo.fromPlatform().version` et `buildNumber`
/// prennent le pas sur cette valeur.
class VersionApplication {
  const VersionApplication._();

  static const String versionParDefaut = '1.1.0';
  static const String buildParDefaut = '1';

  /// Format attendu : `1.0.0+1` (version + numéro de build), ou `1.0.0` si
  /// la plateforme ne fournit pas de numéro de build.
  static String formater(String version, String buildNumber) {
    final String v = version.trim();
    final String b = buildNumber.trim();
    return b.isEmpty ? v : '$v+$b';
  }

  static String get libelleParDefaut =>
      formater(versionParDefaut, buildParDefaut);

  /// Version injectée à la compilation via `--dart-define=APP_VERSION=...`.
  ///
  /// Utilisée en priorité sur toutes les plateformes pour éviter le décalage
  /// du `versionCode` Android introduit par `--split-per-abi` (+1000/+2000).
  static String? get versionCompilee {
    if (!const bool.hasEnvironment('APP_VERSION')) {
      return null;
    }
    final String brute = const String.fromEnvironment('APP_VERSION').trim();
    return brute.isEmpty ? null : brute;
  }

  /// Version embarquée dans le code Web déjà chargé dans l'onglet.
  static String get versionWebChargee => versionCompilee ?? libelleParDefaut;
}

/// Représentation sémantique d'une version (`v1.2.3+45` ou `1.2.3`).
class VersionSemantique implements Comparable<VersionSemantique> {
  final int majeure;
  final int mineure;
  final int correctif;
  final int? build;

  const VersionSemantique({
    required this.majeure,
    required this.mineure,
    required this.correctif,
    this.build,
  });

  static final RegExp _motif = RegExp(
    r'^[vV]?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$',
  );

  /// Analyse une chaîne de version (`1.0.0+1`, `v1.2.0`, `v1.2.0+42`).
  /// Retourne `null` si le format n'est pas reconnu.
  static VersionSemantique? parser(String brut) {
    final RegExpMatch? match = _motif.firstMatch(brut.trim());
    if (match == null) {
      return null;
    }
    return VersionSemantique(
      majeure: int.parse(match.group(1)!),
      mineure: int.parse(match.group(2)!),
      correctif: int.parse(match.group(3)!),
      build: match.group(4) == null ? null : int.parse(match.group(4)!),
    );
  }

  /// Indique si cette version est strictement plus récente que [autre].
  bool estPlusRecenteQue(VersionSemantique autre) => compareTo(autre) > 0;

  @override
  int compareTo(VersionSemantique other) {
    if (majeure != other.majeure) return majeure.compareTo(other.majeure);
    if (mineure != other.mineure) return mineure.compareTo(other.mineure);
    if (correctif != other.correctif) {
      return correctif.compareTo(other.correctif);
    }
    if (build != null && other.build != null) {
      return build!.compareTo(other.build!);
    }
    return 0;
  }

  String get libelle => build == null
      ? '$majeure.$mineure.$correctif'
      : '$majeure.$mineure.$correctif+$build';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VersionSemantique &&
          majeure == other.majeure &&
          mineure == other.mineure &&
          correctif == other.correctif &&
          build == other.build;

  @override
  int get hashCode => Object.hash(majeure, mineure, correctif, build);
}
