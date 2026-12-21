import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/home/models/etat_authentification.dart';
import 'package:suivi_budget/core/navigation/etat_navigation.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/helpers/responsive.dart';
import 'package:suivi_budget/core/navigation/naviguer_ajouter_transaction_page.dart';
import 'package:suivi_budget/features/home/services/local_auth.dart';
import 'package:suivi_budget/features/home/views/accueil_screen.dart';
import 'package:suivi_budget/features/budgets/views/budgets_screen.dart';
import 'package:suivi_budget/features/savings/views/epargne_screen.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';
import 'package:suivi_budget/core/widgets/transition_douce.dart';

/// Coque adaptative : barre d'onglets sur téléphone, rail compact sur tablette,
/// rail étendu sur desktop et fenêtres larges.
class ResponsiveShell extends StatefulWidget {
  /// Injectable pour les tests ; l'application utilise la biométrie réelle.
  final LocalAuth? localAuth;

  /// Action de sortie injectable pour les tests ; par défaut [SystemNavigator.pop].
  final Future<void> Function()? onQuitter;

  const ResponsiveShell({super.key, this.localAuth, this.onQuitter});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _authentification = ValueNotifier(
    demarrerAuthentification(contournerVerification: kIsWeb),
  );
  bool _confirmationQuitterOuverte = false;

  @override
  void dispose() {
    _authentification.dispose();
    super.dispose();
  }

  EtatNavigation _destination = EtatNavigation.accueil;

  Future<void> _confirmerFermeture() async {
    if (_confirmationQuitterOuverte || !mounted) return;
    _confirmationQuitterOuverte = true;
    Haptiques.leger();
    final bool? quitter = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Quitter ${saveurApplication.nomAffiche} ?'),
        content: const Text(
          'Voulez-vous vraiment fermer l’application ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Rester'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    _confirmationQuitterOuverte = false;
    if (quitter == true && mounted) {
      await (widget.onQuitter ?? SystemNavigator.pop)();
    }
  }

  /// Sélection du rail : commute Accueil / Budgets sans masquer le rail.
  void selectionner(int index) {
    if (!_authentification.value.accueilAccessible) return;
    final EtatNavigation destination = EtatNavigation.depuisIndex(index);
    if (destination == EtatNavigation.ajouter) {
      naviguerAjouterTransactionPage(context);
      return;
    }
    if (destination == EtatNavigation.profil) {
      Haptiques.leger();
      _scaffoldKey.currentState?.openDrawer();
      return;
    }
    if (destination != _destination) {
      Haptiques.selection();
    }
    setState(() => _destination = destination);
    if (destination == EtatNavigation.accueil) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  /// Sur mobile, on change d'enfant sans pousser de route : la barre reste
  /// visible et l'accueil conserve son état dans l'`IndexedStack`.
  void selectionnerMobile(int index) {
    if (!_authentification.value.accueilAccessible) return;
    final EtatNavigation destination = EtatNavigation.depuisIndexMobile(index);
    if (destination != _destination) {
      Haptiques.selection();
    }
    setState(() => _destination = destination);
  }

  Widget _coqueMobile(
    BuildContext context,
    Widget accueil,
    EtatAuthentification etat,
    double largeur,
  ) {
    final bool accessible = etat.accueilAccessible;
    final Color fondPilule = Styles.surfaceSecondaire(context);
    final double texteSupplementaire =
        MediaQuery.textScalerOf(context).scale(12) - 12;
    final double hauteur = 64 + texteSupplementaire.clamp(0.0, 12.0) * 2;
    final double margeLaterale = largeur < 360 ? 12 : 20;

    return PopScope<Object?>(
      canPop: !accessible,
      onPopInvokedWithResult: (retourEffectue, _) {
        if (retourEffectue || !accessible) {
          return;
        }
        if (_destination != EtatNavigation.accueil) {
          selectionnerMobile(EtatNavigation.accueil.indexMobile);
          return;
        }
        _confirmerFermeture();
      },
      child: Scaffold(
        body: TransitionDouce<int>(
          key: const ValueKey('transition_onglet_mobile'),
          valeur: accessible ? _destination.indexMobile : 0,
          opaciteInitiale: 0.90,
          decalageY: 6.0,
          child: IndexedStack(
            index: accessible ? _destination.indexMobile : 0,
            children: [
              accueil,
              if (accessible) ...[
                const BudgetsScreen(),
                const EpargneScreen(),
                ProfilScreen(etatAuthentification: etat),
              ],
            ],
          ),
        ),
        bottomNavigationBar: accessible
            ? SafeArea(
                top: false,
                minimum: EdgeInsets.fromLTRB(
                  margeLaterale,
                  0,
                  margeLaterale,
                  14,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: fondPilule,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Styles.bordure(context),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: NavigationBar(
                      height: hauteur,
                      backgroundColor: fondPilule,
                      selectedIndex: _destination.indexMobile,
                      onDestinationSelected: selectionnerMobile,
                      destinations: [
                        for (final EtatNavigation destination
                            in EtatNavigation.destinationsMobile)
                          NavigationDestination(
                            icon: Icon(destination.icone),
                            selectedIcon: Icon(destination.iconeActive),
                            label: destination.libelle,
                          ),
                      ],
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<EtatAuthentification>(
        valueListenable: _authentification,
        child: AccueilScreen(
          key: const ValueKey('accueil_shell'),
          localAuth: widget.localAuth,
          scaffoldKey: _scaffoldKey,
          etatAuthentification: _authentification,
        ),
        builder: (context, etat, accueil) => LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < Responsive.mobileMax) {
              return _coqueMobile(
                context,
                accueil!,
                etat,
                constraints.maxWidth,
              );
            }

            final bool accessible = etat.accueilAccessible;
            final bool etendu = constraints.maxWidth >= Responsive.tableauMax;
            final int indexRail = !accessible
                ? 0
                : switch (_destination) {
                    EtatNavigation.accueil => 0,
                    EtatNavigation.budgets => 1,
                    EtatNavigation.epargne => 2,
                    EtatNavigation.ajouter => 0,
                    EtatNavigation.profil => 0,
                  };
            return PopScope<Object?>(
              canPop: !accessible,
              onPopInvokedWithResult: (retourEffectue, _) {
                if (retourEffectue || !accessible) {
                  return;
                }
                if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
                  _scaffoldKey.currentState?.closeDrawer();
                  return;
                }
                if (_destination != EtatNavigation.accueil) {
                  selectionner(EtatNavigation.accueil.index);
                  return;
                }
                _confirmerFermeture();
              },
              child: Row(
                children: [
                  if (accessible) ...[
                    NavigationRail(
                      extended: etendu,
                      backgroundColor: Styles.surfaceSecondaire(context),
                      selectedIndex: _destination.index,
                      onDestinationSelected: selectionner,
                      labelType: etendu
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.selected,
                      destinations: [
                        for (final EtatNavigation destination
                            in EtatNavigation.values)
                          NavigationRailDestination(
                            icon: Icon(destination.icone),
                            selectedIcon: Icon(destination.iconeActive),
                            label: Text(destination.libelle),
                          ),
                      ],
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Styles.bordure(context),
                    ),
                  ],
                  Expanded(
                    key: const ValueKey('contenu_navigation'),
                    child: TransitionDouce<int>(
                      key: const ValueKey('transition_onglet_rail'),
                      valeur: indexRail,
                      opaciteInitiale: 0.90,
                      decalageY: 6.0,
                      child: IndexedStack(
                        index: indexRail,
                        children: [
                          accueil!,
                          if (accessible) ...[
                            const BudgetsScreen(),
                            const EpargneScreen(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
