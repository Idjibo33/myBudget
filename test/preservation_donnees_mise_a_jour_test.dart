import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:suivi_budget/core/database/transaction_database.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/features/settings/providers/rappels_provider.dart';
import 'package:suivi_budget/features/transactions/models/categorie.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/features/transactions/models/transaction_entity.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Préservation des données utilisateur lors de la mise à jour', () {
    test(
      'une base V4 existante rouverte conserve transactions, budgets, catégories, objectifs et paramètres',
      () async {
        final Directory dossier = await Directory.systemTemp.createTemp(
          'mybudget-v4-preservation-',
        );
        addTearDown(() => dossier.delete(recursive: true));
        final String chemin = '${dossier.path}/transaction_database';

        // 1. Simule une base utilisateur existante avant cette mise à jour (V4)
        final TransactionDatabase ancienneSession =
            await $FloorTransactionDatabase
                .databaseBuilder(chemin)
                .addMigrations([
                  migrationV1VersV2,
                  migrationV2VersV3,
                  migrationV3VersV4,
                ])
                .build();

        await ancienneSession.transactionDao.addCategorie(
          Categorie(
            id: 1,
            nom: 'Salaire',
            type: 'Revenu',
            famille: 'Revenus',
          ),
        );
        await ancienneSession.transactionDao.addCategorie(
          Categorie(
            id: 2,
            nom: 'Courses perso',
            type: 'Depense',
            famille: 'Essentiel',
            personnalisee: true,
          ),
        );
        await ancienneSession.transactionDao.addCategorie(
          Categorie(
            id: 3,
            nom: 'Épargne',
            type: 'EpargneAjout',
            famille: 'Épargne',
          ),
        );
        await ancienneSession.transactionDao.addBudget(
          Budget(
            id: 10,
            nom: 'Alimentation',
            alloue: 75000,
            icone: 'i-cart',
          ),
        );
        await ancienneSession.transactionDao.addBudget(
          Budget(
            id: 11,
            nom: 'Ancien budget',
            alloue: 30000,
            icone: 'i-repeat',
            archive: true,
          ),
        );
        await ancienneSession.transactionDao.addObjectif(
          ObjectifEpargne(
            id: 20,
            nom: 'Voyage à Dakar',
            cible: 250000,
            icone: 'i-flight',
            dateCible: '2027-06-01T00:00:00.000',
            note: 'Billet + hôtel',
          ),
        );
        await ancienneSession.transactionDao.addTransactionEntity(
          TransactionEntity(
            id: 100,
            montant: 300000,
            categorieId: 1,
            budgetId: null,
            description: 'Salaire décembre',
            date: '2026-12-01 09:00:00.000',
          ),
        );
        await ancienneSession.transactionDao.addTransactionEntity(
          TransactionEntity(
            id: 101,
            montant: 18500,
            categorieId: 2,
            budgetId: 10,
            description: 'Marché',
            date: '2026-12-05 14:30:00.000',
          ),
        );
        await ancienneSession.transactionDao.addTransactionEntity(
          TransactionEntity(
            id: 102,
            montant: 50000,
            categorieId: 3,
            budgetId: null,
            objectifId: 20,
            description: 'Versement mensuel',
            date: '2026-12-10 10:00:00.000',
          ),
        );
        // Paramètres déjà enregistrés par l'utilisateur avant la mise à jour
        const String rappelsExistants =
            '{"saisieActive":true,"frequence":"quotidien","heure":20,"minute":30}';
        await ancienneSession.transactionDao.ecrireParametre(
          RappelsProvider.cleParametre,
          rappelsExistants,
        );
        await ancienneSession.close();

        // 2. Réouverture après mise à jour de l'application
        final TransactionDatabase nouvelleSession =
            await $FloorTransactionDatabase
                .databaseBuilder(chemin)
                .addMigrations([
                  migrationV1VersV2,
                  migrationV2VersV3,
                  migrationV3VersV4,
                ])
                .build();
        addTearDown(nouvelleSession.close);
        final dao = nouvelleSession.transactionDao;

        // 3. Le nouvel écran de premier choix de visibilité du solde s'exécute
        final SoldeVisibiliteProvider visibilite = SoldeVisibiliteProvider(
          database: dao,
        );
        await visibilite.charger();
        expect(visibilite.doitAfficherInvite, isTrue);

        await visibilite.definirPreferenceDemarrage(EtatVisibiliteSolde.masque);
        expect(
          await dao.lireParametre(SoldeVisibiliteProvider.cleParametre),
          'masque',
        );

        // 4. Vérification intégrale : aucune donnée existante n'a été altérée ni supprimée
        final List<Transaction> transactions = await dao.getTransactions().first;
        expect(transactions, hasLength(3));
        expect(
          transactions.map((t) => (t.id, t.montant, t.category, t.type)),
          [
            (102, 50000, 'Voyage à Dakar', 'EpargneAjout'),
            (101, 18500, 'Courses perso', 'Depense'),
            (100, 300000, 'Salaire', 'Revenu'),
          ],
        );

        final List<Budget> budgets = await dao.getToutBudgets().first;
        expect(budgets, hasLength(2));
        expect(
          budgets.where((b) => b.id == 10).single.alloue,
          75000,
        );
        expect(
          budgets.where((b) => b.id == 11).single.archive,
          isTrue,
        );

        final List<ObjectifEpargne> objectifs =
            await dao.getToutObjectifs().first;
        expect(objectifs, hasLength(1));
        expect(objectifs.single.nom, 'Voyage à Dakar');
        expect(objectifs.single.cible, 250000);
        expect(objectifs.single.note, 'Billet + hôtel');

        final List<Categorie> categories =
            await dao.getToutesCategories().first;
        expect(categories, hasLength(3));
        expect(
          categories.where((c) => c.id == 2).single.personnalisee,
          isTrue,
        );

        // Le paramètre de rappels préexistant reste strictement intact
        expect(
          await dao.lireParametre(RappelsProvider.cleParametre),
          rappelsExistants,
        );
      },
    );

    test(
      'une base V3 existante migrée vers V4 conserve toutes les données et paramètres',
      () async {
        final Directory dossier = await Directory.systemTemp.createTemp(
          'mybudget-v3-to-v4-',
        );
        addTearDown(() => dossier.delete(recursive: true));
        final String chemin = '${dossier.path}/transaction_database';

        final Database baseV3 = await databaseFactory.openDatabase(
          chemin,
          options: OpenDatabaseOptions(
            version: 3,
            onCreate: (db, _) async {
              await db.execute(
                'CREATE TABLE transactions_table (id INTEGER PRIMARY KEY, montant INTEGER NOT NULL, category TEXT NOT NULL, description TEXT NOT NULL, type TEXT NOT NULL, date TEXT NOT NULL)',
              );
              await db.insert('transactions_table', {
                'id': 1,
                'montant': 125000,
                'category': 'Salaire',
                'description': 'Salaire V3',
                'type': 'Revenu',
                'date': '2026-10-01 08:00:00.000',
              });
              await db.insert('transactions_table', {
                'id': 2,
                'montant': 15000,
                'category': 'Transport',
                'description': 'Essence',
                'type': 'Depense',
                'date': '2026-10-02 09:00:00.000',
              });
              await migrationV1VersV2.migrate(db);
              await migrationV2VersV3.migrate(db);
              await db.insert('budgets_table', {
                'id': 1,
                'nom': 'Transport',
                'alloue': 40000,
                'type_periode': 'mensuel',
                'date_debut': null,
                'date_fin': null,
                'icone': 'i-bus',
                'motif': 'uni',
                'archive': 0,
                'depassement_autorise': 0,
                'created_at': '2026-10-01T08:00:00.000',
                'updated_at': '2026-10-01T08:00:00.000',
              });
              await db.insert('parametres_table', {
                'cle': 'cle_existante',
                'valeur': 'conservee',
              });
            },
          ),
        );
        await baseV3.close();

        final TransactionDatabase migree = await $FloorTransactionDatabase
            .databaseBuilder(chemin)
            .addMigrations([
              migrationV1VersV2,
              migrationV2VersV3,
              migrationV3VersV4,
            ])
            .build();
        addTearDown(migree.close);

        final List<Transaction> transactions =
            await migree.transactionDao.getTransactions().first;
        expect(transactions, hasLength(2));
        expect(transactions.map((t) => t.montant).toList(), [15000, 125000]);

        final List<Budget> budgets =
            await migree.transactionDao.getToutBudgets().first;
        expect(budgets.single.nom, 'Transport');
        expect(budgets.single.alloue, 40000);
        expect(budgets.single.icone, 'i-bus');

        expect(
          await migree.transactionDao.lireParametre('cle_existante'),
          'conservee',
        );

        // L'ajout de la préférence de visibilité du solde n'efface pas la clé V3
        final SoldeVisibiliteProvider visibilite = SoldeVisibiliteProvider(
          database: migree.transactionDao,
        );
        await visibilite.charger();
        await visibilite.definirPreferenceDemarrage(
          EtatVisibiliteSolde.visible,
        );
        expect(
          await migree.transactionDao.lireParametre('cle_existante'),
          'conservee',
        );
      },
    );

    test(
      'tous les codes d’icônes historiques stockés en base restent résolus sans erreur',
      () {
        const List<String> codesHistoriques = [
          'i-wallet',
          'i-savings',
          'i-cart',
          'i-bus',
          'i-car',
          'i-home',
          'i-heart',
          'i-flight',
          'i-book',
          'i-game',
          'i-laptop',
          'i-bag',
          'i-gift',
          'i-bolt',
          'i-restaurant',
          'i-star',
          'i-repeat',
        ];

        for (final String code in codesHistoriques) {
          final icone = IconesBudget.depuisCode(code);
          expect(
            icone.fontFamily,
            'PhosphorRegular',
            reason: 'Le code historique $code doit rester mappé vers Phosphor',
          );
        }
      },
    );
  });
}
