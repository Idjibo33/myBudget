import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/budgets/models/choix_periode_budget.dart';
import 'package:suivi_budget/features/budgets/models/periode_budget.dart';
import 'package:suivi_budget/features/transactions/models/validation_transaction.dart';
import 'package:suivi_budget/core/helpers/error_snackbar.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/montant_input_formatter.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/core/widgets/selecteur_icone.dart';

/// Création d'une enveloppe : l'utilisateur choisit explicitement sa période.
class CreerBudgetDialog extends StatefulWidget {
  const CreerBudgetDialog({super.key, this.nomInitial});

  final String? nomInitial;

  /// Ouvre le formulaire de création dans une feuille modale (BottomSheet).
  static Future<bool?> afficher(BuildContext context, {String? nomInitial}) =>
      afficherFeuilleModale<bool>(
        context,
        builder: (_) => CreerBudgetDialog(nomInitial: nomInitial),
      );

  @override
  State<CreerBudgetDialog> createState() => _CreerBudgetDialogState();
}

class _CreerBudgetDialogState extends State<CreerBudgetDialog> {
  late final TextEditingController _nom = TextEditingController(
    text: widget.nomInitial,
  );
  bool _depassementAutorise = false;
  String _icone = 'i-wallet';
  final TextEditingController _alloue = TextEditingController();
  final PeriodeBudget _periodeInitiale = const PeriodeMensuelle();
  late PeriodeBudget _periode = _periodeInitiale;

  @override
  void dispose() {
    _nom.dispose();
    _alloue.dispose();
    super.dispose();
  }

  Future<void> choisirPeriodeLibre() async {
    final DateTime maintenant = DateTime.now();
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(maintenant.year - 2),
      lastDate: DateTime(maintenant.year + 2),
      initialDateRange: DateTimeRange(
        start: maintenant,
        end: maintenant.add(const Duration(days: 30)),
      ),
    );
    if (!mounted || range == null) {
      return;
    }
    setState(() {
      _periode = _periodeInitiale.changerPeriode(
        choix: ChoixPeriodeBudget.libre,
        debut: range.start.toIso8601String(),
        fin: range.end.toIso8601String(),
      );
    });
  }

  Future<void> enregistrer() async {
    final resultat = validerMontant(_alloue.text);
    if (resultat is! MontantValide || _nom.text.trim().isEmpty) {
      showErrorSnackbar(context, 'Nom et montant sont nécessaires');
      return;
    }
    final PeriodeBudget periode = _periode;
    final bool reussi = await context.read<DatabaseProvider>().ajouterBudget(
      context,
      budget: Budget(
        nom: _nom.text.trim(),
        alloue: resultat.montant,
        icone: _icone,
        depassementAutorise: _depassementAutorise,
        typePeriode: periode.code,
        dateDebut: periode.debut?.toIso8601String(),
        dateFin: periode.fin?.toIso8601String(),
      ),
    );
    if (reussi && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String periodeLibelle = switch (_periode) {
      PeriodeMensuelle() => 'Mois courant',
      PeriodeLibre(:final debut, :final fin) =>
        '${DateFormat('dd/MM/yyyy', 'fr_FR').format(debut)} → '
            '${DateFormat('dd/MM/yyyy', 'fr_FR').format(fin)}',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Nouveau budget', style: Styles.texteEnTete),
        const Gap(16),
        TextField(
          controller: _nom,
          decoration: const InputDecoration(labelText: 'Nom du budget'),
        ),
        const Gap(12),
        TextField(
          controller: _alloue,
          keyboardType: TextInputType.number,
          inputFormatters: const [MontantInputFormatter()],
          style: Styles.texteMontantCompact,
          decoration: const InputDecoration(
            labelText: 'Plafond de dépenses',
            hintText: 'Ex : 50 000',
            suffixText: 'F CFA',
          ),
        ),
        const Gap(10),
        MontantsSuggeresWidget(
          controleur: _alloue,
          suggestions: FormatMontant.suggestionsBudget,
        ),
        const Gap(8),
        Text(
          'Le plafond ne change pas votre solde global.',
          style: Styles.texteCorps.copyWith(
            fontSize: 12,
            color: Styles.texteSecondaire(context),
          ),
        ),
        const Gap(12),
        Text(
          'Icône',
          style: Styles.texteCorps.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Styles.texteSecondaire(context),
          ),
        ),
        const Gap(8),
        SelecteurIcone(
          selection: _icone,
          onSelected: (code) => setState(() => _icone = code),
        ),
        const Gap(12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Autoriser le dépassement du plafond'),
          value: _depassementAutorise,
          onChanged: (autorise) =>
              setState(() => _depassementAutorise = autorise),
        ),
        const Gap(12),
        SegmentedButton<ChoixPeriodeBudget>(
          segments: [
            for (final choix in ChoixPeriodeBudget.values)
              ButtonSegment(value: choix, label: Text(choix.libelle)),
          ],
          selected: {
            switch (_periode) {
              PeriodeMensuelle() => ChoixPeriodeBudget.mensuel,
              PeriodeLibre() => ChoixPeriodeBudget.libre,
            },
          },
          onSelectionChanged: (selection) async {
            switch (selection.first) {
              case ChoixPeriodeBudget.libre:
                await choisirPeriodeLibre();
              case ChoixPeriodeBudget.mensuel:
                setState(() => _periode = const PeriodeMensuelle());
            }
          },
        ),
        const Gap(8),
        Text(
          periodeLibelle,
          textAlign: TextAlign.center,
          style: Styles.texteCorps,
        ),
        const Gap(20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
            ),
            const Gap(10),
            Expanded(
              child: FilledButton(
                onPressed: context.watch<DatabaseProvider>().chargement
                    ? null
                    : enregistrer,
                child: const Text('Créer'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
