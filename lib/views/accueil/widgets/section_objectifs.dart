import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/helpers/haptiques.dart';
import 'package:suivi_budget/models/objectif_epargne.dart';
import 'package:suivi_budget/providers/database_provider.dart';
import 'package:suivi_budget/views/epargne/epargne_screen.dart';
import 'package:suivi_budget/views/epargne/objectif_detail_screen.dart';
import 'package:suivi_budget/views/epargne/widgets/objectif_card.dart';

/// Aperçu discret des objectifs d'épargne actifs sur l'accueil.
///
/// Ne s'affiche que si l'utilisateur a créé au moins un objectif actif,
/// afin de préserver la légèreté de l'accueil pour les nouveaux utilisateurs.
class SectionObjectifs extends StatelessWidget {
  static const int maxApercu = 2;

  const SectionObjectifs({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, database, _) {
        final List<ObjectifEpargne> objectifs = database.objectifs;
        if (objectifs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Gap(24),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Mes objectifs', style: Styles.texteTitre),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Haptiques.leger();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const EpargneScreen(),
                      ),
                    );
                  },
                  child: const Text('Gérer'),
                ),
              ],
            ),
            const Gap(8),
            Column(
              children: [
                for (final ObjectifEpargne objectif
                    in objectifs.take(maxApercu)) ...[
                  ObjectifCard(
                    objectif: objectif,
                    epargne: database.epargneDeLObjectif(objectif),
                    onTap: () {
                      final int? id = objectif.id;
                      if (id == null) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ObjectifDetailScreen(objectifId: id),
                        ),
                      );
                    },
                  ),
                  const Gap(10),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}
