# Recherche UI/UX Mobbin — Brex, Revolut, Wise (Finance iOS)

> **Date :** 2026-12-01  
> **Sources primaires analysées (captures Mobbin) :**
> - Mobbin — Finance iOS par popularité (`mobbin.com/search/apps/ios?content_type=apps&sort=popularity&filter=appCategories.Finance`) : **Revolut**, **Coinbase**, **Wise**, **Klarna**.
> - Mobbin — **Brex iOS** (`mobbin.com/apps/brex-ios-186e47b9-304c-4319-a709-1a52e7f453c8/.../screens`) : Wallet, détail de limite/budget, détail d'une dépense, liste complète `Expenses`.
> - Mobbin — **Revolut iOS** (`mobbin.com/apps/revolut-ios-.../screens`) : Accueil, `Add money`, `Set a monthly limit`.
>
> **Cadre d'application :** [PRODUCT.md](../PRODUCT.md) (100 % local, F CFA, espèces/mobile money, adaptatif) et [DESIGN.md](../DESIGN.md) (*« Le Carnet d'Encre & Teal »* : noir/blanc/teal, plat `elevation: 0`, zéro couleur de statut, `Poppins` + `tnum`).

---

## 1. Analyse des patterns observés

### A. Brex iOS — Clarté opérationnelle sur les budgets et dépenses
1. **Contraste architectural en tête d'accueil (`Wallet`) :** un en-tête sombre compact porte la marque/carte, puis une surface claire arrondie prend le relais pour les actions opérationnelles (limite disponible + dernières dépenses).
2. **Hiérarchie « Reste disponible » d'abord (détail de limite) :**
   - Montant disponible en taille display (`$27.97 USD available`) tout en haut.
   - Barre de progression pleine largeur immédiatement dessous.
   - Métadonnées alignées aux extrémités sous la jauge : échéance à gauche (`Expires Dec 31`), plafond total à droite (`$300.00 USD limit`).
   - Boutons d'action secondaires sobres pleine largeur sur surface neutre (`Request limit increase`, `View limit details`).
   - Flux de dépenses récentes du budget dans le même défilement vertical.
3. **Liste de dépenses groupée par date (`Expenses`) :**
   - Sélecteur segmenté en pilule tout en haut.
   - Regroupement chronologique par jour (`Dec 19, 2024`, `Dec 18, 2024`) qui transforme une longue liste plate en journal immédiatement scannable.
4. **Détail d'une dépense structuré sans bruit :** en-tête compact (nom + montant), puis sections séparées par filets fins (`Amount`, `Merchant`, `Assigned limit` avec mini-jauge).
5. **Barre de navigation basse minimaliste :** fond blanc pur, filet supérieur très fin, icônes sobres et libellés courts.

### B. Wise iOS — Sobriété éditoriale et carrousel d'enveloppes
1. **Surface blanche très aérée, zéro surcharge décorative :** la hiérarchie repose sur la graisse typographique et des cartes neutres (`#F5F5F5`, rayon `16px`).
2. **Carrousel horizontal de comptes/enveloppes :** cartes compactes défilant horizontalement avec une dernière carte **`+ New`** intégrée dans le même flux — ce qui garde la section `Transactions` visible au-dessus de la ligne de flottaison même avec 5+ enveloppes.
3. **Actions rapides en pilules compactes :** `Send`, `Add money`, `Request` tiennent sur une seule ligne légère.

### C. Revolut iOS — Saisie chiffrée sans friction
1. **Écran `Set a monthly limit` (saisie orientée montant) :**
   - Montant géant centré (`$50`) comme point focal unique.
   - Contexte utile juste en dessous (`Spent this month: $0`).
   - Un seul bouton d'action principal pleine largeur (`Set limit`) juste au-dessus du pavé numérique.
2. **Rangée d'actions circulaires sous le solde :** actions immédiates à portée du pouce, suivies d'un aperçu compact des 2–3 dernières transactions et d'un lien `See all`.

