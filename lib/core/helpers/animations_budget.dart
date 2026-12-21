import 'package:flutter/material.dart';

/// Tokens d'animation sobres calibrés pour le contexte financier de MyBudget :
/// décélération naturelle sans rebond, durées courtes et respect systématique
/// de la préférence système de mouvement réduit.
abstract final class AnimationsBudget {
  /// Retour tactile immédiat (pression de bouton, réaction de contrôle).
  static const Duration dureeMicro = Duration(milliseconds: 120);

  /// Transition d'état courante (masquage du solde, sélection de carte, onglet).
  static const Duration dureeEtat = Duration(milliseconds: 200);

  /// Mise à jour d'une mesure financière (compteur de solde, jauge de budget
  /// ou progression d'objectif d'épargne).
  static const Duration dureeMesure = Duration(milliseconds: 380);

  /// Décélération exponentielle franche sans rebond ni élasticité.
  static const Curve courbeArrivee = Cubic(0.16, 1.0, 0.3, 1.0);

  /// Indique si l'utilisateur a demandé la réduction des animations système.
  static bool animationsReduites(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Renvoie [Duration.zero] lorsque le mouvement réduit est actif.
  static Duration dureeEffective(BuildContext context, Duration nominale) =>
      animationsReduites(context) ? Duration.zero : nominale;
}
