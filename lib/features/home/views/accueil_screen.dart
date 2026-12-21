import 'package:suivi_budget/features/transactions/models/etat_onglet_transaction.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/features/home/services/local_auth.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/home/models/etat_authentification.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/helpers/animations_budget.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/navigation/naviguer_ajouter_transaction_page.dart';
import 'package:suivi_budget/features/home/views/widgets/choix_visibilite_solde_sheet.dart';
import 'package:suivi_budget/features/home/views/widgets/section_enveloppes.dart';
import 'package:suivi_budget/features/home/views/widgets/section_objectifs.dart';
import 'package:suivi_budget/features/budgets/views/widgets/creer_budget_dialog.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';
import 'package:suivi_budget/core/widgets/custom_logo_widget.dart';
import 'package:suivi_budget/core/widgets/ecran_chargement_logo.dart';
import 'package:suivi_budget/features/transactions/views/list_transactions_widgets.dart';
import 'package:suivi_budget/features/transactions/views/liste_transactions_sheet.dart';
import 'package:suivi_budget/core/widgets/max_width_container.dart';
import 'package:suivi_budget/features/home/views/widgets/solde_widget.dart';

class AccueilScreen extends StatefulWidget {
  /// Injectable pour les tests ; l'application utilise la biométrie réelle.
  final LocalAuth? localAuth;

  /// Clé optionnelle pour ouvrir les réglages depuis la navigation responsive.
  final GlobalKey<ScaffoldState>? scaffoldKey;

  final ValueNotifier<EtatAuthentification>? etatAuthentification;

  const AccueilScreen({
    super.key,
    this.localAuth,
    this.scaffoldKey,
    this.etatAuthentification,
  });

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  late final LocalAuth localAuth = widget.localAuth ?? LocalAuth();

  late final ValueNotifier<EtatAuthentification> _authentification =
      widget.etatAuthentification ??
      ValueNotifier(demarrerAuthentification(contournerVerification: kIsWeb));

  EtatAuthentification get _etat => _authentification.value;

  void _changerEtat(EtatAuthentification etat) {
    setState(() => _authentification.value = etat);
  }

  @override
  void dispose() {
    if (widget.etatAuthentification == null) _authentification.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    verifierDisponibilite();
  }

  /// Ouvre l'accueil directement si l'appareil ne peut pas authentifier.
  Future<void> verifierDisponibilite() async {
    if (kIsWeb) {
      return;
    }
    final bool disponible = await localAuth.estUtilisable();
    if (!mounted) {
      return;
    }
    if (!disponible) {
      _changerEtat(resultatDisponibiliteBiometrie(false));
      return;
    }
    await authentifier();
  }

  Future<void> authentifier() async {
    _changerEtat(const EtatAuthentificationVerification());
    final bool resultat = await localAuth.authenticated(
      description: "Authentifiez-vous pour continuer",
      verifierDisponibilite: false,
    );
    if (!mounted) {
      return;
    }
    _changerEtat(resultatAuthentification(resultat));
  }

  void reessayer() => verifierDisponibilite();

