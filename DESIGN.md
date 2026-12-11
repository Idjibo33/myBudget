---
name: MyBudget
description: Carnet budgétaire personnel 100 % local en F CFA — sobriété monochrome rehaussée d'un unique accent teal.
colors:
  teal-profond: "#00796B"
  menthe-lumineuse: "#2DD4BF"
  brume-teal: "#E6F4F1"
  teal-nuit: "#0E3B36"
  blanc-pur: "#FFFFFF"
  encre-noire: "#0A0A0A"
  papier-neutre: "#F5F5F5"
  ardoise-sombre: "#141414"
  filet-clair: "#E6E6E6"
  filet-sombre: "#2B2B2B"
  gris-ardoise: "#767676"
  gris-cendre: "#A3A3A3"
typography:
  display:
    fontFamily: "IBMPlexMono, monospace"
    fontSize: "34px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-1.0px"
    fontFeature: "tnum"
  headline:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: "-0.6px"
  amount-compact:
    fontFamily: "IBMPlexMono, monospace"
    fontSize: "17px"
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: "-0.3px"
    fontFeature: "tnum"
  title:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.35
    letterSpacing: "-0.2px"
  body:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: "0px"
  label:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1.4
    letterSpacing: "0px"
rounded:
  gauge: "8px"
  chip: "10px"
  control: "12px"
  card: "16px"
  sheet: "20px"
  hero: "24px"
  full: "9999px"
spacing:
  2xs: "4px"
  xs: "8px"
  sm: "12px"
  md: "14px"
  base: "16px"
  lg: "20px"
  xl: "24px"
components:
  button-primary:
    backgroundColor: "{colors.teal-profond}"
    textColor: "{colors.blanc-pur}"
    typography: "{typography.title}"
    rounded: "{rounded.control}"
    height: "52px"
    padding: "0px 24px"
  button-primary-dark:
    backgroundColor: "{colors.menthe-lumineuse}"
    textColor: "{colors.encre-noire}"
    typography: "{typography.title}"
    rounded: "{rounded.control}"
    height: "52px"
    padding: "0px 24px"
  fab:
    backgroundColor: "{colors.teal-profond}"
    textColor: "{colors.blanc-pur}"
    rounded: "{rounded.full}"
    size: "56px"
  input-field:
    backgroundColor: "{colors.papier-neutre}"
    textColor: "{colors.encre-noire}"
    typography: "{typography.body}"
    rounded: "{rounded.control}"
    padding: "14px 16px"
  chip-amount:
    backgroundColor: "{colors.papier-neutre}"
    textColor: "{colors.encre-noire}"
    typography: "{typography.body}"
    rounded: "{rounded.chip}"
    padding: "6px 12px"
  chip-amount-selected:
    backgroundColor: "{colors.brume-teal}"
    textColor: "{colors.encre-noire}"
    typography: "{typography.body}"
    rounded: "{rounded.chip}"
    padding: "6px 12px"
  card-solde:
    backgroundColor: "{colors.brume-teal}"
    textColor: "{colors.encre-noire}"
    rounded: "{rounded.hero}"
    padding: "8px 20px 20px 20px"
  card-budget:
    backgroundColor: "{colors.blanc-pur}"
    textColor: "{colors.encre-noire}"
    rounded: "{rounded.card}"
    width: "200px"
    padding: "14px"
  transaction-row:
    backgroundColor: "{colors.blanc-pur}"
    textColor: "{colors.encre-noire}"
    padding: "14px 20px"
---

# Design System: MyBudget

## Overview

**Creative North Star: "Le Carnet d'Encre & Teal"**

MyBudget traite la gestion budgétaire quotidienne avec la clarté tranquille d'un grand livre personnel : une encre noire franche sur papier net, ponctuée d'un unique accent minéral teal. L'interface reste sobre et accueillante — rigoureuse dans ses alignements chiffrés, jamais froide comme un tableur et jamais bruyante comme un tableau de bord gamifié.

