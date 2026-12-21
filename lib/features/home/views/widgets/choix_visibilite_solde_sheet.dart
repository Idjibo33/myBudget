import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';

/// Feuille modale affichée au premier lancement pour demander à l'utilisateur
/// s'il souhaite afficher ou masquer son solde à chaque ouverture.
class ChoixVisibiliteSoldeSheet extends StatefulWidget {
  const ChoixVisibiliteSoldeSheet({super.key});

  static Future<EtatVisibiliteSolde?> afficher(BuildContext context) =>
      afficherFeuilleModale<EtatVisibiliteSolde>(
        context,
        builder: (_) => const ChoixVisibiliteSoldeSheet(),
      );

  @override
  State<ChoixVisibiliteSoldeSheet> createState() =>
      _ChoixVisibiliteSoldeSheetState();
}

class _ChoixVisibiliteSoldeSheetState extends State<ChoixVisibiliteSoldeSheet> {
  EtatVisibiliteSolde _selection = EtatVisibiliteSolde.visible;

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: couleurs.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                PhosphorIconsRegular.eyeSlash,
                color: couleurs.primary,
                size: 22,
              ),
            ),
            const Gap(12),
            Expanded(
              child: Text(
                'Affichage du solde',
                style: Styles.texteEnTete,
              ),
            ),
          ],
        ),
        const Gap(10),
        Text(
          'Choisissez si votre solde doit être visible ou masqué par défaut à chaque ouverture de MyBudget.',
          style: Styles.texteCorps.copyWith(
            color: Styles.texteSecondaire(context),
          ),
        ),
        const Gap(16),
        for (final EtatVisibiliteSolde option in EtatVisibiliteSolde.values) ...[
          _OptionVisibilite(
            option: option,
            selectionnee: _selection == option,
            onTap: () {
              Haptiques.selection();
              setState(() => _selection = option);
            },
          ),
          if (option != EtatVisibiliteSolde.values.last) const Gap(10),
        ],
        const Gap(12),
        Text(
          'Modifiable à tout moment dans Réglages. Le bouton œil sur l’accueil reste disponible pour basculer temporairement.',
          style: Styles.texteCorps.copyWith(
            fontSize: 12,
            color: Styles.texteSecondaire(context),
          ),
        ),
        const Gap(20),
        FilledButton(
          onPressed: () {
            Haptiques.selection();
            Navigator.pop(context, _selection);
          },
          child: const Text('Enregistrer mon choix'),
        ),
      ],
    );
  }
}

class _OptionVisibilite extends StatelessWidget {
  final EtatVisibiliteSolde option;
  final bool selectionnee;
  final VoidCallback onTap;

  const _OptionVisibilite({
    required this.option,
    required this.selectionnee,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selectionnee,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selectionnee
                ? couleurs.primaryContainer
                : Styles.surfaceSecondaire(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selectionnee ? couleurs.primary : Styles.bordure(context),
              width: selectionnee ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                option.icone,
                size: 22,
                color: selectionnee
                    ? couleurs.primary
                    : Styles.texteSecondaire(context),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option == EtatVisibiliteSolde.visible
                          ? 'Toujours afficher le solde'
                          : 'Toujours masquer le solde',
                      style: Styles.texteTitre.copyWith(fontSize: 15),
                    ),
                    const Gap(2),
                    Text(
                      option.descriptionDemarrage,
                      style: Styles.texteCorps.copyWith(
                        fontSize: 12,
                        color: Styles.texteSecondaire(context),
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(8),
              Icon(
                selectionnee
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.circle,
                size: 20,
                color: selectionnee
                    ? couleurs.primary
                    : Styles.texteSecondaire(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
