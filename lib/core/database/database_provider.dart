import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:suivi_budget/core/database/transaction_dao.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/transactions/models/categorie.dart';
import 'package:suivi_budget/features/transactions/models/categories_par_defaut.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';
import 'package:suivi_budget/features/transactions/models/etat_onglet_transaction.dart';
import 'package:suivi_budget/features/transactions/models/etat_operation.dart';
import 'package:suivi_budget/features/budgets/models/periode_budget.dart';
import 'package:suivi_budget/features/transactions/models/type_categorie.dart';
import 'package:suivi_budget/features/budgets/helpers/calcul_budget.dart';
import 'package:suivi_budget/core/helpers/error_snackbar.dart';
import 'package:suivi_budget/core/helpers/success_snackbar.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';

class DatabaseProvider extends ChangeNotifier {
  final TransactionDao database;
  DatabaseProvider({required this.database});

  EtatListeTransactions _etatListe = const EtatListeChargement();
  EtatOperation _etatOperation = const EtatOperationInerte();
  List<Categorie> _categories = const <Categorie>[];
  List<Budget> _tousLesBudgets = const <Budget>[];
  List<ObjectifEpargne> _tousLesObjectifs = const <ObjectifEpargne>[];
  int _revenusMoisCourant = 0;
  int _depensesMoisCourant = 0;

  EtatListeTransactions get etatListe => _etatListe;
  EtatOperation get etatOperation => _etatOperation;
  int get revenusDuMois => _revenusMoisCourant;
  int get depensesDuMois => _depensesMoisCourant;

  // alias conservés pour les widgets et tests existants
  bool get listChargement => _etatListe.enChargement;
  String? get listErreur => _etatListe.messageErreur;
  List<Transaction> get transactionsListe => _etatListe.liste;
  bool get chargement => _etatOperation.enCours;

  List<Categorie> get categories => _categories;

  /// Les enveloppes actives, seules proposées lors d'une saisie.
  List<Budget> get budgets =>
      _tousLesBudgets.where((budget) => !budget.archive).toList();

  Iterable<Categorie> categoriesDuType(TypeCategorie type) =>
      _categories.where((categorie) => categorie.typeCategorie == type);

  List<Categorie> get categoriesDepense =>
      categoriesDuType(TypeCategorie.depense).toList();

  List<Categorie> get categoriesRevenu =>
      categoriesDuType(TypeCategorie.revenu).toList();

  List<Budget> budgetsSelon(bool Function(Budget) filtre) =>
      _tousLesBudgets.where(filtre).toList();

  /// Les objectifs d'épargne actifs (non archivés).
  List<ObjectifEpargne> get objectifs =>
      _tousLesObjectifs.where((o) => !o.archive).toList();

  List<ObjectifEpargne> objectifsSelon(bool Function(ObjectifEpargne) filtre) =>
      _tousLesObjectifs.where(filtre).toList();

  Categorie? categorieEpargne(TypeCategorie type) {
    for (final Categorie c in _categories) {
      if (c.typeCategorie == type) {
        return c;
      }
    }
    return null;
  }

  /// Toutes les écritures renvoient `true` uniquement après une écriture
  /// réussie : l'appelant peut ainsi refuser de fermer un dialogue ou d'effacer
  /// sa saisie. Le snackbar d'erreur reste géré ici, une seule fois.
  Future<bool> addTransaction(
    BuildContext context, {
    required Transaction transaction,
  }) => _executer(
    context: context,
    etiquette: 'addTransaction',
    messageSucces: 'Transaction ajoutée avec succès',
    action: () => database.addTransaction(transaction),
  );

  Future<bool> updateTransaction(
    BuildContext context, {
    required Transaction transaction,
  }) => _executer(
    context: context,
    etiquette: 'updateTransaction',
    messageSucces: 'Transaction modifiée avec succès',
    action: () => database.editTransaction(transaction),
  );

  Future<bool> delteTransaction(BuildContext context, {required int id}) =>
      _executer(
        context: context,
        etiquette: 'delteTransaction',
        messageSucces: 'Transaction supprimé avec succès',
        action: () => database.deleteTransaction(id),
      );

  // ---------- V2 : catégories, enveloppes et modèle d'état vide ----------

