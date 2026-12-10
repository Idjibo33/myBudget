import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/etats/etat_animation_solde.dart';
import 'package:suivi_budget/models/etats/etat_visibilite_solde.dart';
import 'package:suivi_budget/models/helpers/animations_budget.dart';
import 'package:suivi_budget/models/helpers/format_montant.dart';
import 'package:suivi_budget/providers/database_provider.dart';
import 'package:suivi_budget/views/widgets/montant_anime.dart';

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
  EtatAnimationSolde _etatAnimation = EtatAnimationSolde.enAttenteInitiale;
  bool _animerMontants = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final database = context.watch<DatabaseProvider>();
    final (suivant, animer) = _etatAnimation.apresEtatListe(database.etatListe);
    _etatAnimation = suivant;
    _animerMontants = animer;
  }

  Widget _envelopperVisibilite(BuildContext context, {required Widget child}) =>
      _TransitionVisibilite(etat: _etat, child: child);

  @override
  Widget build(BuildContext context) {
    final database = context.watch<DatabaseProvider>();
    final couleurs = Theme.of(context).colorScheme;
    final maintenant = DateTime.now();
    final int revenus = database.revenusDuMois;
    final int depenses = database.depensesDuMois;
    final int solde = database.soldeTotal();
    final int epargne = database.totalEpargne();
    final bool animerMontants = _animerMontants;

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
          child: _envelopperVisibilite(
            context,
            child: _etat.estMasque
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
            context,
            child: _etat.estMasque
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
    String libelle,
    int montant,
    bool estRevenu,
    Color couleur, {
    required bool animerMontants,
  }) {
    final TextStyle styleMontant = Styles.texteMontantCompact.copyWith(
      fontSize: 16,
      color: !estRevenu && !_etat.estMasque && montant > 0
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
          child: _envelopperVisibilite(
            context,
            child: _etat.estMasque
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

/// Révélation discrète (fondu + micro-glissement de 4 px) déclenchée uniquement
/// lors d'un basculement de visibilité du solde, tout en masquant immédiatement
/// l'ancienne valeur dès la première frame.
class _TransitionVisibilite extends StatefulWidget {
  final EtatVisibiliteSolde etat;
  final Widget child;

  const _TransitionVisibilite({required this.etat, required this.child});

  @override
  State<_TransitionVisibilite> createState() => _TransitionVisibiliteState();
}

class _TransitionVisibiliteState extends State<_TransitionVisibilite>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AnimationsBudget.dureeEtat,
    value: 1.0,
  );
  late final CurvedAnimation _courbe = CurvedAnimation(
    parent: _controller,
    curve: AnimationsBudget.courbeArrivee,
  );

  @override
  void didUpdateWidget(covariant _TransitionVisibilite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.etat == oldWidget.etat) {
      return;
    }
    final Duration duree = AnimationsBudget.dureeEffective(
      context,
      AnimationsBudget.dureeEtat,
    );
    if (duree == Duration.zero) {
      _controller.value = 1.0;
      return;
    }
    _controller
      ..duration = duree
      ..forward(from: 0.0);
  }

  @override
  void dispose() {
    _courbe.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduit = AnimationsBudget.animationsReduites(context);
    return AnimatedBuilder(
      animation: _courbe,
      child: widget.child,
      builder: (_, contenu) {
        final double t = reduit ? 1.0 : _courbe.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 4.0),
            child: contenu,
          ),
        );
      },
    );
  }
}
