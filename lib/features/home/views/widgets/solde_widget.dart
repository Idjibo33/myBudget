import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/home/models/etat_animation_solde.dart';
import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/core/widgets/montant_anime.dart';
import 'package:suivi_budget/core/widgets/transition_douce.dart';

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

  EtatVisibiliteSolde _etatFallback = EtatVisibiliteSolde.visible;
  EtatAnimationSolde _etatAnimation = EtatAnimationSolde.enAttenteInitiale;
  EtatListeTransactions? _dernierEtatListe;

  static SoldeVisibiliteProvider? _visibiliteOptionnelle(BuildContext context) {
    try {
      return Provider.of<SoldeVisibiliteProvider>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final EtatListeTransactions etatListe = context
        .watch<DatabaseProvider>()
        .etatListe;
    if (!identical(etatListe, _dernierEtatListe)) {
      _dernierEtatListe = etatListe;
      _etatAnimation = _etatAnimation.apresEtatListe(etatListe);
    }
  }

  Widget _envelopperVisibilite(
    EtatVisibiliteSolde etat, {
    required Widget child,
  }) => TransitionDouce<EtatVisibiliteSolde>(
    valeur: etat,
    opaciteInitiale: 0.0,
    decalageY: 4.0,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final database = context.watch<DatabaseProvider>();
    final SoldeVisibiliteProvider? visibiliteProvider = _visibiliteOptionnelle(
      context,
    );
    final EtatVisibiliteSolde etat =
        visibiliteProvider?.visibiliteSession ?? _etatFallback;
    final couleurs = Theme.of(context).colorScheme;
    final maintenant = DateTime.now();
    final int revenus = database.revenusDuMois;
    final int depenses = database.depensesDuMois;
    final int solde = database.soldeTotal();
    final int epargne = database.totalEpargne();
    final bool animerMontants = _etatAnimation.doitAnimer;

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
              tooltip: etat.estMasque
                  ? 'Afficher le solde'
                  : 'Masquer le solde',
              onPressed: () {
                Haptiques.leger();
                if (visibiliteProvider != null) {
                  visibiliteProvider.basculerPourSession();
                } else {
                  setState(() => _etatFallback = _etatFallback.basculer());
                }
              },
              style: IconButton.styleFrom(
                backgroundColor: Styles.surfaceSecondaire(context),
                foregroundColor: couleurs.onSurface,
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              icon: Icon(
                etat.estMasque
                    ? PhosphorIconsRegular.eye
                    : PhosphorIconsRegular.eyeSlash,
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _envelopperVisibilite(
            etat,
            child: etat.estMasque
                ? Text(
                    '******',
                    style: Styles.texteMontant.copyWith(
                      fontSize: 44,
                      letterSpacing: -1.8,
                      color: couleurs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : MontantAnime(
                    montant: solde,
                    animer: animerMontants,
                    formateur: FormatMontant.afficherAvecDevise,
                    style: Styles.texteMontant.copyWith(
                      fontSize: 44,
                      letterSpacing: -1.8,
                      color: couleurs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
        ),
        if (epargne > 0) ...[
          const SizedBox(height: 4),
          _envelopperVisibilite(
            etat,
            child: etat.estMasque
                ? Text(
                    'dont ****** épargnés',
                    style: Styles.texteCorps.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: couleurs.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : MontantAnime(
                    montant: epargne,
                    animer: animerMontants,
                    formateur: (valeur) =>
                        'dont ${FormatMontant.afficherAvecDevise(valeur)} épargnés',
                    style: Styles.texteCorps.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: couleurs.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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
                      etat,
                      'Revenus du mois',
                      revenus,
                      true,
                      couleurs.primary,
                      animerMontants: animerMontants,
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
                      etat,
                      'Dépenses du mois',
                      depenses,
                      false,
                      couleurs.onSurface,
                      animerMontants: animerMontants,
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
    EtatVisibiliteSolde etat,
    String libelle,
    int montant,
    bool estRevenu,
    Color couleur, {
    required bool animerMontants,
  }) {
    final TextStyle styleMontant = Styles.texteMontantCompact.copyWith(
      fontSize: 16,
      color: !estRevenu && !etat.estMasque && montant > 0
          ? Styles.couleurMontantDepense(context)
          : couleur,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              estRevenu
                  ? PhosphorIconsRegular.arrowUp
                  : PhosphorIconsRegular.arrowDown,
              size: 14,
              color: estRevenu ? couleur : Styles.couleurMontantDepense(context),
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
          child: _envelopperVisibilite(
            etat,
            child: etat.estMasque
                ? Text('******', style: styleMontant)
                : MontantAnime(
                    montant: montant,
                    animer: animerMontants,
                    formateur: (valeur) => valeur == 0
                        ? FormatMontant.afficherAvecDevise(0)
                        : FormatMontant.afficherAvecSigne(
                            valeur,
                            estRevenu: estRevenu,
                          ),
                    style: styleMontant,
                  ),
          ),
        ),
      ],
    );
  }
}
