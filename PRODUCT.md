# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Particuliers en zone F CFA suivant leurs dépenses et revenus quotidiens (espèces, mobile money) sans lien bancaire. Langue d'usage : français (`fr_FR`).

## Product Purpose

Offrir un carnet budgétaire personnel rapide, fiable et strictement privé sur l'appareil de l'utilisateur : saisir ses revenus et dépenses en F CFA, connaître immédiatement son solde, suivre des enveloppes budgétaires et analyser la répartition de ses dépenses par période.

## Positioning

100 % local et hors ligne par conception : zéro compte utilisateur, zéro serveur, zéro synchronisation bancaire, zéro analytics ni publicité, et aucune permission `INTERNET` sur Android. Conçu autour de la réalité quotidienne en F CFA (montants entiers, saisie rapide sans friction).

## Operating Context

- Usage quotidien sur téléphone (saisie sur le vif après une dépense en espèces ou mobile money) et suivi/analyse sur tablette, Web (GitHub Pages) ou desktop (Linux, Windows).
- Données persistées localement en SQLite (`Floor`/`sqflite` sur natif, `sqflite_common_ffi` sur desktop, IndexedDB via `sqflite_common_ffi_web` sur Web).
- Authentification biométrique locale optionnelle (`local_auth`) uniquement si le matériel et l'enrôlement sont disponibles ; contournée sur le Web et jamais bloquante si indisponible.

## Capabilities and Constraints

- **Fonctionnalités confirmées :**
  - CRUD complet des transactions (revenus et dépenses en `F CFA` entiers, montants rapides 1 000 / 5 000 / 10 000 / 25 000, catégories par défaut et personnalisées, description facultative, date).
  - Calcul instantané du solde global, des revenus et des dépenses.
  - Enveloppes budgétaires facultatives : création à partir de modèles, jauge d'avancement, augmentation de plafond, archivage et désarchivage.
  - Rapports de dépenses par catégorie sur période (mois courant, mois précédent, plage personnalisée) avec filtre optionnel par budget.
  - Thèmes clair, sombre et système ; mise en page adaptative (téléphone, tablette, desktop).
- **Contraintes durables :**
  - 100 % local et hors ligne : aucun compte, aucun serveur, aucune synchronisation bancaire.
  - Plateformes livrées : Android (AAB/APK signés), Web (GitHub Pages prod et `/dev/`), Linux, Windows ; iOS limité au simulateur non signé (pas de publication App Store).
  - Langue française (`fr_FR`) et devise unique `F CFA` (entiers).
- **Décisions ouvertes / évolutions mentionnées :**
  - Export PDF local (évoqué dans `README.md` et `PRIVACY.md`, non encore implémenté).
  - Chiffrement applicatif SQLCipher (non implémenté en 1.0.0).
  - Publication manuelle Play Console (adresse postale à renseigner dans `PRIVACY.md` avant soumission).

## Brand Commitments

- **Nom :** `MyBudget` en production (`com.mybudget.app`), `MyBudget Dev` en développement (`com.mybudget.app.dev`).
- **Éditeur :** MyBudget (Ismaël).
- **Voix :** français clair, sobre et direct.
- **Actifs existants :** logo et icônes multi-plateformes générés par `scripts/generate_brand_assets.py` (`assets/images/logo.png`, `assets/images/logo_foreground.png`).

## Evidence on Hand

- Documentation produit et confidentialité : `README.md`, `PRIVACY.md`.
- Captures d'écran de l'application réelle (Pixel 7 Pro, thèmes clair et sombre) dans `assets/images/` (`Accueil.png`, `Accueil_sombre.png`, `Profil.png`, `Profil_sombre.png`, `Revenu.png`, `Depense.png`, `Ajouter_revenu.png`, `Ajouter_sombre.png`, `Details.png`, `Modifier.png`).
- Recherche UX de référence : `docs/recherche_ux_mobbin_dribbble.md`.
- **Absences à ne pas fabriquer :** aucun témoignage utilisateur, aucune métrique d'adoption, aucune note store, aucune étude de cas ni mention presse.

## Product Principles

1. **Confidentialité absolue par défaut :** tout reste sur l'appareil ; aucune fonctionnalité ne doit imposer un compte, un serveur ou un accès réseau.
2. **Saisie sans friction au quotidien :** enregistrer une transaction en espèces ou mobile money doit rester immédiat et adapté aux montants courants en F CFA.
3. **Lisibilité immédiate :** solde, enveloppes et mouvements doivent se comprendre d'un coup d'œil sans jargon comptable.
4. **Ergonomie adaptative :** l'expérience s'ajuste naturellement du smartphone au grand écran sans sacrifier la simplicité tactile.

## Accessibility & Inclusion

- Niveau de contraste cible WCAG AA en modes clair et sombre (documenté dans `README.md`).
- Le sens des montants (dépense vs revenu) ne dépend pas uniquement de la couleur : il est porté par le signe (`-`/`+`) et une icône directionnelle.
