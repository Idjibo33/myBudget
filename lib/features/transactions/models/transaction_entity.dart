import 'package:floor/floor.dart';

import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/transactions/models/categorie.dart';

/// Ligne stockée en base. Le sens de la transaction n'est pas dupliqué :
/// il est déduit de la catégorie via la jointure dans le DAO.
@Entity(
  tableName: 'transactions_table',
  foreignKeys: [
    ForeignKey(
      childColumns: ['categorie_id'],
      parentColumns: ['id'],
      entity: Categorie,
      onDelete: ForeignKeyAction.restrict,
    ),
    ForeignKey(
      childColumns: ['budget_id'],
      parentColumns: ['id'],
      entity: Budget,
      onDelete: ForeignKeyAction.restrict,
    ),
  ],
)
class TransactionEntity {
  TransactionEntity({
    this.id,
    required this.montant,
    required this.categorieId,
    required this.budgetId,
    this.objectifId,
    required this.description,
    String? date,
    String? createdAt,
    String? updatedAt,
  }) : date = date ?? DateTime.now().toIso8601String(),
       createdAt = createdAt ?? DateTime.now().toIso8601String(),
       updatedAt = updatedAt ?? DateTime.now().toIso8601String();

  @primaryKey
  @ColumnInfo(name: 'id')
  final int? id;

  /// Toujours positif : le signe affiché vient du type de la catégorie.
  @ColumnInfo(name: 'montant')
  final int montant;

  @ColumnInfo(name: 'categorie_id')
  final int categorieId;

  @ColumnInfo(name: 'budget_id')
  final int? budgetId;

  /// Renseigné uniquement pour les mouvements d'épargne (`EpargneAjout` / `EpargneRetrait`).
  @ColumnInfo(name: 'objectif_id')
  final int? objectifId;

  @ColumnInfo(name: 'description')
  final String description;

  @ColumnInfo(name: 'date')
  final String date;

  @ColumnInfo(name: 'created_at')
  final String createdAt;

  @ColumnInfo(name: 'updated_at')
  final String updatedAt;

  TransactionEntity avecHorodatageMiseAJour() => TransactionEntity(
    id: id,
    montant: montant,
    categorieId: categorieId,
    budgetId: budgetId,
    objectifId: objectifId,
    description: description,
    date: date,
    createdAt: createdAt,
    updatedAt: DateTime.now().toIso8601String(),
  );
}
