import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/transactions/models/validation_transaction.dart';
import 'package:suivi_budget/core/helpers/error_snackbar.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/montant_input_formatter.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/core/widgets/selecteur_icone.dart';

/// Feuille modale de création ou d'édition d'un objectif d'épargne.
class CreerObjectifSheet extends StatefulWidget {
  final ObjectifEpargne? initial;

  const CreerObjectifSheet({super.key, this.initial});

  static Future<bool?> afficher(
    BuildContext context, {
    ObjectifEpargne? initial,
  }) => afficherFeuilleModale<bool>(
    context,
    builder: (_) => CreerObjectifSheet(initial: initial),
  );

  @override
  State<CreerObjectifSheet> createState() => _CreerObjectifSheetState();
}

class _CreerObjectifSheetState extends State<CreerObjectifSheet> {
  late final TextEditingController _nom = TextEditingController(
    text: widget.initial?.nom ?? '',
  );
  late final TextEditingController _cible = TextEditingController(
    text: widget.initial != null
        ? FormatMontant.pourSaisie(widget.initial!.cible)
        : '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.initial?.note ?? '',
  );
  late String _icone = widget.initial?.icone ?? 'i-savings';
  late DateTime? _dateCible = widget.initial?.dateCibleValide;

  @override
  void dispose() {
    _nom.dispose();
    _cible.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _choisirDateCible() async {
    final DateTime maintenant = DateTime.now();
    final DateTime dateInitiale =
        _dateCible ?? maintenant.add(const Duration(days: 60));
    final DateTime premiereDate = dateInitiale.isBefore(maintenant)
        ? dateInitiale
        : maintenant;
    final DateTime? choisie = await showDatePicker(
      context: context,
      initialDate: dateInitiale,
      firstDate: premiereDate,
      lastDate: DateTime(maintenant.year + 10),
    );
    if (!mounted || choisie == null) {
      return;
    }
    setState(() => _dateCible = choisie);
  }

  Future<void> _enregistrer() async {
    final resultat = validerMontant(_cible.text);
    if (resultat is! MontantValide || _nom.text.trim().isEmpty) {
      showErrorSnackbar(context, 'Nom et montant cible sont nécessaires');
      return;
    }
    final DatabaseProvider db = context.read<DatabaseProvider>();
    final String? noteNettoyee = _note.text.trim().isEmpty
        ? null
        : _note.text.trim();
    final ObjectifEpargne? existant = widget.initial;
    final ObjectifEpargne objectif = ObjectifEpargne(
      id: existant?.id,
      nom: _nom.text.trim(),
      cible: resultat.montant,
      icone: _icone,
      dateCible: _dateCible?.toIso8601String(),
      note: noteNettoyee,
      archive: existant?.archive ?? false,
      createdAt: existant?.createdAt,
    );
    final bool reussi = existant == null
        ? await db.ajouterObjectif(context, objectif: objectif)
        : await db.modifierObjectif(context, objectif: objectif);
    if (reussi && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool estEdition = widget.initial != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          estEdition ? 'Modifier l’objectif' : 'Nouvel objectif d’épargne',
          style: Styles.texteEnTete,
        ),
        const Gap(16),
        TextField(
          controller: _nom,
          decoration: const InputDecoration(labelText: 'Nom de l’objectif'),
        ),
        const Gap(12),
        TextField(
          controller: _cible,
          keyboardType: TextInputType.number,
          inputFormatters: const [MontantInputFormatter()],
          style: Styles.texteMontantCompact,
          decoration: const InputDecoration(
            labelText: 'Montant cible',
            hintText: 'Ex : 100 000',
            suffixText: 'F CFA',
          ),
        ),
        const Gap(10),
        MontantsSuggeresWidget(
          controleur: _cible,
          suggestions: FormatMontant.suggestionsEpargne,
        ),
        const Gap(12),
        TextField(
          controller: _note,
          decoration: const InputDecoration(
            labelText: 'Note courte (facultatif)',
          ),
        ),
        const Gap(14),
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
        const Gap(14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _choisirDateCible,
                icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
                label: Text(
                  _dateCible == null
                      ? 'Date cible (facultatif)'
                      : DateFormat('dd/MM/yyyy', 'fr_FR').format(_dateCible!),
                ),
              ),
            ),
            if (_dateCible != null) ...[
              const Gap(8),
              IconButton(
                tooltip: 'Retirer la date cible',
                onPressed: () => setState(() => _dateCible = null),
                icon: const Icon(PhosphorIconsRegular.x),
              ),
            ],
          ],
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
                    : _enregistrer,
                child: Text(estEdition ? 'Enregistrer' : 'Créer'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
