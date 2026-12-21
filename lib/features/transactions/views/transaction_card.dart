import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/transactions/models/type_categorie.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/features/transactions/helpers/icone_type_transaction.dart';
import 'package:suivi_budget/core/helpers/responsive.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/features/transactions/views/transaction_details_view.dart';

class TransactionCard extends StatelessWidget {
  final Transaction transaction;
  const TransactionCard({super.key, required this.transaction});

  String formaterDate(String date) {
    final DateTime? dateTime = DateTime.tryParse(date);
    if (dateTime == null) {
      return date;
    }
    return DateFormat('dd/MM/yyyy', 'fr_FR').format(dateTime);
  }

  void ouvrirDetails(BuildContext context) {
    Haptiques.leger();
    final Widget details = TransactionDetailsView(transaction: transaction);

    if (Responsive.estGrandEcran(context)) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: details,
          ),
        ),
      );
      return;
    }

    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (context) => details,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TypeCategorie typeCategorie = transaction.typeCategorie;
    final bool estPositif = switch (typeCategorie) {
      TypeCategorie.revenu || TypeCategorie.epargneAjout => true,
      TypeCategorie.depense || TypeCategorie.epargneRetrait => false,
    };
    final Color couleurIcone = estPositif
        ? Styles.couleurRevenu(context)
        : Styles.couleurMontantDepense(context);
    final Color couleurMontant = couleurIcone;
    final IconData icone = iconeTypeTransaction(typeCategorie);
    final String description = transaction.description.trim();
    final bool aDescription =
        description.isNotEmpty &&
        description.toLowerCase() != transaction.category.trim().toLowerCase();

    return InkWell(
      onTap: () => ouvrirDetails(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Styles.bordure(context), width: 1),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Styles.surfaceSecondaire(context),
              ),
              child: Icon(
                icone,
                size: 19,
                color: couleurIcone,
              ),
            ),
            const Gap(12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.category,
                    style: Styles.texteTitre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (aDescription) ...[
                    const Gap(2),
                    Text(
                      description,
                      style: Styles.texteCorps.copyWith(
                        fontSize: 12,
                        color: Styles.texteSecondaire(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const Gap(8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      FormatMontant.afficherAvecSigne(
                        transaction.montant,
                        estRevenu: estPositif,
                        devise: false,
                      ),
                      style: Styles.texteMontantCompact.copyWith(
                        color: couleurMontant,
                      ),
                    ),
                  ),
                  const Gap(2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formaterDate(transaction.date),
                      style: Styles.texteCorps.copyWith(
                        fontSize: 11,
                        color: Styles.texteSecondaire(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