Le système repose sur la retenue chromatique et la générosité tactile. Aucune couleur de statut (ni rouge d'alerte, ni orange, ni vert feu tricolore) ne vient parasiter la lecture : le sens financier est toujours porté par la typographie, les signes (`+`/`-`), les icônes directionnelles et les motifs géométriques. Chaque surface est strictement plate, structurée par des aplats tonals et des filets fins, afin que le regard se pose immédiatement sur le solde, les enveloppes et la saisie rapide en F CFA.

**Key Characteristics:**
- Palette stricte noir, blanc et teal (zéro couleur de statut), calibrée au contraste WCAG AA en modes clair et sombre.
- Duo typographique embarqué localement : **Plus Jakarta Sans** (UI & titres, `tnum` natif) et **IBM Plex Mono** (montants `F CFA` à alignement mécanique).
- Architecture entièrement plate (`elevation: 0`) structurée par des aplats tonals et des filets `1px`.
- Composants tactiles et rassurants : coins arrondis progressifs (`10px` à `24px`), boutons de `52px` de hauteur, champs pleins sans surcharge visuelle.
- Encodage visuel par la forme et le motif : flèches directionnelles pour les flux, hachures géométriques pour l'état des jauges budgétaires.

## Colors

Une palette organique et minérale réduite à un seul accent teal et une gamme de neutres francs, pensée pour basculer sans friction entre mode clair et mode sombre (`lib/constants.dart`).

### Primary
- **Teal Profond** (`teal-profond`): Accent principal en mode clair. Utilisé pour les boutons d'action primaires, le FAB, l'onglet actif, la bordure de champ en focus, les montants de revenus, la bordure d'enveloppe sélectionnée et la jauge budgétaire saine.
- **Menthe Lumineuse** (`menthe-lumineuse`): Accent principal en mode sombre (`inversePrimary` en mode clair). Garantit la lisibilité AA sur fond noir profond tout en conservant l'identité teal.
- **Brume Teal** (`brume-teal`): Surface conteneur primaire (`primaryContainer`) en mode clair. Habille la carte hero du solde (`SoldeWidget`), les `ChoiceChip` sélectionnés et le fond des jauges budgétaires proches du plafond.
- **Teal Nuit** (`teal-nuit`): Surface conteneur primaire (`primaryContainer`) en mode sombre. Offre un contraste calme pour la carte du solde et les états sélectionnés sans éblouir.

### Neutral
- **Blanc Pur** (`blanc-pur`): Fond principal (`surface`) en mode clair ; couleur de texte principal (`onSurface`) et d'actions neutres en mode sombre.
- **Encre Noire** (`encre-noire`): Texte principal (`onSurface`), montants de dépenses et actions neutres (y compris « Supprimer ») en mode clair ; fond principal (`surface`) en mode sombre.
- **Papier Neutre** (`papier-neutre`): Surface secondaire (`surfaceContainerHighest`) en mode clair : fond des champs de saisie, des `ChoiceChip` non sélectionnés, des badges d'icône de transaction, de la piste de jauge et du `NavigationRail`.
- **Ardoise Sombre** (`ardoise-sombre`): Surface secondaire (`surfaceContainerHighest`) en mode sombre, miroir exact de `papier-neutre`.
- **Filet Clair** (`filet-clair`): Séparateurs horizontaux et verticaux (`1px`), bordures de cartes et de chips en mode clair.
- **Filet Sombre** (`filet-sombre`): Séparateurs et bordures `1px` en mode sombre.
- **Gris Ardoise** (`gris-ardoise`): Texte secondaire, dates, libellés de période, icônes d'action discrètes et placeholders en mode clair (`onSurfaceVariant`).
- **Gris Cendre** (`gris-cendre`): Texte secondaire et métadonnées en mode sombre (`onSurfaceVariant`).

### Named Rules
**The No-Status-Color Rule.** Aucune couleur rouge, verte ou orange de statut n'est autorisée dans l'application. Les dépenses et les actions destructives (« Supprimer ») utilisent `onSurface`, les revenus utilisent `primary`, et les graphiques de répartition dérivent exclusivement leurs nuances de `primary`, `onSurface` et `onSurfaceVariant` (`AppCouleurs.paletteRepartition`).

**The Fixed-Brand-Palette Rule (Android 12+).** Dynamic Color (Material You) est volontairement désactivé afin de préserver la lisibilité financière et l'identité stricte noir, blanc et teal en clair comme en sombre.

## Typography

**UI & Titres :** Plus Jakarta Sans (`PlusJakartaSans`, embarquée dans `assets/fonts/`, `tnum` natif)
**Montants :** IBM Plex Mono (`IBMPlexMono`, embarquée dans `assets/fonts/`, chasse fixe rigoureuse)

**Character :** Un duo éditorial pensé pour *Le Carnet d'Encre & Teal* : la chaleur géométrique compacte de Plus Jakarta Sans pour les titres et libellés, associée à la précision mécanique d'IBM Plex Mono pour tous les montants en F CFA, sans jamais dépendre d'un téléchargement réseau.

### Hierarchy
- **Display** (`IBMPlexMono`, Gras `700`, `34px`, approche `-1.0px`, `tnum`): Solde principal dans `SoldeWidget` (`Styles.texteMontant`). Conçu pour dominer visuellement l'écran d'accueil.
- **Headline** (`PlusJakartaSans`, Gras `700`, `22px`, approche `-0.6px`): En-têtes de sections et écrans de verrouillage (`Styles.texteEnTete`). L'`AppBar` utilise la même graisse à `17px` centré.
- **Amount Compact** (`IBMPlexMono`, Gras `700`, `17px`, approche `-0.3px`, `tnum`): Montants des lignes de transaction, totaux mensuels de revenus/dépenses et reste disponible des cartes budgétaires (`Styles.texteMontantCompact`).
- **Title** (Semi-gras `600`, `16px`, approche `-0.2px`): Catégories dans les listes de transactions, libellés de boutons primaires et onglets actifs (`Styles.texteTitre`). Les cartes budgétaires compactes l'adaptent à `13px`.
- **Body** (Régulier `400`, `14px`): Texte courant, champs de saisie, chips de montants rapides et snackbars (`Styles.texteCorps`).
- **Label** (Régulier `400`, `12px`, variantes `11px` et `10px` sur cartes compactes): Dates formatées (format `jj/MM/aaaa`), périodes budgétaires et légendes secondaires en couleur `onSurfaceVariant`.

### Named Rules
**The Tabular Figures Rule.** Tout montant chiffré (`display` et `amount-compact`) active obligatoirement `FontFeature.tabularFigures()` (`tnum`) afin que les milliers séparés à la française et les colonnes de montants restent parfaitement alignés.

## Layout

L'application utilise une coque adaptative (`ResponsiveShell`, `lib/models/helpers/responsive.dart`) qui conserve le même rythme d'espacement (`4px`, `8px`, `12px`, `14px`, `16px`, `20px`, `24px`) du smartphone au desktop :

- **Téléphone (`< 600px`) :** `NavigationBar` en bas d'écran pilotant un `IndexedStack` (Accueil, Budgets, Profil), tiroir `Drawer` pleine largeur et feuilles modales (`ModalBottomSheet`) pour les détails de transaction.
- **Tablette (`600px – 999px`) :** `NavigationRail` compact sur fond `surfaceContainerHighest` séparé du contenu par un `VerticalDivider` de `1px`.
- **Grand écran & Desktop (`≥ 1000px`) :** `NavigationRail` étendu avec libellés permanents. À partir de `900px` (`Responsive.dialogueMin`), les vues de détail basculent de `ModalBottomSheet` vers un `Dialog` centré borné à `600px`.
- **Conteneur de lecture :** `MaxWidthContainer` centre le contenu principal et borne sa largeur à `600px` par défaut pour préserver la lisibilité sur écran large. Les marges horizontales standards de contenu sont de `20px`.

## Elevation & Depth

Le système est **plat par principe** : aucune ombre portée n'est utilisée sur les cartes, l'AppBar, les dialogues ou le FAB (`elevation: 0` et `surfaceTintColor: Colors.transparent` partout dans `AppTheme`). La profondeur et la séparation visuelle reposent uniquement sur deux mécanismes sobres : le contraste tonal entre `surface`, `surfaceContainerHighest` et `primaryContainer`, et des filets structurants de `1px` (`outlineVariant`).

### Named Rules
**The Flat-By-Default Rule.** Les surfaces restent strictement plates (`elevation: 0`, sans teinte Material de surface). Toute séparation de zone doit passer par un changement de fond tonal ou un filet `1px`, jamais par une ombre portée.

## Shapes

Les rayons d'arrondi suivent une progression tactile et lisible proportionnelle à la taille du conteneur, adoucissant la rigueur monochrome :

- **Jauge (`8px`) :** piste et remplissage arrondis de `JaugeBudget`.
- **Chips (`10px`) :** `ChoiceChip` compacts de montants suggérés.
- **Contrôles (`12px`) :** boutons primaires (`FilledButton`) et champs de saisie (`InputDecoration`).
- **Cartes (`16px`) :** cartes génériques (`CardTheme`) et enveloppes `BudgetCard`.
- **Feuilles modales (`20px` en haut) :** `BottomSheet` avec poignée de glissement (`showDragHandle: true`).
- **Carte Hero (`24px`) :** conteneur du solde `SoldeWidget`, point d'ancrage visuel de l'accueil.
- **Cercle parfait (`9999px` / `CircleBorder`) :** bouton d'action flottant (FAB) et pastilles d'icône `40px` des lignes de transaction.

## Components

Les composants privilégient un ressenti **tactile et rassurant** : zones de toucher généreuses, champs pleins sans bruit visuel et états immédiatement lisibles.

### Buttons
- **Shape:** Coins arrondis doux (`12px`) pour les boutons pleins ; cercle parfait (`CircleBorder`) pour le FAB.
- **Primary (`FilledButton` / `CustomFilledButtonWidget`):** Hauteur minimale `52px`, pleine largeur dans les formulaires, fond `teal-profond` / texte `blanc-pur` en mode clair (`menthe-lumineuse` / `encre-noire` en mode sombre), typographie `title`.
- **Hover / Focus:** Retour tactile Material 3 sans élévation ajoutée.
- **Secondary / Text (`TextButton`):** Texte `primary` en style `title`, sans bordure ni fond.
- **FAB:** Circulaire (`56px`), `elevation: 0`, fond `primary`, icône `onPrimary`.

### Chips
- **Style:** `ChoiceChip` compacts (`10px` de rayon) pour les montants rapides (`1 000`, `5 000`, `10 000`, `25 000`), bordure `1px` `outlineVariant`, sans coche (`showCheckmark: false`).
- **State:** Au repos, fond `surfaceContainerHighest` et texte `onSurface` ; sélectionné, fond `primaryContainer` et texte `onPrimaryContainer`.

### Cards / Containers
- **Corner Style:** `16px` pour les cartes standards et `BudgetCard` ; `24px` pour la carte hero `SoldeWidget`.
- **Background:** `surface` bordée d'un filet `1px` `outlineVariant` pour `BudgetCard` (`1.6px` `primary` lorsqu'elle est sélectionnée) ; `primaryContainer` sans bordure pour `SoldeWidget`.
- **Shadow Strategy:** Aucune ombre (`elevation: 0`, conformément à *The Flat-By-Default Rule*).
- **Internal Padding:** `14px` sur `BudgetCard` (largeur `200px`), `20px` (`8px` en haut pour l'alignement du bouton œil) sur `SoldeWidget`.

### Inputs / Fields
- **Style:** Champ plein (`filled: true`) sur fond `surfaceContainerHighest`, rayon `12px`, sans bordure au repos (`BorderSide.none`), marge interne `14px` verticale et `16px` horizontale. Libellés, hints et icônes de préfixe en `onSurfaceVariant`.
- **Focus:** Bordure nette de `1px` en couleur `primary` sans halo lumineux.

### Navigation
- **Mobile (`< 600px`):** `NavigationBar` Material 3 en pilule flottante en bas d'écran (`Accueil`, `Budgets`, `Profil`) avec réserve basse (`108px`) sur chaque onglet.
- **Tablette & Desktop (`≥ 600px`):** `NavigationRail` sur fond `surfaceContainerHighest`, séparé du contenu par un `VerticalDivider` `1px` (`outlineVariant`), commutant `Accueil` et `Budgets` sans masquer le rail. Mode compact (`labelType: selected`) entre `600px` et `999px`, étendu avec libellés à partir de `1000px`.

### Signature Components
- **Bloc de Solde (`SoldeWidget`) :** Solde centré grand format (`44px`, `tnum`), pastille du mois en cours (`primaryContainer`), bouton de masquage (`44×44` min, `******`) et capsule mensuelle (`surfaceContainerHighest`, rayon `18px`, filet `1px`) réunissant « Revenus du mois » (`primary`) et « Dépenses du mois » (`onSurface`).
- **Ligne de Transaction (`TransactionCard`) :** Rangée plate (`14px 20px`) séparée par un filet bas `1px` (`outlineVariant`), composée d'une pastille circulaire `40px` (`surfaceContainerHighest`) portant une flèche arrondie (`arrow_upward_rounded` ou `arrow_downward_rounded`), du titre de catégorie (`title`) + description facultative, et à droite du montant signé (`amount-compact`) surmontant la date.
- **Carte Budgétaire (`BudgetCard`) :** Carte plate pleine largeur (`16px` de rayon, filet `1px`) réunissant badge icône `primaryContainer`, nom et période (avec jours restants sur période libre), ratios `dépensé / alloué` + pourcentage consommé, `JaugeBudget` pleine largeur et reste à dépenser.
- **Jauge Budgétaire à Motifs (`JaugeBudget`) :** Barre pleine largeur de `10px` de haut (`8px` de rayon) sur piste `surfaceContainerHighest` qui encode l'état sans couleur de statut :
  - *Sain* : remplissage plein `primary`.
  - *Proche du plafond* : fond `primaryContainer` traversé de hachures diagonales `primary` (`4px` d'épaisseur, pas `8px`).
  - *Dépassé* : fond `surface` traversé de hachures diagonales `onSurface` (`3px` d'épaisseur, pas `7px`) encadré par un contour `1.6px` `onSurface`.

### Named Rules
**The Pattern-Over-Color Rule.** Un état d'alerte ou de dépassement s'exprime par la géométrie (hachures, épaisseur de bordure, icône ou signe), jamais par l'introduction d'une teinte d'erreur rouge ou orange.

## Do's and Don'ts

### Do:
- **Do** toujours utiliser `AppCouleurs` et `Theme.of(context).colorScheme` (`lib/constants.dart`) plutôt que des couleurs codées en dur dans les widgets.
- **Do** distinguer revenus et dépenses par la combinaison couleur (`primary` vs `onSurface`) + signe (`+` vs `-`) + flèche directionnelle (`arrow_upward` vs `arrow_downward`).
- **Do** activer les chiffres tabulaires (`FontFeature.tabularFigures()`) sur chaque montant et utiliser `FormatMontant` pour le formatage en `F CFA`.
- **Do** maintenir `elevation: 0` et structurer les sections avec des aplats tonals (`surfaceContainerHighest`, `primaryContainer`) et des filets `1px` (`outlineVariant`).
- **Do** encoder les paliers de progression ou de dépassement par des motifs géométriques (comme `JaugeBudget`) et un texte explicite.

### Don't:
- **Don't** introduire de couleurs de statut (rouge, orange, jaune, vert) pour les dépenses, les dépassements de budget ou les boutons de suppression.
- **Don't** ajouter d'ombres portées, de dégradés décoratifs ou de `surfaceTintColor` Material 3 sur les cartes, boutons ou barres de navigation.
- **Don't** charger de police distante au runtime : toute la typographie repose sur **Plus Jakarta Sans** et **IBM Plex Mono** embarquées dans `assets/fonts/`.
- **Don't** descendre sous `52px` de hauteur sur les boutons primaires d'action ou négliger le basculement adaptatif (`600px` / `900px` / `1000px`).
