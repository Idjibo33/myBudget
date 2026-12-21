import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';

/// Notification monochrome : le teal marque la réussite, le contraste marque
/// l’erreur.
class MessageSnackbar extends StatelessWidget {
  final String message;
  final bool erreur;

  const MessageSnackbar({
    super.key,
    required this.message,
    required this.erreur,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;
    final Color accent = erreur
        ? couleurs.onInverseSurface
        : couleurs.primary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: couleurs.inverseSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Row(
        children: [
          Icon(
            erreur
                ? PhosphorIconsRegular.warningCircle
                : PhosphorIconsRegular.checkCircle,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Styles.texteCorps.copyWith(
                color: couleurs.onInverseSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
