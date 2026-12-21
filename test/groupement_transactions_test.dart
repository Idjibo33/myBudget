import 'package:flutter_test/flutter_test.dart';
import 'package:suivi_budget/features/transactions/helpers/groupement_transactions.dart';

import 'fixtures/fakes.dart';

void main() {
  test('regroupe les transactions en Aujourd’hui, Hier et dates formatées', () {
    final maintenant = DateTime(2026, 12, 1, 14, 30);
    final transactions = [
      buildTransaction(id: 1, date: DateTime(2026, 12, 1, 10).toIso8601String()),
      buildTransaction(id: 2, date: DateTime(2026, 12, 1, 8).toIso8601String()),
      buildTransaction(id: 3, date: DateTime(2026, 11, 30, 18).toIso8601String()),
      buildTransaction(id: 4, date: DateTime(2026, 11, 25, 12).toIso8601String()),
    ];

    final groupes = grouperTransactionsParJour(
      transactions,
      maintenant: maintenant,
    );

    expect(groupes, hasLength(3));
    expect(groupes[0].libelleDate, 'Aujourd’hui');
    expect(groupes[0].transactions.map((t) => t.id), [1, 2]);
    expect(groupes[1].libelleDate, 'Hier');
    expect(groupes[1].transactions.map((t) => t.id), [3]);
    expect(groupes[2].libelleDate, '25 nov. 2026');
    expect(groupes[2].transactions.map((t) => t.id), [4]);
  });

  test('retourne une liste vide si aucune transaction', () {
    expect(grouperTransactionsParJour(const []), isEmpty);
  });
}
