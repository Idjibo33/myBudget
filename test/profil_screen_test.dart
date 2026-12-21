import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/etat_theme.dart';
import 'package:suivi_budget/core/config/version_application.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';

void main() {
  testWidgets('la page Réglages propose les trois modes de thème', (tester) async {
    final ThemeProvider theme = ThemeProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: theme,
        child: const MaterialApp(home: Scaffold(body: ProfilScreen())),
      ),
    );

    expect(find.text('Réglages'), findsOneWidget);
    expect(find.text('MyBudget'), findsOneWidget);
    expect(find.text('Apparence'), findsOneWidget);
    expect(find.text('Système'), findsOneWidget);
    expect(find.text('Clair'), findsOneWidget);
    expect(find.text('Sombre'), findsOneWidget);
    expect(find.text('Nom prenom'), findsNothing);
    expect(find.text('email'), findsNothing);

    await tester.tap(find.text('Sombre'));
    await tester.pump();

    expect(theme.mode, ModeTheme.sombre);
    expect(theme.themeMode, ThemeMode.dark);
  });

  testWidgets('la page Réglages affiche la version de l’application', (tester) async {
    final ThemeProvider theme = ThemeProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: theme,
        child: const MaterialApp(
          home: Scaffold(body: ProfilScreen(version: '1.0.0+1')),
        ),
      ),
    );

    expect(find.text('MyBudget'), findsOneWidget);
    expect(find.text('· v1.0.0+1'), findsOneWidget);
  });

  testWidgets('sans injection, la version par défaut reste affichée',
      (tester) async {
    final ThemeProvider theme = ThemeProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: theme,
        child: const MaterialApp(home: Scaffold(body: ProfilScreen())),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('· v${VersionApplication.libelleParDefaut}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
