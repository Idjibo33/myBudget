import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// État d'affichage du solde : visible ou masqué.
enum EtatVisibiliteSolde {
  visible('visible', 'Affiché'),
  masque('masque', 'Masqué');

  const EtatVisibiliteSolde(this.code, this.libelle);

  final String code;
  final String libelle;

  IconData get icone => switch (this) {
    EtatVisibiliteSolde.visible => PhosphorIconsRegular.eye,
    EtatVisibiliteSolde.masque => PhosphorIconsRegular.eyeSlash,
  };

  String get descriptionDemarrage => switch (this) {
    EtatVisibiliteSolde.visible =>
      'Votre solde apparaît directement à l’ouverture de l’application.',
    EtatVisibiliteSolde.masque =>
      'Votre solde reste masqué à chaque ouverture pour plus de discrétion.',
  };

  static EtatVisibiliteSolde? depuisCode(String? code) => switch (code) {
    'visible' => EtatVisibiliteSolde.visible,
    'masque' => EtatVisibiliteSolde.masque,
    _ => null,
  };
}

extension EtatVisibiliteSoldeTransitions on EtatVisibiliteSolde {
  EtatVisibiliteSolde basculer() => this == EtatVisibiliteSolde.visible
      ? EtatVisibiliteSolde.masque
      : EtatVisibiliteSolde.visible;

  bool get estMasque => this == EtatVisibiliteSolde.masque;
}

/// Machine à états de la préférence persistée de visibilité du solde au démarrage.
sealed class EtatPreferenceSolde {
  const EtatPreferenceSolde();

  EtatVisibiliteSolde get defautDemarrage => switch (this) {
    PreferenceSoldeConfiguree(:final visibilite) => visibilite,
    PreferenceSoldeChargement() || PreferenceSoldeAConfigurer() =>
      EtatVisibiliteSolde.visible,
  };

  bool get estAConfigurer => this is PreferenceSoldeAConfigurer;
}

final class PreferenceSoldeChargement extends EtatPreferenceSolde {
  const PreferenceSoldeChargement();
}

final class PreferenceSoldeAConfigurer extends EtatPreferenceSolde {
  const PreferenceSoldeAConfigurer();
}

final class PreferenceSoldeConfiguree extends EtatPreferenceSolde {
  final EtatVisibiliteSolde visibilite;
  const PreferenceSoldeConfiguree(this.visibilite);
}
