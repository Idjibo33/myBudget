# MyBudget

[![Flutter CI](https://github.com/Idjibo33/myBudget/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/Idjibo33/myBudget/actions/workflows/flutter.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Idjibo33/myBudget?include_prereleases&label=version)](https://github.com/Idjibo33/myBudget/releases)
[![Plateformes](https://img.shields.io/badge/plateformes-Android%20%7C%20Web%20%7C%20Linux%20%7C%20Windows-00897B)](#télécharger-et-essayer)
[![100 % Hors ligne](https://img.shields.io/badge/données-100%25%20locales%20%26%20hors%20ligne-111111)](PRIVACY.md)

**Suivez vos dépenses, pilotez vos budgets et faites grandir votre épargne en F CFA — 100 % hors ligne, sans compte et sans publicité.**

MyBudget est une application open-source Flutter conçue pour la confidentialité, la clarté et la rapidité : toutes vos données restent exclusivement sur votre appareil (SQLite sur mobile/desktop, IndexedDB sur le Web). Aucun serveur, aucun traqueur, aucune connexion requise.

---

## Télécharger et essayer

> **En 1 clic :** choisissez directement votre plateforme ci-dessous, ou parcourez toutes les versions dans [GitHub Releases](https://github.com/Idjibo33/myBudget/releases).

| Plateforme | Version stable (`main`) | Pré-version test (`develop` · `MyBudget Dev`) |
| :--- | :--- | :--- |
| **Web (sans installation)** | [Ouvrir MyBudget Web](https://idjibo33.github.io/myBudget/) | [Ouvrir MyBudget Dev Web](https://idjibo33.github.io/myBudget/dev/) |
| **Android (64 bits — recommandé)** | [Télécharger l'APK arm64](https://github.com/Idjibo33/myBudget/releases/latest/download/mybudget-android-arm64.apk) | [Télécharger l'APK Dev arm64](https://github.com/Idjibo33/myBudget/releases/download/dev/mybudget-dev-android-arm64.apk) |
| **Android (anciens appareils 32 bits)** | [Télécharger l'APK armeabi](https://github.com/Idjibo33/myBudget/releases/latest/download/mybudget-android-armeabi.apk) | [Télécharger l'APK Dev armeabi](https://github.com/Idjibo33/myBudget/releases/download/dev/mybudget-dev-android-armeabi.apk) |
| **Linux (x64)** | [Télécharger `.tar.gz`](https://github.com/Idjibo33/myBudget/releases/latest/download/mybudget-linux-x64.tar.gz) | [Télécharger Dev `.tar.gz`](https://github.com/Idjibo33/myBudget/releases/download/dev/mybudget-dev-linux-x64.tar.gz) |
| **Windows (x64)** | [Télécharger `.zip`](https://github.com/Idjibo33/myBudget/releases/latest/download/mybudget-windows-x64.zip) | [Télécharger Dev `.zip`](https://github.com/Idjibo33/myBudget/releases/download/dev/mybudget-dev-windows-x64.zip) |
| **iOS (simulateur uniquement)** | [Archive `.zip` non signée](https://github.com/Idjibo33/myBudget/releases/latest/download/mybudget-ios-simulator.zip) | [Archive Dev `.zip`](https://github.com/Idjibo33/myBudget/releases/download/dev/mybudget-dev-ios-simulator.zip) |

<details>
<summary><strong>Notes d'installation (Android, Linux, Windows, iOS)</strong></summary>

- **Android :** `MyBudget Dev` (`com.mybudget.app.dev`) peut être installé **en parallèle** de `MyBudget` (`com.mybudget.app`). Si Android affiche *« Application non installée »* lors d'une mise à jour manuelle, désinstallez d'abord une éventuelle version debug installée via `flutter run` (signature différente) puis réinstallez l'APK.
- **Linux :** décompressez l'archive `.tar.gz` puis exécutez `./bundle/my_budget`.
- **Windows :** décompressez l'archive `.zip` puis lancez `my_budget.exe`.
- **iOS :** les builds CI ciblent le simulateur sans signature Apple ; aucun IPA installable sur iPhone physique n'est publié.

</details>

---

## Aperçu de l'application

Captures réalisées sur un émulateur Pixel 7 avec des données fictives en F CFA.

### Thème clair

| Accueil | Budgets | Rapports | Épargne |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/Accueil.png" width="200" alt="Solde du mois et enveloppes sur l’écran d’accueil"> | <img src="docs/screenshots/Budgets.png" width="200" alt="Solde global et suivi des enveloppes budgétaires"> | <img src="docs/screenshots/Rapports.png" width="200" alt="Total des dépenses et répartition par catégorie"> | <img src="docs/screenshots/Epargne.png" width="200" alt="Total épargné et progression des objectifs"> |

| Nouvelle dépense | Historique | Détail d’un objectif |
| :---: | :---: | :---: |
| <img src="docs/screenshots/Depense.png" width="230" alt="Dépense de 5 000 F CFA affectée au budget Courses"> | <img src="docs/screenshots/Historique.png" width="230" alt="Historique des transactions groupées par journée"> | <img src="docs/screenshots/Objectif.png" width="230" alt="Progression et opérations de l’objectif Voyage à Dakar"> |

### Thème sombre

| Accueil | Nouveau revenu | Réglages |
| :---: | :---: | :---: |
| <img src="docs/screenshots/Accueil_sombre.png" width="230" alt="Solde et enveloppes sur l’accueil en thème sombre"> | <img src="docs/screenshots/Ajouter_sombre.png" width="230" alt="Formulaire d’ajout de revenu en thème sombre"> | <img src="docs/screenshots/Reglages_sombre.png" width="230" alt="Options d’apparence, rappels et protection biométrique en thème sombre"> |

---

## Fonctionnalités

### Mises à jour

Dans **Réglages → Mises à jour**, les applications installées consultent leur canal GitHub Releases. MyBudget Dev consulte la préversion `dev` et MyBudget consulte la dernière version officielle. Sur le Web, la vérification compare la version de l’onglet à celle publiée sur le site. Si une version plus récente est disponible, **Actualiser l’application** charge le nouveau déploiement.

### Tableau de bord clair et instantané

- **Solde centré grand format :** lecture immédiate en `F CFA` avec chiffres tabulaires, montant épargné et mois courant.
- **Synthèse mensuelle :** total des revenus et des dépenses du mois en un coup d'œil.
- **Mode discret configurable :** choix dès le premier lancement d'afficher ou de masquer le solde à l'ouverture (modifiable dans **Réglages**), avec basculement temporaire en un geste depuis l'accueil.
- **Navigation sécurisée :** accès direct (`Dépense`, `Revenu`, `Budget`, `Historique`), barre flottante (`Accueil · Budgets · Épargne · Réglages`) et confirmation avant fermeture sur retour depuis l'accueil.

### Saisie rapide de transactions

- **Formatage en direct & raccourcis :** saisie centrée avec regroupement automatique des milliers (`12 500`), puces de montants fréquents (`1 000`, `5 000`, `10 000`, `25 000`) et validation en ligne.
- **Budget facultatif :** rattachez une dépense à une enveloppe ou enregistrez-la « Sans budget » selon votre besoin.
- **Gestion complète :** consultation, modification et suppression immédiates avec recalcul automatique.

### Enveloppes budgétaires & icônes personnalisées

- **Suivi dès l'accueil :** visualisez vos budgets actifs, le pourcentage consommé et les jours restants.
- **Souplesse au quotidien :** période mensuelle ou libre, icône au choix (20 icônes Phosphor dédiées), puces de plafonds rapides (`25 000`, `50 000`, `100 000`, `200 000`), autorisation ou blocage de dépassement, hausse de plafond et archivage sans perte d'historique.

### Objectifs d'épargne indépendants

- **Cagnottes dédiées :** créez des objectifs d'épargne (cible avec puces rapides `50 000`, `100 000`, `250 000`, `500 000`, icône, note, échéance facultative) totalement séparés des dépenses mensuelles.
- **Alimenter ou retirer :** mouvements rapides avec chips de montants, sans fausser vos totaux de revenus ou dépenses du mois.

### Analyses, rapports & historique

- **Répartition par catégorie :** visualisez où part votre argent sur le mois ou sur une plage personnalisée, filtrable par budget.
- **Historique groupé par journée :** transactions regroupées (`Aujourd'hui`, `Hier`, date) avec filtres instantanés (`Toutes · Revenus · Dépenses · Épargne`).

### Confidentialité, apparence & accessibilité

- **100 % local :** stockage SQLite sur mobile/desktop et IndexedDB sur le Web ([politique de confidentialité](PRIVACY.md)).
- **Biométrie optionnelle :** déverrouillage par empreinte (`local_auth`) activé uniquement si l'appareil le prend en charge.
- **Thèmes clair & sombre & icônes Phosphor :** palette sobre noir, blanc et teal complétée d'un rouge/corail contrasté (WCAG AA) pour distinguer immédiatement dépenses et revenus, réglable sur `Système`, `Clair` ou `Sombre`, avec icônes Phosphor embarquées et écran de démarrage animé.
- **Interface adaptative :** navigation tactile sur téléphone (`< 600 px`), rail compact sur tablette (`600–999 px`) et rail étendu sur desktop (`≥ 1000 px`).

---

## Architecture & CI/CD

- **Stack :** Flutter · Floor / Sqflite (`sqflite_common_ffi` desktop, `sqflite_common_ffi_web` WebAssembly) · Provider · `local_auth` · `package_info_plus` · `flutter_local_notifications`.
- **Organisation de `lib/` (Clean Architecture légère, feature-first) :**

```text
lib/
├── main.dart
├── core/
│   ├── config/        # Saveur (prod/dev) et version de l'application
│   ├── database/      # Floor/SQLite (TransactionDatabase, DAO, factory web/natif, DatabaseProvider)
│   ├── helpers/       # Formatage F CFA, haptiques, animations, icônes Phosphor, utilitaires UI
│   ├── navigation/    # Coque responsive (NavigationBar / NavigationRail), confirmation de sortie
│   ├── theme/         # Palette, AppTheme (clair/sombre), Styles et ThemeProvider
│   └── widgets/       # Composants réutilisables (logo, splash animé, boutons, champs, sélecteur d'icônes)
└── features/
    ├── home/          # Accueil, solde, visibilité au démarrage, biométrie locale
    ├── transactions/  # Modèles transaction/catégorie, ajout/édition, liste groupée, détail
    ├── budgets/       # Enveloppes, jauges, rapports, répartition et gestion des catégories
    ├── savings/       # Objectifs d'épargne, fiche détaillée et mouvements
    └── settings/      # Réglages, rappels locaux et vérification de mises à jour
```

- **Branches :** `main` (production) · `develop` (développement).
- **Releases automatiques (`.github/workflows/flutter.yml`) :**
  - Chaque push sur **`develop`** met à jour la pré-version `dev` (**Pre-release**) et déploie le Web sur `/myBudget/dev/`.
  - Chaque push sur **`main`** publie une version officielle `v<version>+<run_number>` (**Latest**, visible dans la sidebar Releases) et déploie le Web sur `/myBudget/`.
- **Marque & SQLite Web :** `scripts/generate_brand_assets.py` génère le logo et les icônes ; `scripts/setup_web_sqlite.py` aligne `sqlite3.wasm` et `sqflite_sw.js` sur `pubspec.lock`.

---

## Contribuer

Les contributions, retours et idées sont les bienvenus :

1. Créez une branche depuis `develop` (`git checkout -b feat/ma-fonctionnalite origin/develop`).
2. Suivez les conventions du projet (interface et commits Conventional Commits en français, tests unitaires/widgets).
3. Vérifiez `flutter analyze --no-fatal-infos` et `flutter test`, puis ouvrez une Pull Request vers `develop`.

**Éditeur :** MyBudget (Ismaël) — djiboismaelzeno@gmail.com
