import 'package:flutter/material.dart';
import 'package:suivi_budget/models/helpers/haptiques.dart';
import 'package:suivi_budget/views/widgets/message_snackbar.dart';
import 'package:top_snackbar_flutter/top_snack_bar.dart';

void showSuccessSnackbar(BuildContext context, message) {
  showTopSnackBar(
    Overlay.of(context),
    MessageSnackbar(message: message.toString(), erreur: false),
  );
  Haptiques.confirmation();
}
