import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';
import 'package:suivi_budget/features/transactions/helpers/groupement_transactions.dart';
import 'package:suivi_budget/core/navigation/naviguer_ajouter_transaction_page.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/features/transactions/views/transaction_card.dart';

class ListTransactionsWidgets extends StatelessWidget {
  /// Nombre maximal de lignes affichées en aperçu non scrollable (accueil).
  /// `null` affiche toute la liste dans un `ListView` scrollable.
  final int? limite;

  const ListTransactionsWidgets({super.key, this.limite});

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, database, child) => switch (database.etatListe) {
        EtatListeChargement() =>
          const Center(child: CircularProgressIndicator()),
        EtatListeErreur(message: final message) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Styles.texteCorps.copyWith(
                      color: Styles.texteSecondaire(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.read<DatabaseProvider>().listenTransactions(),
                    icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        EtatListeVide() => Center(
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
                  const SizedBox(height: 12),
                  Text(
                    'Aucune opération enregistrée',
                    style: Styles.texteCorps.copyWith(
                      color: Styles.texteSecondaire(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => naviguerAjouterTransactionPage(context),
                    icon: const Icon(PhosphorIconsRegular.plus),
                    label: const Text('Ajouter une transaction'),
                  ),
                ],
              ),
            ),
          ),
        EtatListePret(transactions: final transactions) => limite != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final transaction in transactions.take(limite!))
                    TransactionCard(transaction: transaction),
                ],
              )
            : ListeTransactionsGroupees(transactions: transactions),
      },
    );
  }
}

/// Liste scrollable regroupée par journée (`Aujourd’hui`, `Hier`, date).
class ListeTransactionsGroupees extends StatelessWidget {
  final List<Transaction> transactions;

  const ListeTransactionsGroupees({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    final List<GroupeTransactions> groupes = grouperTransactionsParJour(
      transactions,
    );
    return ListView.builder(
      itemCount: groupes.length,
      itemBuilder: (context, index) {
        final GroupeTransactions groupe = groupes[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, index == 0 ? 4 : 16, 20, 6),
              child: Text(
                groupe.libelleDate,
                style: Styles.texteCorps.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Styles.texteSecondaire(context),
                ),
              ),
            ),
            for (final Transaction transaction in groupe.transactions)
              TransactionCard(transaction: transaction),
          ],
        );
      },
    );
  }
}
