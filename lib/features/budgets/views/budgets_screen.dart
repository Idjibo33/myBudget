import 'package:suivi_budget/features/budgets/views/widgets/augmenter_plafond.dart';
import 'package:suivi_budget/features/budgets/models/vue_budgets.dart';
import 'package:suivi_budget/features/budgets/views/rapports_view.dart';
import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/budgets/models/etat_filtre_budget.dart';
import 'package:suivi_budget/features/budgets/models/modele_etat_vide.dart';
import 'package:suivi_budget/features/budgets/models/onglet_analyse.dart';
import 'package:suivi_budget/features/budgets/models/periode_budget.dart';
import 'package:suivi_budget/features/budgets/helpers/calcul_budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/features/transactions/helpers/icone_type_transaction.dart';
import 'package:suivi_budget/features/budgets/helpers/repartition.dart';
import 'package:suivi_budget/core/helpers/responsive.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/budgets/views/widgets/budget_card.dart';
import 'package:suivi_budget/features/budgets/views/widgets/carte_budget_vide.dart';
import 'package:suivi_budget/features/budgets/views/widgets/creer_budget_dialog.dart';
import 'package:suivi_budget/features/budgets/views/widgets/empty_state_card.dart';
import 'package:suivi_budget/features/budgets/views/widgets/panel_categories.dart';
import 'package:suivi_budget/features/budgets/views/widgets/repartition_categories.dart';
import 'package:suivi_budget/features/budgets/views/widgets/jauge_budget.dart';

