import 'package:floor/floor.dart';

/// Objectif d'épargne indépendant des budgets de dépenses.
///
/// L'épargne accumulée est calculée dynamiquement depuis les mouvements
/// `EpargneAjout` et `EpargneRetrait` rattachés à cet objectif.
@Entity(tableName: 'objectifs_epargne_table')
class ObjectifEpargne {
  ObjectifEpargne({
    this.id,
    required this.nom,
    required this.cible,
    this.icone = 'i-savings',
    this.dateCible,
    this.note,
    this.archive = false,
    String? createdAt,
    String? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now().toIso8601String(),
       updatedAt = updatedAt ?? DateTime.now().toIso8601String();

  @primaryKey
  @ColumnInfo(name: 'id')
  final int? id;

  @ColumnInfo(name: 'nom')
  final String nom;

  /// Montant cible en F CFA (entier strictement positif).
  @ColumnInfo(name: 'cible')
  final int cible;

  @ColumnInfo(name: 'icone')
  final String icone;

  /// Date cible ISO-8601 facultative pour afficher un décompte de jours.
  @ColumnInfo(name: 'date_cible')
  final String? dateCible;

  /// Note ou sous-titre facultatif affiché dans la fiche de détail.
  @ColumnInfo(name: 'note')
  final String? note;

  @ColumnInfo(name: 'archive')
  final bool archive;

  @ColumnInfo(name: 'created_at')
  final String createdAt;

  @ColumnInfo(name: 'updated_at')
  final String updatedAt;

  DateTime? get dateCibleValide =>
      dateCible == null ? null : DateTime.tryParse(dateCible!);

  /// Décompte humain jusqu'à l'échéance, partagé entre carte et fiche détail.
  String? libelleEcheance([DateTime? reference]) {
    final DateTime? fin = dateCibleValide;
    if (fin == null) return null;
    final DateTime maintenant = reference ?? DateTime.now();
    final DateTime jourCourant = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );
    final DateTime jourFin = DateTime(fin.year, fin.month, fin.day);
    final int jours = jourFin.difference(jourCourant).inDays;
    if (jours > 1) return '$jours jours restants';
    if (jours == 1) return '1 jour restant';
    if (jours == 0) return 'Échéance aujourd’hui';
    return 'Échéance dépassée';
  }

  ObjectifEpargne avecHorodatageMiseAJour() => ObjectifEpargne(
    id: id,
    nom: nom,
    cible: cible,
    icone: icone,
    dateCible: dateCible,
    note: note,
    archive: archive,
    createdAt: createdAt,
    updatedAt: DateTime.now().toIso8601String(),
  );

  ObjectifEpargne archiver() => ObjectifEpargne(
    id: id,
    nom: nom,
    cible: cible,
    icone: icone,
    dateCible: dateCible,
    note: note,
    archive: true,
    createdAt: createdAt,
    updatedAt: DateTime.now().toIso8601String(),
  );

  ObjectifEpargne desarchiver() => ObjectifEpargne(
    id: id,
    nom: nom,
    cible: cible,
    icone: icone,
    dateCible: dateCible,
    note: note,
    archive: false,
    createdAt: createdAt,
    updatedAt: DateTime.now().toIso8601String(),
  );
}
