/// Fréquence du rappel de saisie des transactions.
enum FrequenceRappel {
  quotidien('quotidien', 'Quotidien'),
  hebdomadaire('hebdomadaire', 'Hebdomadaire'),
  mensuel('mensuel', 'Mensuel');

  const FrequenceRappel(this.code, this.libelle);

  final String code;
  final String libelle;

  static FrequenceRappel depuisCode(String? code) => switch (code) {
        'hebdomadaire' => hebdomadaire,
        'mensuel' => mensuel,
        _ => quotidien,
      };
}
