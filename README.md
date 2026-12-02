# MyBudget

[![Flutter CI](https://github.com/Idjibo33/suivi_budget/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/Idjibo33/suivi_budget/actions/workflows/flutter.yml)

**Suivez vos dépenses, pilotez vos budgets et gardez le contrôle de votre argent en F CFA — 100 % hors ligne, sans compte et sans publicité.**

MyBudget privilégie la confidentialité, la clarté et la rapidité : toutes vos données restent exclusivement sur votre appareil. Aucun serveur, aucun traqueur, aucune connexion requise.

- **Essayer immédiatement sur le Web :** [idjibo33.github.io/suivi_budget/](https://idjibo33.github.io/suivi_budget/) *(version dev : [/dev/](https://idjibo33.github.io/suivi_budget/dev/))*
- **Télécharger pour Android, Linux ou Windows :** récupérez la dernière version depuis la page [GitHub Releases](https://github.com/Idjibo33/suivi_budget/releases) *(versions stables et pré-versions `dev` disponibles en téléchargement direct)*.

---

## Aperçu de l'application

### Thème clair

| Accueil | Budgets & analyses | Nouvelle dépense | Historique |
| :---: | :---: | :---: | :---: |
| <img src="assets/images/Accueil.png" width="200" alt="Écran d'accueil en thème clair"> | <img src="assets/images/Budgets.png" width="200" alt="Écran Budgets et analyses en thème clair"> | <img src="assets/images/Depense.png" width="200" alt="Formulaire d'ajout de dépense en thème clair"> | <img src="assets/images/Historique.png" width="200" alt="Feuille d'historique groupé par journée en thème clair"> |

### Thème sombre

| Accueil | Nouveau revenu | Profil & apparence |
| :---: | :---: | :---: |
| <img src="assets/images/Accueil_sombre.png" width="230" alt="Écran d'accueil en thème sombre"> | <img src="assets/images/Ajouter_sombre.png" width="230" alt="Formulaire d'ajout de revenu en thème sombre"> | <img src="assets/images/Profil_sombre.png" width="230" alt="Écran Profil et choix du thème en mode sombre"> |

---

## Fonctionnalités

### Tableau de bord clair et instantané

- **Solde centré grand format :** lecture immédiate en `F CFA` avec chiffres tabulaires et indicateur du mois en cours.
- **Synthèse mensuelle :** total des revenus et des dépenses du mois en un coup d'œil.
- **Mode discret :** masquez ou révélez simultanément le solde, les revenus et les dépenses en un geste.
- **4 actions rapides :** boutons circulaires dédiés (`Dépense`, `Revenu`, `Budget`, `Historique`) et barre de navigation flottante.

### Saisie rapide de transactions

- **Montant grand format & raccourcis :** saisie centrée avec puces de montants fréquents (`1 000`, `5 000`, `10 000`, `25 000`) et validation en ligne.
- **Budget facultatif :** rattachez une dépense à une enveloppe ou enregistrez-la « Sans budget » selon votre besoin.
- **Gestion complète :** consultation, modification et suppression immédiates, avec recalcul automatique du solde et des enveloppes.

### Enveloppes budgétaires

- **Carrousel dès l'accueil :** suivez vos budgets actifs et votre reste à dépenser sans quitter l'écran principal.
- **Création en feuille modale :** définissez un plafond mensuel ou sur une période libre, avec blocage ou alerte de dépassement.
- **Souplesse au quotidien :** augmentez un plafond à tout moment ou archivez un budget terminé sans perdre son historique.

### Analyses, rapports & catégories

- **Répartition par catégorie :** visualisez où part votre argent sur le mois ou sur une plage de dates personnalisée.
- **Rapports filtrables :** filtrez les analyses par budget pour isoler un poste de dépense précis.
- **Catégories personnalisées :** créez, renommez ou organisez vos catégories de revenus et de dépenses.

### Historique groupé par journée

- **Lecture chronologique :** transactions regroupées par jour (`Aujourd'hui`, `Hier`, date) dans une feuille dédiée.
- **Filtres instantanés :** basculez entre `Toutes`, `Revenus` et `Dépenses` en un appui.

### Confidentialité, apparence & confort

- **100 % local :** stockage SQLite sur mobile/desktop et IndexedDB sur le Web. Aucun compte requis, aucune donnée envoyée sur Internet.
- **Biométrie optionnelle :** déverrouillage par empreinte (`local_auth`) activé **uniquement si l'appareil prend réellement en charge la biométrie** ; sinon l'accueil s'ouvre directement, sans dialogue bloquant.
- **Thèmes clair & sombre :** palette sobre noir, blanc et teal (contrastes vérifiés au seuil WCAG AA), réglable sur `Système`, `Clair` ou `Sombre` depuis la page Profil.
- **Interface adaptative :** navigation tactile sur téléphone (`< 600 px`), rail compact sur tablette (`600–999 px`) et rail étendu sur desktop (`≥ 1000 px`).

---

## Plateformes & téléchargement

| Plateforme | Production (`main`) | Développement (`develop`) |
| :--- | :--- | :--- |
| **Web** | [idjibo33.github.io/suivi_budget/](https://idjibo33.github.io/suivi_budget/) | [idjibo33.github.io/suivi_budget/dev/](https://idjibo33.github.io/suivi_budget/dev/) |
| **Android** | APK signé installable + AAB Play Console | APK signé installable (`MyBudget Dev`) |
| **Linux** | Archive `.tar.gz` | Archive `.tar.gz` |
| **Windows** | Archive `.zip` | Archive `.zip` |
| **iOS** | Build simulateur non signé (`.app`) | Build simulateur non signé (`.app`) |

> **Limite iOS :** les builds iOS sont produits pour simulateur, sans signature. Ils ne sont pas installables sur un appareil physique ni publiables sur l'App Store. Aucun IPA signé n'est généré.

> **Publication :** chaque merge sur `develop` met à jour automatiquement la pré-version **Pre-release** (`dev`) et chaque merge sur `main` publie une **Release** officielle dans l'onglet [Releases](https://github.com/Idjibo33/suivi_budget/releases). Aucun déploiement automatique sur les stores : l'AAB de production reste téléversé manuellement dans la Play Console.

---

## Informations projet & technique

- **Branches :** `main` (production) · `develop` (développement). Une seule version de l'app : 100 % locale, sans backend.
- **Nom affiché :** `MyBudget` en production, `MyBudget Dev` en développement.
- **Identifiants :** `com.mybudget.app` (prod), `com.mybudget.app.dev` (dev).
- **Éditeur :** MyBudget (Ismaël) — djiboismaelzeno@gmail.com.
- **Technologies :** Flutter · Floor / Sqflite (FFI sur desktop, WebAssembly sur Web) · Provider · `local_auth` · GitHub Actions & GitHub Pages.

### Releases & CI/CD

Un push sur `main` ou `develop` déclenche le workflow GitHub Actions qui :

1. Vérifie le code (`flutter analyze --no-fatal-infos`, `flutter test`, `flutter build web --release`).
2. Construit les artifacts pour chaque plateforme avec le flavor déduit de la branche (`1.0.0+<github.run_number>`).
3. Déploie le Web sur GitHub Pages : racine pour `main`, `/dev/` pour `develop` (en conservant les fichiers existants).

### Identité visuelle & stockage Web

- **Marque :** le logo, la police **Poppins** (licence OFL dans `assets/fonts/`) et les icônes de toutes les plateformes dérivent d'une seule marque géométrique régénérable via `scripts/generate_brand_assets.py`.
- **SQLite Web :** `scripts/setup_web_sqlite.py` aligne `sqlite3.wasm` et `sqflite_sw.js` sur la version de `sqlite3` résolue dans `pubspec.lock` (exécuté automatiquement par la CI avant chaque build Web).

## Prochaines étapes

- **Export PDF :** génération et partage de relevés mensuels hors ligne.
- **Sauvegarde locale :** export et import chiffrés de la base pour changer d'appareil sans cloud.
