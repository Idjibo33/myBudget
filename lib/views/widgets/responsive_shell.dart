import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/etats/etat_authentification.dart';
import 'package:suivi_budget/models/etats/etat_navigation.dart';
import 'package:suivi_budget/models/helpers/animations_budget.dart';
import 'package:suivi_budget/models/helpers/responsive.dart';
import 'package:suivi_budget/models/navigation/naviguer_ajouter_transaction_page.dart';
import 'package:suivi_budget/services/local_auth.dart';
import 'package:suivi_budget/views/accueil/accueil_screen.dart';
import 'package:suivi_budget/views/budgets/budgets_screen.dart';
import 'package:suivi_budget/views/epargne/epargne_screen.dart';
import 'package:suivi_budget/views/profil/profil_screen.dart';

/// Coque adaptative : barre d'onglets sur téléphone, rail compact sur tablette,
/// rail étendu sur desktop et fenêtres larges.
class ResponsiveShell extends StatefulWidget {
  /// Injectable pour les tests ; l'application utilise la biométrie réelle.
  final LocalAuth? localAuth;

  const ResponsiveShell({super.key, this.localAuth});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _authentification = ValueNotifier(
    demarrerAuthentification(contournerVerification: kIsWeb),
  );

  @override
  void dispose() {
    _authentification.dispose();
    super.dispose();
  }

  EtatNavigation _destination = EtatNavigation.accueil;

  /// Sélection du rail : commute Accueil / Budgets sans masquer le rail.
  void selectionner(int index) {
    if (!_authentification.value.accueilAccessible) return;
    final EtatNavigation destination = EtatNavigation.depuisIndex(index);
    if (destination == EtatNavigation.ajouter) {
      naviguerAjouterTransactionPage(context);
      return;
    }
    if (destination == EtatNavigation.profil) {
      _scaffoldKey.currentState?.openDrawer();
      return;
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
    setState(() => _destination = EtatNavigation.depuisIndexMobile(index));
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
      canPop: !accessible || _destination == EtatNavigation.accueil,
      onPopInvokedWithResult: (retourEffectue, _) {
        if (!retourEffectue &&
            accessible &&
            _destination != EtatNavigation.accueil) {
          selectionnerMobile(EtatNavigation.accueil.indexMobile);
        }
      },
      child: Scaffold(
        body: _TransitionOnglet(
          key: const ValueKey('transition_onglet_mobile'),
          indexActif: accessible ? _destination.indexMobile : 0,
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
            return Row(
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
                  child: _TransitionOnglet(
                    key: const ValueKey('transition_onglet_rail'),
                    indexActif: indexRail,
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
            );
          },
        ),
      );
}

/// Transition discrète (fondu léger + glissement vertical de 6 px) lors du
/// changement d'onglet, tout en préservant l'[IndexedStack] et ses écrans
/// inactifs hors écran.
class _TransitionOnglet extends StatefulWidget {
  final int indexActif;
  final Widget child;

  const _TransitionOnglet({
    super.key,
    required this.indexActif,
    required this.child,
  });

  @override
  State<_TransitionOnglet> createState() => _TransitionOngletState();
}

class _TransitionOngletState extends State<_TransitionOnglet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AnimationsBudget.dureeEtat,
    value: 1.0,
  );
  late final CurvedAnimation _courbe = CurvedAnimation(
    parent: _controller,
    curve: AnimationsBudget.courbeArrivee,
  );

  @override
  void didUpdateWidget(covariant _TransitionOnglet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.indexActif == oldWidget.indexActif) {
      return;
    }
    final Duration duree = AnimationsBudget.dureeEffective(
      context,
      AnimationsBudget.dureeEtat,
    );
    if (duree == Duration.zero) {
      _controller.value = 1.0;
      return;
    }
    _controller
      ..duration = duree
      ..forward(from: 0.0);
  }

  @override
  void dispose() {
    _courbe.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduit = AnimationsBudget.animationsReduites(context);
    return AnimatedBuilder(
      animation: _courbe,
      child: widget.child,
      builder: (_, contenu) {
        final double t = reduit ? 1.0 : _courbe.value;
        return Opacity(
          opacity: 0.90 + 0.10 * t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 6.0),
            child: contenu,
          ),
        );
      },
    );
  }
}
