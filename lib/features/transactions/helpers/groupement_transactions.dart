import 'package:suivi_budget/features/transactions/models/transaction.dart';

/// Groupe de transactions partageant la même journée calendaire.
class GroupeTransactions {
  final String libelleDate;
  final List<Transaction> transactions;

  const GroupeTransactions({
    required this.libelleDate,
    required this.transactions,
  });
}

const List<String> _moisCourts = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

/// Regroupe une liste déjà triée par date décroissante en sections journalières
/// (`Aujourd’hui`, `Hier`, ou `29 nov. 2026`).
List<GroupeTransactions> grouperTransactionsParJour(
  List<Transaction> transactions, {
  DateTime? maintenant,
}) {
  if (transactions.isEmpty) {
    return const [];
  }
  final DateTime ref = maintenant ?? DateTime.now();
  final DateTime aujourdhui = DateTime(ref.year, ref.month, ref.day);
  final DateTime hier = aujourdhui.subtract(const Duration(days: 1));

  final Map<String, List<Transaction>> groupes = <String, List<Transaction>>{};
  for (final Transaction transaction in transactions) {
    final String libelle = _libelleJour(
      transaction.date,
      aujourdhui: aujourdhui,
      hier: hier,
    );
    groupes.putIfAbsent(libelle, () => <Transaction>[]).add(transaction);
  }

  return [
    for (final MapEntry<String, List<Transaction>> entry in groupes.entries)
      GroupeTransactions(
        libelleDate: entry.key,
        transactions: List.unmodifiable(entry.value),
      ),
  ];
}

String _libelleJour(
  String dateBrute, {
  required DateTime aujourdhui,
  required DateTime hier,
}) {
  final DateTime? parsed = DateTime.tryParse(dateBrute)?.toLocal();
  if (parsed == null) {
    return dateBrute;
  }
  final DateTime jour = DateTime(parsed.year, parsed.month, parsed.day);
  if (jour == aujourdhui) {
    return 'Aujourd’hui';
  }
  if (jour == hier) {
    return 'Hier';
  }
  return '${jour.day} ${_moisCourts[jour.month - 1]} ${jour.year}';
}
