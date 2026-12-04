# Politique de Confidentialité — MyBudget

**Dernière mise à jour : 4 décembre 2026**  
**Application : MyBudget** (`com.mybudget.app`) — version 1.0.0  
**Éditeur : MyBudget (Ismaël)**  
**Contact : djiboismaelzeno@gmail.com**

> **Résumé en une phrase :** MyBudget stocke **100 % de vos données localement** sur votre appareil. Aucune donnée personnelle ni financière n'est collectée, transmise ou stockée sur un serveur. La seule requête réseau possible est une vérification **manuelle** de mise à jour sur GitHub Releases lorsque vous appuyez sur le bouton dédié dans Profil.

---

## 1. Principe — Offline-first

MyBudget est une application de gestion budgétaire locale (`lib/services/database/transaction_database.dart`, `floor` + `sqflite`).  
- Pas de création de compte, pas de serveur, pas de SDK analytics/publicitaire.  
- **100 % silencieux hors ligne par défaut** : aucune requête réseau n'est lancée au démarrage ni en arrière-plan.  
- La permission `INTERNET` est utilisée **uniquement** lorsque vous appuyez manuellement sur « Vérifier les mises à jour » dans l'écran Profil : l'application effectue alors une requête HTTPS en lecture seule vers l'API publique GitHub Releases (`https://api.github.com/repos/Idjibo33/suivi_budget/releases/latest`) pour comparer le numéro de version. Aucune donnée personnelle, aucun identifiant et aucune donnée financière n'est envoyé.

## 2. Données que vous saisissez

Vous pouvez créer des transactions locales :

| Donnée | Exemple | Obligatoire |
|---|---|---|
| Montant | `15000` | oui |
| Catégorie | `Alimentation` | oui |
| Description | `Courses marché` | non |
| Type | `Revenu` / `Dépense` | oui |
| Date | `2026-09-17` | oui |

Ces données sont stockées **uniquement** dans la base SQLite locale `transaction_database` sur votre appareil (`transactions_table`, `lib/models/transaction.dart:4`).  
Elles ne quittent jamais l'appareil sauf si **vous** les exportez (fonctionnalité future d'export PDF — manipulation locale).

**Aucune donnée personnelle** (nom, email, prénom — `lib/models/utilisateur.dart`) n'est collectée dans la version 1.0.0. L'écran `Profil` (`lib/views/Profil/profil_screen.dart`) est statique.

## 3. Permissions demandées

