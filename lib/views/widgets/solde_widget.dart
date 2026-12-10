import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/etats/etat_visibilite_solde.dart';
import 'package:suivi_budget/models/helpers/format_montant.dart';
import 'package:suivi_budget/providers/database_provider.dart';

class SoldeWidget extends StatefulWidget {
  const SoldeWidget({super.key});

  @override
  State<SoldeWidget> createState() => _SoldeWidgetState();
}

class _SoldeWidgetState extends State<SoldeWidget> {
  static const List<String> _moisFr = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  EtatVisibiliteSolde _etat = EtatVisibiliteSolde.visible;

  @override
  Widget build(BuildContext context) {
    final database = context.watch<DatabaseProvider>();
    final couleurs = Theme.of(context).colorScheme;
    final maintenant = DateTime.now();
    final int revenus = database.revenusDuMois;
    final int depenses = database.depensesDuMois;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Solde actuel',
              style: Styles.texteCorps.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Styles.texteSecondaire(context),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: couleurs.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                child: Text(
                  '${_moisFr[maintenant.month - 1]} ${maintenant.year}',
                  style: Styles.texteCorps.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: couleurs.onPrimaryContainer,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: _etat.estMasque
                  ? 'Afficher le solde'
                  : 'Masquer le solde',
              onPressed: () => setState(() => _etat = _etat.basculer()),
              style: IconButton.styleFrom(
                backgroundColor: Styles.surfaceSecondaire(context),
                foregroundColor: couleurs.onSurface,
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              icon: Icon(
                _etat.estMasque ? Icons.visibility : Icons.visibility_off,
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _etat.estMasque
                ? '******'
                : FormatMontant.afficherAvecDevise(database.soldeTotal()),
            style: Styles.texteMontant.copyWith(
              fontSize: 44,
              letterSpacing: -1.8,
              color: couleurs.onSurface,
              fontFeatures: [const FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (database.totalEpargne() > 0) ...[
          const SizedBox(height: 4),
          Text(
            _etat.estMasque
                ? 'dont ****** épargnés'
                : 'dont ${FormatMontant.afficherAvecDevise(database.totalEpargne())} épargnés',
            style: Styles.texteCorps.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: couleurs.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Styles.surfaceSecondaire(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Styles.bordure(context)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _flux(
                      context,
                      'Revenus du mois',
                      revenus,
                      true,
                      couleurs.primary,
                    ),
                  ),
                  VerticalDivider(
                    width: 24,
                    thickness: 1,
                    color: Styles.bordure(context),
                  ),
                  Expanded(
                    child: _flux(
                      context,
                      'Dépenses du mois',
                      depenses,
                      false,
                      couleurs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _flux(
    BuildContext context,
    String libelle,
    int montant,
    bool estRevenu,
    Color couleur,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              estRevenu
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 14,
              color: couleur,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                libelle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  color: Styles.texteSecondaire(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _etat.estMasque
                ? '******'
                : montant == 0
                ? FormatMontant.afficherAvecDevise(0)
                : FormatMontant.afficherAvecSigne(montant, estRevenu: estRevenu),
            style: Styles.texteMontantCompact.copyWith(
              fontSize: 16,
              color: !estRevenu && !_etat.estMasque && montant > 0
                  ? Styles.couleurMontantDepense(context)
                  : couleur,
              fontFeatures: [const FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
