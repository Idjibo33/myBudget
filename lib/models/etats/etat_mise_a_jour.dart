/// Machine à états explicite de la vérification manuelle de mise à jour.
sealed class EtatMiseAJour {
  const EtatMiseAJour();

  bool get enCours => this is MiseAJourVerificationEnCours;
}

/// Aucune vérification lancée durant cette session (mode 100 % hors ligne).
final class MiseAJourInconnue extends EtatMiseAJour {
  const MiseAJourInconnue();
}

/// Recherche en cours sur le canal de la plateforme.
final class MiseAJourVerificationEnCours extends EtatMiseAJour {
  const MiseAJourVerificationEnCours();
}

/// L'application installée correspond déjà à la dernière version publiée.
final class MiseAJourAJour extends EtatMiseAJour {
  final String versionLocale;

  const MiseAJourAJour({required this.versionLocale});
}

/// Une version plus récente est publiée sur GitHub Releases.
final class MiseAJourDisponible extends EtatMiseAJour {
  final String versionLocale;
  final String versionDistante;
  final String urlTelechargement;
  final String? notes;

  const MiseAJourDisponible({
    required this.versionLocale,
    required this.versionDistante,
    required this.urlTelechargement,
    this.notes,
  });
}

/// Une version plus récente du site peut être chargée dans l'onglet courant.
final class MiseAJourWebDisponible extends EtatMiseAJour {
  final String versionDistante;

  const MiseAJourWebDisponible({required this.versionDistante});
}

/// Impossible de vérifier les mises à jour (hors ligne, délai dépassé, etc.).
final class MiseAJourErreur extends EtatMiseAJour {
  final String message;

  const MiseAJourErreur({required this.message});
}
