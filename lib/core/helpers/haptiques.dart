import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Retours haptiques centralisés pour toute l'application.
///
/// Centralise la sémantique tactile (sélection, impact léger, confirmation,
/// alerte) et ignore silencieusement les plateformes non supportées (web ou
/// canaux absents).
abstract final class Haptiques {
  /// Clic discret pour un changement de sélection (onglet, puce, interrupteur).
  static void selection() => _declencher(HapticFeedback.selectionClick);

  /// Impact léger pour une action d'ouverture ou de bascule secondaire.
  static void leger() => _declencher(HapticFeedback.lightImpact);

  /// Impact moyen pour la confirmation ou le succès d'une opération.
  static void confirmation() => _declencher(HapticFeedback.mediumImpact);

  /// Impact fort pour une action destructive ou une erreur.
  static void alerte() => _declencher(HapticFeedback.heavyImpact);

  static void _declencher(Future<void> Function() action) {
    if (kIsWeb) return;
    unawaited(action().catchError((Object _) {}));
  }
}