| Permission | Pourquoi | Optionnel ? |
|---|---|---|
| `USE_BIOMETRIC` (`AndroidManifest.xml`) | Déverrouiller l'app via empreinte/visage/code appareil (`local_auth`). Fallback gracieux si la biométrie est indisponible | Oui — refus = accès direct |
| `POST_NOTIFICATIONS` (`AndroidManifest.xml`) | Afficher des rappels locaux personnalisables (rappel de saisie récurrent et alertes J-7 / J-1 avant l'échéance d'un objectif d'épargne). **Désactivé par défaut**, demandé uniquement lors de l'activation par vous dans Profil | Oui — désactivé par défaut |
| `RECEIVE_BOOT_COMPLETED` (`AndroidManifest.xml`) | Replanifier automatiquement vos rappels locaux après un redémarrage du téléphone (uniquement si vous avez activé des rappels) | Oui — inactif si aucun rappel activé |
| `INTERNET` (`AndroidManifest.xml`) | Uniquement sur action manuelle (« Vérifier les mises à jour » dans Profil) pour interroger l'API publique GitHub Releases (`releases/latest`) et ouvrir la page de téléchargement. Aucune requête automatique ni en arrière-plan | Oui — l'app fonctionne intégralement hors ligne |

Aucune autre permission (localisation, contacts, stockage, caméra, micro).

## 4. Données NON collectées

- Aucun identifiant (Advertising ID, Android ID, email, téléphone)
- Aucune donnée de localisation
- Aucune donnée financière bancaire (l'app ne se connecte à aucune banque)
- Aucun analytics, crashlytics, Firebase, Supabase, Facebook SDK dans cette branche offline (`pubspec.yaml` ne contient aucun `firebase_*`)
- Aucune publicité

Le fichier `android/app/google-services.json` présent historiquement sur `main` a été retiré de cette branche (`android/app/google-services.json.bak.offline`).

## 5. Stockage et durée de conservation

- **Lieu :** mémoire interne de l'appareil uniquement, via `Floor`/`sqflite` (`lib/Services/database/transaction_database.g.dart:100`).
- **Durée :** jusqu'à suppression par vous (bouton Supprimer `lib/views/widgets/transaction_details_view.dart:113`) ou désinstallation de l'app (supprime la base).
- **Sauvegarde système :** `android:allowBackup=true` et `dataExtractionRules.xml` autorisent la sauvegarde chiffrée Google (si vous l'activez dans Android). Vous pouvez la désactiver dans Réglages Android > Sauvegarde.

## 6. Partage et tiers

**Aucun partage.** Aucun fournisseur tiers n'a accès à vos données. Pas de transfert hors UE. Pas de vente.

## 7. Sécurité

- Chiffrement au repos : assuré par le chiffrement d'Android si vous avez un code/empreinte d'écran.
- Auth locale : `local_auth` `isDeviceSupported()` + `canCheckBiometrics` (`local_auth.dart:7`) + `SystemNavigator.pop()` en cas d'échec (pas de `exit(0)`).
- Base locale non chiffrée applicativement en 1.0.0 — une future mise à jour pourra ajouter `SQLCipher` si demandé. En attendant, la sécurité repose sur le verrouillage de l'appareil.

## 8. Droits (RGPD)

Puisque aucune donnée n'est transmise à l'éditeur, les droits d'accès/suppression s'exercent **localement** sur l'appareil :
- Consulter : liste `Transactions récents` (`lib/views/widgets/list_transactions_widgets.dart`)
- Supprimer : swipe → Supprimer ou détail → Supprimer
- Tout effacer : Paramètres Android > Applications > MyBudget > Effacer les données

Pour toute question RGPD : contactez l'email ci-dessus. Réponse sous 30 jours.

## 9. Enfants

L'app est tout public. Elle ne collecte sciemment aucune donnée d'enfants < 13 ans (et d'aucun utilisateur).

## 10. Modifications

Toute mise à jour de cette politique sera publiée dans ce fichier avec nouvelle date et, si modification substantielle, via note de mise à jour Play Store.

## 11. Contact & Responsable

**Responsable de traitement :** Ismaël — Éditeur MyBudget  
**Email :** `ismael@[votre-domaine].com`  
**Adresse postale :** [À compléter avant publication — requis Play Console > Fiche > Coordonnées]

---

### English Summary (for Play Console reviewers)

**MyBudget is offline-first and 100% local.** All budget data (amounts, categories, budgets, savings goals, dates) is stored locally with `Floor/sqflite` and never sent to any server. No account, no analytics, no ads, no backend. Optional permissions: `USE_BIOMETRIC` (local unlock), `POST_NOTIFICATIONS` & `RECEIVE_BOOT_COMPLETED` (opt-in local reminders, disabled by default), and `INTERNET` (used strictly on explicit user tap on "Check for updates" in Profile to perform a read-only GET request to public GitHub Releases API with zero user data transmitted). Data stays on device until the user deletes it or uninstalls the app.

---

### Hébergement requis Play Store

Play Console exige une **URL publique** pour cette politique. Hébergez ce fichier tel quel sur :
- GitHub Pages : `https://idjibo33.github.io/suivi_budget/PRIVACY.md`

Puis coller l'URL dans **Play Console > Fiche Play Store > Politique de confidentialité**.

### Checklist avant envoi

- [x] Identité `com.mybudget.app` (`android/app/build.gradle.kts`)
- [x] Contact renseigné
- [ ] Conserver ce fichier en UTF-8, ne pas renommer après soumission URL