/// Écran Budgets/Analyses de la V2, inspiré de la variante D validée :
/// enveloppes épinglées à gauche sur grand écran, sections empilées sur mobile.
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key, this.budgetInitialId});

  final int? budgetInitialId;

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  VueBudgets _section = VueBudgets.mesBudgets;
  EtatFiltreBudget _filtre = EtatFiltreBudget.enCours;
  OngletAnalyse _onglet = OngletAnalyse.enveloppes;
  late int? _selectionId = widget.budgetInitialId;

  void changerFiltre(EtatFiltreBudget filtre) {
    if (filtre != _filtre) Haptiques.selection();
    setState(() => _filtre = filtre);
  }

  void changerOnglet(OngletAnalyse onglet) {
    if (onglet != _onglet) Haptiques.selection();
    setState(() => _onglet = onglet);
  }

  Future<void> archiverBudget(Budget budget) =>
      context.read<DatabaseProvider>().archiverBudget(context, budget: budget);

  Future<void> desarchiverBudget(Budget budget) => context
      .read<DatabaseProvider>()
      .desarchiverBudget(context, budget: budget);

  void ouvrirCreationBudget() {
    Haptiques.leger();
    CreerBudgetDialog.afficher(context);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, database, child) {
        final bool archives = switch (_filtre) {
          EtatFiltreBudget.enCours => false,
          EtatFiltreBudget.archives => true,
        };
        final List<Budget> budgets = database.budgetsSelon(
          (budget) => budget.archive == archives,
        );
        final Budget? budget =
            budgets.where((item) => item.id == _selectionId).firstOrNull ??
            budgets.firstOrNull;
        final List<Transaction> transactions =
            budget == null || budget.id == null
            ? database.transactionsListe
            : database.transactionsListe
                  .where((item) => item.budgetId == budget.id)
                  .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Budgets & analyses'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: SegmentedButton<VueBudgets>(
                segments: const [
                  ButtonSegment(
                    value: VueBudgets.mesBudgets,
                    label: Text('Mes budgets'),
                  ),
                  ButtonSegment(
                    value: VueBudgets.rapports,
                    label: Text('Rapports'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (choix) {
                  if (choix.single != _section) Haptiques.selection();
                  setState(() => _section = choix.single);
                },
              ),
            ),
          ),
          floatingActionButton: _section == VueBudgets.rapports
              ? null
              : FloatingActionButton(
                  onPressed: ouvrirCreationBudget,
                  tooltip: 'Nouveau budget',
                  child: const Icon(PhosphorIconsRegular.plus),
                ),
          body: switch (_section) {
            VueBudgets.rapports => const RapportsView(),
            VueBudgets.mesBudgets => LayoutBuilder(
              builder: (context, constraints) {
                final Widget contenuHero = _Hero(
                  database: database,
                  budget: budget,
                );
                final Widget contenuBudgets = _Budgets(
                  budgets: budgets,
                  budget: budget,
                  database: database,
                  filtre: _filtre,
                  changerFiltre: changerFiltre,
                  selectionner: (choix) {
                    if (choix.id != _selectionId) Haptiques.selection();
                    setState(() => _selectionId = choix.id);
                  },
                  creer: ouvrirCreationBudget,
                  archiver: archiverBudget,
                  desarchiver: desarchiverBudget,
                );
                final List<LigneRepartition> lignes = repartitionParCategorie(
                  transactions: transactions,
                  categories: database.categories,
                );
                final List<Transaction> recents = transactions.take(3).toList();
                final String titreRepartition = budget == null
                    ? 'Répartition globale'
                    : 'Répartition · ${budget.nom}';
                final bool archivesVides = archives && budgets.isEmpty;
                final Widget contenuCharts = _Charts(
                  lignes: lignes,
                  recents: recents,
                  titre: titreRepartition,
                  archivesVides: archivesVides,
                );
                const Widget contenuCategories = PanelCategories();

                if (constraints.maxWidth < Responsive.mobileMax) {
                  final Widget contenuOnglet = _contenuOnglet(
                    _onglet,
                    budgets: contenuBudgets,
                    repartition: archivesVides
                        ? const _AnalysesArchivesVides()
                        : _Repartition(titre: titreRepartition, lignes: lignes),
                    transactions: archivesVides
                        ? const _AnalysesArchivesVides()
                        : _Transactions(transactions: recents),
                    categories: contenuCategories,
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        contenuHero,
                        const Gap(16),
                        _OngletsBudget(
                          actif: _onglet,
                          selectionner: changerOnglet,
                        ),
                        const Gap(16),
                        contenuOnglet,
                      ],
                    ),
                  );
                }

                if (constraints.maxWidth < Responsive.tableauMax) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 220,
                          child: SingleChildScrollView(child: contenuBudgets),
                        ),
                        const Gap(12),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                contenuHero,
                                const Gap(16),
                                contenuCharts,
                                const Gap(16),
                                contenuCategories,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 280,
                        child: SingleChildScrollView(child: contenuBudgets),
                      ),
                      const Gap(20),
                      Expanded(
                        flex: 3,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              contenuHero,
                              const Gap(16),
                              contenuCharts,
                            ],
                          ),
                        ),
                      ),
                      const Gap(20),
                      const SizedBox(
                        width: 260,
                        child: SingleChildScrollView(
                          child: contenuCategories,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          },
        );
      },
    );
  }
}

/// Sélection exhaustive d'un seul contenu mobile : la page ne stack plus
/// toutes les sections à la fois.
Widget _contenuOnglet(
  OngletAnalyse onglet, {
  required Widget budgets,
  required Widget repartition,
  required Widget transactions,
  required Widget categories,
}) => switch (onglet) {
  OngletAnalyse.enveloppes => budgets,
  OngletAnalyse.repartition => repartition,
  OngletAnalyse.transactions => transactions,
  OngletAnalyse.categories => categories,
};

class _OngletsBudget extends StatelessWidget {
  const _OngletsBudget({required this.actif, required this.selectionner});