  void listenDonneesV2() {
    database.getCategories().listen(
      (categories) => _changerV2(categories: categories),
      onError: (Object error) => log('Error in getCategories: $error'),
    );
    database.getToutBudgets().listen(
      (budgets) => _changerV2(budgets: budgets),
      onError: (Object error) => log('Error in getToutBudgets: $error'),
    );
    database.getToutObjectifs().listen(
      (objectifs) => _changerV2(objectifs: objectifs),
      onError: (Object error) => log('Error in getToutObjectifs: $error'),
    );
  }

  Future<bool> ajouterObjectif(
    BuildContext context, {
    required ObjectifEpargne objectif,
  }) => _executer(
    context: context,
    etiquette: 'ajouterObjectif',
    messageSucces: 'Objectif créé',
    action: () => database.addObjectif(objectif),
  );

  Future<bool> modifierObjectif(
    BuildContext context, {
    required ObjectifEpargne objectif,
  }) => _executer(
    context: context,
    etiquette: 'modifierObjectif',
    messageSucces: 'Objectif mis à jour',
    action: () => database.editObjectif(objectif),
  );

  Future<bool> archiverObjectif(
    BuildContext context, {
    required ObjectifEpargne objectif,
  }) => _executer(
    context: context,
    etiquette: 'archiverObjectif',
    messageSucces: 'Objectif archivé',
    action: () => database.editObjectif(objectif.archiver()),
  );

  Future<bool> desarchiverObjectif(
    BuildContext context, {
    required ObjectifEpargne objectif,
  }) => _executer(
    context: context,
    etiquette: 'desarchiverObjectif',
    messageSucces: 'Objectif réactivé',
    action: () => database.editObjectif(objectif.desarchiver()),
  );

  /// Enregistre un versement ou un retrait sur un objectif d'épargne
  /// sans impacter les totaux de revenus/dépenses.
  Future<bool> enregistrerMouvementEpargne(
    BuildContext context, {
    required ObjectifEpargne objectif,
    required int montant,
    required SensEpargne sens,
    String description = '',
    DateTime? date,
  }) async {
    if (objectif.id == null) {
      if (context.mounted) {
        showErrorSnackbar(context, 'Objectif d’épargne introuvable');
      }
      return false;
    }
    final TypeCategorie type = switch (sens) {
      SensEpargne.alimenter => TypeCategorie.epargneAjout,
      SensEpargne.retirer => TypeCategorie.epargneRetrait,
    };
    final Categorie? cat = categorieEpargne(type);
    if (cat?.id == null) {
      if (context.mounted) {
        showErrorSnackbar(context, 'Catégorie système d’épargne introuvable');
      }
      return false;
    }
    final Transaction mouvement = Transaction(
      montant: montant,
      category: objectif.nom,
      type: type.libelle,
      description: description.trim(),
      date: (date ?? DateTime.now()).toIso8601String(),
      categorieId: cat!.id!,
      budgetId: null,
      objectifId: objectif.id,
    );
    return _executer(
      context: context,
      etiquette: 'enregistrerMouvementEpargne',
      messageSucces: switch (sens) {
        SensEpargne.alimenter => 'Épargne ajoutée avec succès',
        SensEpargne.retirer => 'Retrait enregistré avec succès',
      },
      action: () => database.addTransaction(mouvement),
    );
  }

  /// Montant actuellement épargné sur un objectif donné (jamais négatif).
  int epargneDeLObjectif(ObjectifEpargne objectif) {
    if (objectif.id == null) {
      return 0;
    }
    int total = 0;
    for (final Transaction t in _etatListe.liste) {
      if (t.objectifId != objectif.id) continue;
      if (t.estEpargneAjout) total += t.montant;
      if (t.estEpargneRetrait) total -= t.montant;
    }
    return total < 0 ? 0 : total;
  }

  /// Total net épargné sur l'ensemble des objectifs (actifs et archivés).
  int totalEpargne() {
    int total = 0;
    for (final Transaction t in _etatListe.liste) {
      if (t.estEpargneAjout) total += t.montant;
      if (t.estEpargneRetrait) total -= t.montant;
    }
    return total < 0 ? 0 : total;
  }

  /// Total épargné uniquement sur les objectifs actifs (cohérent avec [totalCiblesEpargne]).
  int totalEpargneActifs() =>
      objectifs.fold(0, (total, objectif) => total + epargneDeLObjectif(objectif));

  /// Somme des cibles des objectifs actifs.
  int totalCiblesEpargne() =>
      objectifs.fold(0, (total, objectif) => total + objectif.cible);

