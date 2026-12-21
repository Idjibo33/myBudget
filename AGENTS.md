# suivi_budget — notes pour agents

## Branche et périmètre

- `main` = production, `develop` = développement : une seule version de l'app (100 % locale, Floor/SQLite), présente sur les deux branches. Créer les branches de travail depuis `develop` ; les PR destinées à la prod visent `main`.
- Les anciennes branches backend (`backend-firebase`, `backend-supabase`, `feature/navigators`) et les branches de travail obsolètes ont été supprimées localement et sur `origin`. Ne pas les recréer : le projet n'a plus de version cloud.
- Ne pas pusher, merger ou déployer sans accord explicite.
- **Déploiement :** GitHub Pages, source `gh-pages` (branche poussée séparément). Prod : `https://idjibo33.github.io/myBudget/` (push `main`) ; dev : `https://idjibo33.github.io/myBudget/dev/` (push `develop`). Déploiement assuré par `.github/workflows/flutter.yml` via `peaceiris/actions-gh-pages@v4` avec `keep_files: true`. Vercel est déconnecté du dépôt (projet conservé mais plus de lien Git).
- **Convention GitHub Releases (`.github/workflows/flutter.yml`) :**
  - `develop` → met à jour la **Pre-release** glissante taguée `dev` (`--prerelease`). Les fichiers portent des noms stables (`mybudget-dev-android-arm64.apk`, `mybudget-dev-android-armeabi.apk`, `mybudget-dev-linux-x64.tar.gz`, `mybudget-dev-windows-x64.zip`, `mybudget-dev-ios-simulator.zip`) pour permettre des liens de téléchargement direct stables (`/releases/download/dev/...`). Note : GitHub n'affiche pas les `Pre-release` dans le bloc « Releases » de la barre latérale tant qu'aucune release stable (`Latest`) n'a été publiée depuis `main`.
  - `main` → publie une **Release officielle** taguée `v<version>+<github.run_number>` (`--latest`), visible directement dans la barre latérale du dépôt, avec des noms d'assets stables (`mybudget-android-arm64.apk`, `mybudget-android-armeabi.apk`, `mybudget-android.aab`, `mybudget-linux-x64.tar.gz`, `mybudget-windows-x64.zip`, `mybudget-ios-simulator.zip`) accessibles via `/releases/latest/download/...`.
  - Ne jamais inclure de captures d'écran dans `assets/` (elles doivent rester dans `docs/screenshots/`) : `pubspec.yaml` déclare uniquement les assets réellement chargés par l'application.
- Repo, UI et commentaires en français : répondre en français, commits Conventional Commits en français (cf. historique).

## Architecture

Organisation Clean Architecture légère, orientée fonctionnalités :

- `lib/core/` : socle transversal partagé (`config/`, `database/`, `helpers/`, `navigation/`, `theme/`, `widgets/`).
  - `lib/core/theme/constants.dart` : source unique de la palette et des thèmes (`AppTheme.clair`, `AppTheme.sombre`, `Styles`). Palette noir, blanc et teal complétée d'un rouge/corail accessible WCAG AA (`montantDepenseSurClair` / `montantDepenseSurSombre`) pour distinguer dépenses (`-`, flèche descendante) et revenus (teal, `+`, flèche montante).
  - `lib/core/helpers/icones_app.dart` : icônes Phosphor (`Regular` / `Fill`) embarquées localement (`assets/fonts/Phosphor*.ttf`) avec `@staticIconProvider` et `const IconData` natifs (compatibilité Flutter 3.50+ et tree-shaking).
  - `lib/core/database/` : base Floor (`TransactionDatabase`, `transaction_database.g.dart`, `TransactionDao`, `Parametre`), factories web/natif et `DatabaseProvider`.
- `lib/features/` : 5 features autonomes (`home/`, `transactions/`, `budgets/`, `savings/`, `settings/`), découpées selon leurs besoins en `models/`, `providers/`, `services/`, `helpers/` et `views/` (`widgets/`).
- Tous les dossiers sont en `snake_case` minuscule, sans espace : importer avec `package:suivi_budget/...`.

## Vérification (ordre de la CI, `.github/workflows/flutter.yml`)

```sh
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

- La CI installe `libsqlite3-dev` avant les tests : `test/transaction_dao_test.dart` utilise `sqflite_common_ffi` (`sqfliteFfiInit()`, `databaseFactoryFfi`, base en mémoire). Sur Linux sans cette librairie, ce test échoue.
- Test ciblé : `flutter test test/<fichier>.dart`. Fakes partagés dans `test/fixtures/fakes.dart` (`FakeTransactionDao`, `FakeLocalAuth`, `buildTransaction`).
- Avec Flutter 3.50, `flutter analyze` affiche ~49 infos `deprecated_member_use` sur `package:flutter/material.dart` et sort avec le code 1 : c'est préexistant, pas une régression. Distinguer ces infos des vraies erreurs ; traiter la migration au cas par cas si la tâche le demande.

## Câblage à connaître

- `lib/main.dart` appelle `configureDatabaseFactory()` avant `TransactionDatabase.initialize()`, fixe la locale `fr_FR`, puis monte `ModifierTransactionViewProvider`, `ThemeProvider`, `SoldeVisibiliteProvider`, `MiseAJourProvider`, `DatabaseProvider` et `RappelsProvider`.
- `AccueilScreen` (`lib/features/home/views/accueil_screen.dart`) porte l'authentification locale elle-même (`LocalAuth.authenticated`) et la court-circuite sur le web (`kIsWeb`).
- Données Floor : schéma V4. Le DAO expose les transactions triées par `date DESC` via la vue `transactions_affichees`. Le montant est un entier, le type vient de la catégorie et le budget est facultatif pour les revenus et les transactions migrées. Les migrations préservent les transactions et les catégories existantes.
- Web : `lib/core/database/database_factory.dart` exporte conditionnellement `database_factory_web.dart` (`dart.library.js_interop`), qui installe `databaseFactoryFfiWeb`. `web/sqlite3.wasm` et `web/sqflite_sw.js` sont versionnés et nécessaires au stockage IndexedDB.
- Codegen : après une modification de `@Entity`, `@dao` ou `@Database`, lancer `dart run build_runner build --delete-conflicting-outputs` ; `lib/core/database/transaction_database.g.dart` est commité. Un changement de schéma exige de bump la version du `@Database` et une migration.

## Règle de conception (à appliquer toujours)

- Modéliser toute machine à états implicite (booléens ou chaînes combinés, flag global, état dupliqué enfant/parent) dans le dossier `models/` de la feature concernée (ou `lib/core/` si transversal) avec un type explicite (`enum` ou `sealed class`), une transition nommée et un `switch` exhaustif côté UI. Les getters publics existants restent des alias du nouvel état pour préserver les appels.

## Dette confirmée

- `flutter_dotenv` est déclaré mais inutilisé (aucun appel Dart, `.env` ignoré) : aucune configuration par variables d'environnement n'est en place.
- `PROMPT_INITIAL.md` est un prompt de session daté (22/10/2026) conservé tel quel : ses références à `local-storage` et son plan d'audit ponctuel sont obsolètes ; seules ses règles de commit restent valables.
