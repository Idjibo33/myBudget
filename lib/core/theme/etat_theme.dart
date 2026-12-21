import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// Préférence d'apparence, modelée explicitement plutôt que par des booléens.
enum ModeTheme { systeme, clair, sombre }

extension ModeThemeX on ModeTheme {
  ThemeMode get themeMode => switch (this) {
    ModeTheme.systeme => ThemeMode.system,
    ModeTheme.clair => ThemeMode.light,
    ModeTheme.sombre => ThemeMode.dark,
  };

  String get libelle => switch (this) {
    ModeTheme.systeme => 'Système',
    ModeTheme.clair => 'Clair',
    ModeTheme.sombre => 'Sombre',
  };

  IconData get icone => switch (this) {
    ModeTheme.systeme => PhosphorIconsRegular.circleHalf,
    ModeTheme.clair => PhosphorIconsRegular.sun,
    ModeTheme.sombre => PhosphorIconsRegular.moon,
  };
}