  /// Solde disponible hors montants mis de côté dans les objectifs d'épargne.
  int soldeDisponible() => soldeTotal() - totalEpargne();

  Future<bool> ajouterCategorie(
    BuildContext context, {
    required Categorie categorie,
  }) => _executer(
    context: context,
    etiquette: 'ajouterCategorie',
    messageSucces: 'Catégorie créée',
    action: () => database.addCategorie(categorie),
  );

  Future<bool> renommerCategorie(
    BuildContext context, {
    required Categorie categorie,
    required String nouveauNom,
  }) async {
    // La protection de « Autre » est fondée sur son nom : la laisser renommer
    // la ferait disparaître sans migration de schéma.
    if (estIndispensable(categorie)) {
      const String message = 'La catégorie « Autre » ne peut pas être renommée';
      log('Refus de renommage : $message');
      _changerOperation(const EtatOperationEchec(message));
      if (context.mounted) showErrorSnackbar(context, message);
      return false;
    }
    final Categorie modifiee = categorie.renommer(nouveauNom);
    return _executer(
      context: context,
      etiquette: 'renommerCategorie',
      messageSucces: 'Catégorie renommée',
      action: () => database.editCategorie(modifiee),
    );
  }

  Future<int> nombreTransactionsCategorie(Categorie categorie) async {
    final int? id = categorie.id;
    if (id == null) {
      return 0;
    }
    return await database.nombreTransactionsCategorie(id) ?? 0;
  }

  Future<bool> archiverCategorie(
    BuildContext context, {
    required Categorie categorie,
    String messageSucces = 'Catégorie archivée',
  }) {
    final Categorie archivee = categorie.archiver();
    return _executer(
      context: context,
      etiquette: 'archiverCategorie',
      messageSucces: messageSucces,
      action: () => database.editCategorie(archivee),
    );
  }

  Future<bool> ajouterBudget(BuildContext context, {required Budget budget}) =>
      _executer(
        context: context,
        etiquette: 'ajouterBudget',
        messageSucces: 'Budget créé',
        action: () => database.addBudget(budget),
      );

  Future<bool> changerAutorisationDepassement(
    BuildContext context,
    Budget budget,
    bool autorise,
  ) => _executer(
    context: context,
    etiquette: 'changerAutorisationDepassement',
    messageSucces: 'Règle du budget mise à jour',
    action: () =>
        database.editBudget(budget.changerAutorisationDepassement(autorise)),
  );

  Future<bool> archiverBudget(BuildContext context, {required Budget budget}) {
    final Budget archive = budget.archiver();
    return _executer(
      context: context,
      etiquette: 'archiverBudget',
      messageSucces: 'Budget archivé',
      action: () => database.editBudget(archive),
    );
  }

  Future<bool> desarchiverBudget(
    BuildContext context, {
    required Budget budget,
  }) {
    final Budget desarchive = budget.desarchiver();
    return _executer(
      context: context,
      etiquette: 'desarchiverBudget',
      messageSucces: 'Budget désarchivé',
      action: () => database.editBudget(desarchive),
    );
  }

  Map<String, int> _plafonds = {};

  Future<void> chargerPlafonds() async {
    try {
      final valeur = await database.lireParametre('plafonds_par_periode');
      if (valeur == null) return;
      _plafonds = Map<String, int>.from(jsonDecode(valeur) as Map);
      notifyListeners();
    } catch (error) {
      log('Impossible de charger les plafonds : $error');
    }
  }

  String _clePlafond(Budget budget, DateTime date) =>
      switch (budget.periodeValide) {
        PeriodeLibre() => '${budget.id}:libre',
        _ => '${budget.id}:${date.year}:${date.month}',
      };

  Future<bool> augmenterPlafond(
    BuildContext context,
    Budget budget,
    int plafond,
    DateTime date,
  ) => _executer(
    context: context,
    etiquette: 'augmenterPlafond',
    messageSucces: 'Plafond augmenté',
    action: () async {
      final nouveaux = {..._plafonds, _clePlafond(budget, date): plafond};
      await database.ecrireParametre(
        'plafonds_par_periode',
        jsonEncode(nouveaux),
      );
      _plafonds = nouveaux;
    },
  );

