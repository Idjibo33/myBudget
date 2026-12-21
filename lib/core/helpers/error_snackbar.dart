import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/widgets/message_snackbar.dart';
import 'package:top_snackbar_flutter/top_snack_bar.dart';

void showErrorSnackbar(BuildContext context, message) {
  showTopSnackBar(
    Overlay.of(context),
    MessageSnackbar(message: message.toString(), erreur: true),
  );
  Haptiques.alerte();
}