  Widget ecranVerrouille() {
    final ColorScheme couleurs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.lockSimple, size: 40, color: couleurs.primary),
              const Gap(20),
              Text(
                "Authentification requise",
                style: Styles.texteEnTete,
                textAlign: TextAlign.center,
              ),
              const Gap(8),
              Text(
                "Impossible de vérifier votre identité sur cet appareil.",
                style: Styles.texteCorps.copyWith(
                  color: Styles.texteSecondaire(context),
                ),
                textAlign: TextAlign.center,
              ),
              const Gap(24),
              FilledButton(
                onPressed: reessayer,
                child: const Text("Réessayer"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static SoldeVisibiliteProvider? _visibiliteOptionnelle(BuildContext context) {
    try {
      return Provider.of<SoldeVisibiliteProvider>(context);
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _planifierInviteVisibilite(BuildContext context) {
    final SoldeVisibiliteProvider? provider = _visibiliteOptionnelle(context);
    if (provider == null || !provider.doitAfficherInvite) {
      return;
    }
    provider.marquerInviteAffichee();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final EtatVisibiliteSolde? choix =
          await ChoixVisibiliteSoldeSheet.afficher(context);
      if (choix != null && mounted) {
        await provider.definirPreferenceDemarrage(choix);
      }
    });
  }

  Widget ecranPrincipal(BuildContext context) {
    _planifierInviteVisibilite(context);
    final double largeurEcran = MediaQuery.sizeOf(context).width;
    return Scaffold(
      key: widget.scaffoldKey,
      drawer: Drawer(
        width: largeurEcran < 600 ? double.infinity : 420.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Builder(
            builder: (context) => ProfilScreen(
              etatAuthentification: _etat,
              onFermer: Scaffold.of(context).closeDrawer,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: MaxWidthContainer(
          child: Column(
            key: const ValueKey('home_content'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    const CustomLogoWidget(padding: 8.0, size: 20),
                    const Gap(10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          saveurApplication.nomAffiche,
                          style: Styles.texteEnTete,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: SoldeWidget(),
                      ),
                      const Gap(20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _ActionCirculaire(
                                icone: PhosphorIconsRegular.arrowDown,
                                libelle: 'Dépense',
                                fond: Theme.of(context).colorScheme.primary,
                                couleurIcone: Theme.of(
                                  context,
                                ).colorScheme.onPrimary,
                                enGras: true,
                                onTap: () => naviguerAjouterTransactionPage(
                                  context,
                                  initial: EtatOngletTransaction.depense,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _ActionCirculaire(
                                icone: PhosphorIconsRegular.arrowUp,
                                libelle: 'Revenu',
                                fond: Theme.of(
                                  context,
                                ).colorScheme.primaryContainer,
                                couleurIcone: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                onTap: () => naviguerAjouterTransactionPage(
                                  context,
                                  initial: EtatOngletTransaction.revenu,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _ActionCirculaire(
                                icone: PhosphorIconsRegular.plus,
                                libelle: 'Budget',
                                fond: Styles.surfaceSecondaire(context),
                                couleurIcone: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                avecBordure: true,
                                onTap: () {
                                  Haptiques.leger();
                                  CreerBudgetDialog.afficher(context);
                                },
                              ),
                            ),
                            Expanded(
                              child: _ActionCirculaire(
                                icone: PhosphorIconsRegular.receipt,
                                libelle: 'Historique',
                                fond: Styles.surfaceSecondaire(context),
                                couleurIcone: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                avecBordure: true,
                                onTap: () {
                                  Haptiques.leger();
                                  ListeTransactionsSheet.afficher(context);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(28),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: SectionEnveloppes(),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: SectionObjectifs(),
                      ),
                      const Gap(24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Transactions récentes",
                                  style: Styles.texteTitre,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Haptiques.leger();
                                ListeTransactionsSheet.afficher(context);
                              },
                              child: const Text("Voir tout"),
                            ),
                          ],
                        ),
                      ),
                      const Gap(4),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: ListTransactionsWidgets(limite: 5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (_etat) {
      EtatAuthentificationVerification() => const EcranChargementLogo(),
      EtatAuthentificationRefusee() => ecranVerrouille(),
      EtatAuthentificationIgnoree() => ecranPrincipal(context),
      EtatAuthentificationAccordee() => ecranPrincipal(context),
    };
  }
}

class _ActionCirculaire extends StatefulWidget {
  final IconData icone;
  final String libelle;
  final Color fond;
  final Color couleurIcone;
  final bool avecBordure;
  final bool enGras;
  final VoidCallback onTap;

  const _ActionCirculaire({
    required this.icone,
    required this.libelle,
    required this.fond,
    required this.couleurIcone,
    required this.onTap,
    this.avecBordure = false,
    this.enGras = false,
  });

  @override
  State<_ActionCirculaire> createState() => _ActionCirculaireState();
}

class _ActionCirculaireState extends State<_ActionCirculaire> {
  bool _appuye = false;

  @override
  Widget build(BuildContext context) {
    final bool reduit = AnimationsBudget.animationsReduites(context);
    return Semantics(
      button: true,
      label: widget.libelle,
      child: AnimatedScale(
        scale: _appuye && !reduit ? 0.94 : 1.0,
        duration: AnimationsBudget.dureeEffective(
          context,
          AnimationsBudget.dureeMicro,
        ),
        curve: AnimationsBudget.courbeArrivee,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (actif) {
            if (_appuye != actif) {
              setState(() => _appuye = actif);
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: widget.fond,
                    shape: BoxShape.circle,
                    border: widget.avecBordure
                        ? Border.all(color: Styles.bordure(context))
                        : null,
                  ),
                  child: Icon(
                    widget.icone,
                    size: 22,
                    color: widget.couleurIcone,
                  ),
                ),
                const Gap(8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.libelle,
                    maxLines: 1,
                    style: Styles.texteCorps.copyWith(
                      fontSize: 12,
                      fontWeight: widget.enGras
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