---

## 2. Ce qu'on retient vs ce qu'on rejette pour MyBudget

| Pattern observé | Décision pour MyBudget | Justification (`PRODUCT.md` / `DESIGN.md`) |
|---|---|---|
| Regroupement chronologique par jour (Brex) | **Adopter** | Rend le carnet de dépenses F CFA immédiatement lisible (`Aujourd'hui`, `Hier`, date). |
| Carrousel horizontal d'enveloppes + carte `+ Nouveau` (Wise) | **Adopter** | Garde les transactions visibles dès l'ouverture sans empiler 4 cartes en 2×2. |
| Saisie centrée grand format sur le montant (Revolut) | **Adopter** | Accélère la saisie d'une dépense en espèces/mobile money au pouce. |
| Hiérarchie « Reste disponible » + jauge pleine largeur + période/plafond aux extrémités (Brex) | **Adopter** | Clarifie instantanément l'état d'un budget sans onglets superflus. |
| En-tête de solde sombre contrasté (Brex) | **Optionnel** | Compatible avec *Encre Noire* (`#0A0A0A`) / *Teal Nuit* (`#0E3B36`), à valider selon la préférence utilisateur. |
| Dégradé bleu plein écran (Revolut), accent orange (Brex), vert fluo (Wise) | **Rejeter** | Hors palette stricte noir / blanc / teal (`The No-Status-Color Rule`). |
| Flux sociaux / remboursements équipe / multi-devises / pubs promo (Klarna, Coinbase) | **Rejeter** | Hors périmètre personnel 100 % local en F CFA. |

---

## 3. Plan de refonte UI/UX proposé pour MyBudget

### Proposition 1 — Accueil : Carrousel horizontal d'enveloppes (pattern Wise)
- **Avant :** `SectionEnveloppes` empile jusqu'à 4 `BudgetCard` dans un `Wrap` vertical, ce qui repousse « Transactions récentes » sous la ligne de flottaison dès qu'on a 2+ budgets.
- **Après :** `ListView.separated(scrollDirection: Axis.horizontal)` de cartes compactes (`176px` de large) terminé par une carte sobre **`+ Nouveau budget`** sur surface secondaire (`#F5F5F5`, bordure `1px`). L'accueil reste toujours compact et scannable.

### Proposition 2 — Transactions : Regroupement par journée (pattern Brex `Expenses`)
- **Avant :** liste plate de `TransactionCard` où la date `01/12/2026` est répétée sur chaque ligne.
- **Après :** en-têtes de date discrets (`Aujourd'hui`, `Hier`, `29 nov. 2026`) dans `ListeTransactionsSheet` (et optionnellement sur l'accueil), allégeant chaque ligne qui peut alors afficher la description (ou le budget lié) sous la catégorie.

### Proposition 3 — Saisie rapide orientée montant (pattern Revolut `Set a monthly limit`)
- **Avant :** `FormulaireTransactionWidget` utilise un `TextField` classique en haut d'un long formulaire vertical.
- **Après :** mettre le **montant en vedette en haut** (champ grand format centré `36px` `tnum` avec suffixe `F CFA`), immédiatement suivi des 4 puces rapides (`1 000`, `5 000`, `10 000`, `25 000`), puis catégorie / budget / date dans un rythme plus compact.

### Proposition 4 — Écran Budgets simplifié façon Brex (détail de limite)
- **Avant :** grille mobile de 4 boutons (`Enveloppes`, `Répartition`, `Transactions`, `Catégories`) qui fragmente la lecture d'un budget.
- **Après :** sur la vue détail/budget actif, afficher en haut le **reste disponible en grand**, suivi immédiatement de `JaugeBudget` pleine largeur avec la période à gauche et le plafond à droite, puis les transactions de ce budget et la répartition dans un flux clair.
