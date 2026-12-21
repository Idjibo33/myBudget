import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';
import 'package:suivi_budget/features/transactions/models/filtre_transactions.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/views/list_transactions_widgets.dart';

/// Feuille modale affichant l'intégralité des transactions avec un filtre.
///
/// Le filtre est local à la feuille : le widget reste un `StatefulWidget`
/// autonome, alimenté par le `DatabaseProvider` existant via `Consumer`.
class ListeTransactionsSheet extends StatefulWidget {
  const ListeTransactionsSheet({super.key});

  /// Point d'entrée unique, appelé par le bouton « voir tout » de l'accueil.
  static Future<void> afficher(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => const ListeTransactionsSheet(),
      );

  @override
  State<ListeTransactionsSheet> createState() => _ListeTransactionsSheetState();
}

class _ListeTransactionsSheetState extends State<ListeTransactionsSheet> {
  FiltreTransactions _filtre = FiltreTransactions.toutes;

  /// Le titre nomme toujours le filtre actif, y compris « Toutes ».
  String get _titre => switch (_filtre) {
    FiltreTransactions.toutes => 'Toutes les transactions',
    FiltreTransactions.revenus => 'Transactions · Revenus',
    FiltreTransactions.depenses => 'Transactions · Dépenses',
    FiltreTransactions.epargne => 'Transactions · Épargne',
  };

  /// Message d'état vide accordé au filtre, pas seulement à la liste brute.
  String get _messageVide => switch (_filtre) {
    FiltreTransactions.toutes => 'Aucune opération enregistrée',
    FiltreTransactions.revenus => 'Aucun revenu trouvé',
    FiltreTransactions.depenses => 'Aucune dépense trouvée',
    FiltreTransactions.epargne => 'Aucun mouvement d’épargne trouvé',
  };

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.85,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_titre, style: Styles.texteEnTete),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(PhosphorIconsRegular.x),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final FiltreTransactions filtre
                      in FiltreTransactions.values)
                    ChoiceChip(
                      label: Text(filtre.libelle),
                      selected: _filtre == filtre,
                      showCheckmark: false,
                      onSelected: (_) {
                        if (_filtre != filtre) Haptiques.selection();
                        setState(
                          () => _filtre = _filtre.selectionner(filtre),
                        );
                      },
                    ),
                ],
              ),
            ),
            const Gap(12),
            Expanded(
              child: Consumer<DatabaseProvider>(
                builder: (context, database, child) => _corps(database),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _corps(DatabaseProvider database) {
    if (_filtre == FiltreTransactions.toutes) {
      // Aucune transformation : on réutilise le composant de l'accueil.
      return const ListTransactionsWidgets();
    }

    return switch (database.etatListe) {
      EtatListeChargement() => const Center(child: CircularProgressIndicator()),
      EtatListeErreur(message: final message) => _messageCentre(message),
      EtatListeVide() => _etatVide(),
      EtatListePret(transactions: final transactions) => _listeFiltree(
        transactions,
      ),
    };
  }

  Widget _listeFiltree(List<Transaction> transactions) {
    final List<Transaction> visibles = transactions
        .where(_filtre.accepte)
        .toList(growable: false);
    if (visibles.isEmpty) {
      return _etatVide();
    }
    return ListeTransactionsGroupees(transactions: visibles);
  }

  Widget _etatVide() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsRegular.receipt,
              size: 40,
              color: Styles.texteSecondaire(context),
            ),
            const Gap(12),
            Text(
              _messageVide,
              style: Styles.texteCorps.copyWith(
                color: Styles.texteSecondaire(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _messageCentre(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Styles.texteCorps.copyWith(
            color: Styles.texteSecondaire(context),
          ),
        ),
      ),
    );
  }
}
