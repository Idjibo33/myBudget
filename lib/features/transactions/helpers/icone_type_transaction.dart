import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

import 'package:suivi_budget/features/transactions/models/type_categorie.dart';

/// Sens d'une transaction porté par l'icône, en complément de la couleur et du signe.
IconData iconeTypeTransaction(TypeCategorie type) => switch (type) {
      TypeCategorie.revenu => PhosphorIconsRegular.arrowUp,
      TypeCategorie.depense => PhosphorIconsRegular.arrowDown,
      TypeCategorie.epargneAjout => PhosphorIconsFill.piggyBank,
      TypeCategorie.epargneRetrait => PhosphorIconsRegular.piggyBank,
    };
