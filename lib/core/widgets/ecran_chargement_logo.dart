import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/config/saveur_application.dart';
import 'package:suivi_budget/core/helpers/animations_budget.dart';
import 'package:suivi_budget/core/widgets/custom_logo_widget.dart';

/// Écran de chargement de marque : affiche le logo MyBudget avec une
/// pulsation douce (zoom in / zoom out), sans indicateur circulaire.
class EcranChargementLogo extends StatefulWidget {
  const EcranChargementLogo({super.key});

  @override
  State<EcranChargementLogo> createState() => _EcranChargementLogoState();
}

class _EcranChargementLogoState extends State<EcranChargementLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final Animation<double> _echelle = Tween<double>(
    begin: 0.94,
    end: 1.06,
  ).animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));

  bool _animationDemarree = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduites = AnimationsBudget.animationsReduites(context);
    if (reduites) {
      if (_controleur.isAnimating) {
        _controleur.stop();
      }
      _controleur.value = 0.5;
      _animationDemarree = false;
    } else if (!_animationDemarree) {
      _animationDemarree = true;
      _controleur.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: 'Chargement de ${saveurApplication.nomAffiche}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _echelle,
                child: const CustomLogoWidget(padding: 18, size: 44),
              ),
              const Gap(16),
              Text(
                saveurApplication.nomAffiche,
                style: Styles.texteTitre.copyWith(fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
