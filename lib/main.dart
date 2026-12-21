import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/settings/providers/mise_a_jour_provider.dart';
import 'package:suivi_budget/features/transactions/providers/modifier_transaction_view_provider.dart';
import 'package:suivi_budget/features/settings/providers/rappels_provider.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/core/database/database_factory.dart';
import 'package:suivi_budget/core/database/transaction_database.dart';
import 'package:suivi_budget/features/settings/services/rappels_service.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/navigation/responsive_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  Intl.defaultLocale = 'fr_FR';
  final (_, db) = await (
    initializeDateFormatting('fr_FR'),
    TransactionDatabase.initialize(),
  ).wait;
  final database = db.transactionDao;

  runApp(
    //Les providers
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ModifierTransactionViewProvider(),
        ),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (context) =>
              SoldeVisibiliteProvider(database: database)..charger(),
        ),
        ChangeNotifierProvider(create: (context) => MiseAJourProvider()),
        ChangeNotifierProvider(
          create: (context) => DatabaseProvider(database: database)
            ..listenTransactions()
            ..listenDonneesV2()
            ..chargerPlafonds(),
        ),
        ChangeNotifierProxyProvider<DatabaseProvider, RappelsProvider>(
          create: (context) => RappelsProvider(
            database: database,
            service: FlutterRappelsService(),
          )..charger(),
          update: (context, dbProvider, rappels) {
            final RappelsProvider instance =
                rappels ??
                RappelsProvider(
                  database: database,
                  service: FlutterRappelsService(),
                );
            instance.synchroniserObjectifs(dbProvider.objectifs);
            return instance;
          },
        ),
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = context.watch<ThemeProvider>().themeMode;

    return MaterialApp(
      theme: AppTheme.clair,
      darkTheme: AppTheme.sombre,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      home: const ResponsiveShell(),
    );
  }
}