  /// Totaux calculés à partir des dates, sans compteur ni reset stocké.
  TotauxBudget totauxDuBudget(
    Budget budget, {
    DateTime? maintenant,
    int? transactionIgnoree,
  }) {
    if (budget.id == null) {
      return TotauxBudget(alloue: budget.alloue, apporte: 0, depense: 0);
    }
    final Iterable<LigneBudget> lignes = _etatListe.liste
        .where(
          (transaction) =>
              transaction.budgetId == budget.id &&
              transaction.estDepense &&
              (transactionIgnoree == null ||
                  transaction.id != transactionIgnoree),
        )
        .map(
          (transaction) => (
            montant: transaction.montant,
            type: TypeCategorie.depuisCode(transaction.type),
            date: transaction.date,
          ),
        );
    return calculerTotaux(
      alloue:
          _plafonds[_clePlafond(budget, maintenant ?? DateTime.now())] ??
          budget.alloue,
      periode: budget.periodeValide ?? const PeriodeMensuelle(),
      lignes: lignes,
      maintenant: maintenant,
    );
  }

  /// Exécute une écriture et renvoie `true` uniquement si elle a réussi.
  /// Le message reste affiché une seule fois, ici ; le booléen permet aux
  /// dialogues de garder leur saisie ouverte en cas d'échec.
  Future<bool> _executer({
    required BuildContext context,
    required String etiquette,
    required String messageSucces,
    required Future<void> Function() action,
  }) async {
    _changerOperation(const EtatOperationEnCours());
    try {
      await action();
      _changerOperation(EtatOperationSucces(messageSucces));
      if (context.mounted) showSuccessSnackbar(context, messageSucces);
      return true;
    } catch (error) {
      log('Error in $etiquette: $error');
      _changerOperation(EtatOperationEchec(error.toString()));
      if (context.mounted) showErrorSnackbar(context, error.toString());
      return false;
    }
  }

  void _changerOperation(EtatOperation etat) {
    _etatOperation = etat;
    notifyListeners();
  }

  StreamSubscription<List<Transaction>>? _abonnementTransactions;

  void listenTransactions() {
    _abonnementTransactions?.cancel();
    if (_etatListe is EtatListeErreur) {
      _changerListe(const EtatListeChargement());
    }
    _abonnementTransactions = database.getTransactions().listen(
      (transactions) => _changerListe(etatListeApresFlux(transactions)),
      onError: (Object error) {
        log('Error in listenTransactions: $error');
        _changerListe(
          etatListeApresErreur(error, listePrecedente: _etatListe.liste),
        );
      },
    );
  }

  @override
  void dispose() {
    _abonnementTransactions?.cancel();
    super.dispose();
  }

  void _changerListe(EtatListeTransactions etat) {
    _etatListe = etat;
    _recalculerTotauxMoisCourant();
    notifyListeners();
  }

  void _recalculerTotauxMoisCourant() {
    final DateTime maintenant = DateTime.now();
    int revenus = 0;
    int depenses = 0;
    for (final Transaction transaction in _etatListe.liste) {
      final DateTime? date = DateTime.tryParse(transaction.date)?.toLocal();
      if (date?.year != maintenant.year || date?.month != maintenant.month) {
        continue;
      }
      if (transaction.estRevenu) revenus += transaction.montant;
      if (transaction.estDepense) depenses += transaction.montant;
    }
    _revenusMoisCourant = revenus;
    _depensesMoisCourant = depenses;
  }

  void _changerV2({
    List<Categorie>? categories,
    List<Budget>? budgets,
    List<ObjectifEpargne>? objectifs,
  }) {
    if (categories != null) {
      _categories = categories;
    }
    if (budgets != null) {
      _tousLesBudgets = budgets;
    }
    if (objectifs != null) {
      _tousLesObjectifs = objectifs;
    }
    notifyListeners();
  }

  int totalRevenus() {
    return _transactionsFiltrees(
      'Revenu',
    ).fold(0, (total, element) => total + element.montant);
  }

  int totalDepenses() {
    return _transactionsFiltrees(
      'Depense',
    ).fold(0, (total, element) => total + element.montant);
  }

  /// Somme des plafonds actifs, distincte du solde global.
  int totalAlloue() =>
      budgets.fold(0, (total, budget) => total + budget.alloue);

  int soldeTotal() => totalRevenus() - totalDepenses();

  Iterable<Transaction> _transactionsFiltrees(String type) =>
      _etatListe.liste.where((transaction) => transaction.type == type);
}