  final OngletAnalyse actif;
  final ValueChanged<OngletAnalyse> selectionner;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final onglets = OngletAnalyse.values;
    Widget bouton(OngletAnalyse onglet) {
      final selectionne = actif == onglet;
      final couleur = selectionne ? couleurs.primary : couleurs.onSurface;
      return Semantics(
        selected: selectionne,
        child: OutlinedButton(
          onPressed: () => selectionner(onglet),
          style: OutlinedButton.styleFrom(
            foregroundColor: couleur,
            backgroundColor: selectionne ? couleurs.primaryContainer : null,
            side: BorderSide(
              color: selectionne ? couleurs.primary : couleurs.outlineVariant,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            textStyle: TextStyle(
              fontFamily: Styles.police,
              fontSize: 13,
              fontWeight: selectionne ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Icon(onglet.icone, size: 16),
              Text(onglet.libelle, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    Widget rangee(int debut) => Row(
      children: [
        Expanded(child: bouton(onglets[debut])),
        const Gap(8),
        Expanded(child: bouton(onglets[debut + 1])),
      ],
    );

    return Column(children: [rangee(0), const Gap(8), rangee(2)]);
  }
}

class _Hero extends StatelessWidget {
  final DatabaseProvider database;
  final Budget? budget;

  const _Hero({
    required this.database,
    required this.budget,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            'SOLDE GLOBAL',
            textAlign: TextAlign.center,
            style: Styles.texteCorps.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
              color: Styles.texteSecondaire(context),
            ),
          ),
        ),
        const Gap(4),
        Center(
          child: Text(
            FormatMontant.afficherAvecDevise(database.soldeTotal()),
            textAlign: TextAlign.center,
            style: Styles.texteMontant,
          ),
        ),
        if (budget != null) ...[
          const Gap(16),
          Builder(
            builder: (context) {
              final TotauxBudget totaux = database.totauxDuBudget(budget!);
              final String periodeTexte = switch (budget!.periodeValide) {
                null => 'Mensuel',
                PeriodeMensuelle() => 'Mensuel',
                PeriodeLibre(:final debut, :final fin) =>
                  '${debut.day.toString().padLeft(2, '0')}/${debut.month.toString().padLeft(2, '0')} – '
                      '${fin.day.toString().padLeft(2, '0')}/${fin.month.toString().padLeft(2, '0')}',
              };
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Styles.surfaceSecondaire(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Styles.bordure(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        'Reste à dépenser · ${budget!.nom}',
                        textAlign: TextAlign.center,
                        style: Styles.texteCorps.copyWith(
                          fontSize: 12,
                          color: Styles.texteSecondaire(context),
                        ),
                      ),
                    ),
                    const Gap(4),
                    Center(
                      child: Text(
                        FormatMontant.afficherAvecDevise(totaux.disponible),
                        textAlign: TextAlign.center,
                        style: Styles.texteMontant.copyWith(fontSize: 26),
                      ),
                    ),
                    const Gap(10),
                    JaugeBudget(totaux: totaux),
                    const Gap(8),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            periodeTexte,
                            style: Styles.texteCorps.copyWith(
                              fontSize: 12,
                              color: Styles.texteSecondaire(context),
                            ),
                          ),
                          Text(
                            'Plafond : ${FormatMontant.afficherAvecDevise(totaux.alloue)}',
                            style: Styles.texteCorps.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Styles.texteSecondaire(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!budget!.archive) ...[
                      const Gap(12),
                      const Divider(),
                      const Gap(6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PopupMenuButton<bool>(
                            tooltip: 'Règle de dépassement',
                            onSelected: (autorise) =>
                                database.changerAutorisationDepassement(
                                  context,
                                  budget!,
                                  autorise,
                                ),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: false,
                                child: Text('Bloquer le dépassement'),
                              ),
                              PopupMenuItem(
                                value: true,
                                child: Text('Autoriser avec avertissement'),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                budget!.depassementAutorise
                                    ? 'Dépassement autorisé · Modifier'
                                    : 'Dépassement bloqué · Modifier',
                                style: Styles.texteCorps.copyWith(
                                  fontSize: 13,
                                  color: Styles.texteSecondaire(context),
                                ),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => proposerHaussePlafond(
                              context,
                              database,
                              budget!,
                              DateTime.now(),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Augmenter le plafond'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _Budgets extends StatelessWidget {
  final List<Budget> budgets;
  final Budget? budget;
  final DatabaseProvider database;
  final EtatFiltreBudget filtre;
  final void Function(EtatFiltreBudget) changerFiltre;
  final void Function(Budget) selectionner;
  final VoidCallback creer;
  final Future<void> Function(Budget) archiver;
  final Future<void> Function(Budget) desarchiver;

  const _Budgets({
    required this.budgets,
    required this.budget,
    required this.database,
    required this.filtre,
    required this.changerFiltre,
    required this.selectionner,
    required this.creer,
    required this.archiver,
    required this.desarchiver,
  });

  @override
  Widget build(BuildContext context) {
    final Widget contenuEtatVide = switch (filtre) {
      EtatFiltreBudget.enCours => CarteBudgetVide(
        modele: ModeleEtatVide.parDefaut,
        onAction: creer,
      ),
      EtatFiltreBudget.archives => EmptyStateCard(
        modele: ModeleEtatVide.archivesVides,
        onAction: () => changerFiltre(EtatFiltreBudget.enCours),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (filtre) {
          EtatFiltreBudget.enCours => 'Budgets en cours',
          EtatFiltreBudget.archives => 'Budgets archivés',
        }, style: Styles.texteTitre),
        const Gap(6),
        SegmentedButton<EtatFiltreBudget>(
          segments: [
            for (final value in EtatFiltreBudget.values)
              ButtonSegment(value: value, label: Text(value.libelle)),
          ],
          selected: {filtre},
          onSelectionChanged: (selection) => changerFiltre(selection.first),
        ),
        const Gap(12),
        if (budgets.isEmpty)
          contenuEtatVide
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final enveloppe in budgets)
                BudgetCard(
                  budget: enveloppe,
                  totaux: database.totauxDuBudget(enveloppe),
                  selectionnee: enveloppe.id == budget?.id,
                  pleineLargeur: true,
                  onTap: () => selectionner(enveloppe),
                  onArchive: enveloppe.archive
                      ? null
                      : () => archiver(enveloppe),
                  onDesarchiver: enveloppe.archive
                      ? () => desarchiver(enveloppe)
                      : null,
                ),
            ],
          ),
        if (!(filtre == EtatFiltreBudget.enCours && budgets.isEmpty)) ...[
          const Gap(12),
          OutlinedButton.icon(
            onPressed: creer,
            icon: const Icon(PhosphorIconsRegular.plus),
            label: const Text('Nouveau budget'),
          ),
        ],
      ],
    );
  }
}

class _Charts extends StatelessWidget {
  final List<LigneRepartition> lignes;
  final List<Transaction> recents;
  final String titre;
  final bool archivesVides;

  const _Charts({
    required this.lignes,
    required this.recents,
    required this.titre,
    this.archivesVides = false,
  });

  @override
  Widget build(BuildContext context) {
    if (archivesVides) {
      return const _AnalysesArchivesVides();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Repartition(titre: titre, lignes: lignes),
        const Gap(16),
        _Transactions(transactions: recents),
      ],
    );
  }
}

class _AnalysesArchivesVides extends StatelessWidget {
  const _AnalysesArchivesVides();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Analyses', style: Styles.texteTitre),
        Gap(8),
        Text('Aucune donnée archivée.', style: Styles.texteCorps),
      ],
    );
  }
}

class _Repartition extends StatelessWidget {
  final String titre;
  final List<LigneRepartition> lignes;

  const _Repartition({required this.titre, required this.lignes});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titre, style: Styles.texteTitre),
        const Gap(8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: RepartitionCategories(lignes: lignes),
          ),
        ),
      ],
    );
  }
}

class _Transactions extends StatelessWidget {
  final List<Transaction> transactions;

  const _Transactions({required this.transactions});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dernières transactions', style: Styles.texteTitre),
        const Gap(4),
        for (final transaction in transactions)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              iconeTypeTransaction(transaction.typeCategorie),
              size: 18,
              color: transaction.estRevenu
                  ? Styles.couleurRevenu(context)
                  : Styles.couleurDepense(context),
            ),
            title: Text(transaction.description, style: Styles.texteCorps),
            subtitle: Text(transaction.category, style: Styles.texteCorps),
            trailing: Text(
              FormatMontant.afficherAvecSigne(
                transaction.montant,
                estRevenu: transaction.estRevenu,
              ),
              style: Styles.texteCorps.copyWith(
                fontWeight: FontWeight.w600,
                color: transaction.estRevenu
                    ? Styles.couleurRevenu(context)
                    : Styles.couleurMontantDepense(context),
              ),
            ),
          ),
      ],
    );
  }
}
