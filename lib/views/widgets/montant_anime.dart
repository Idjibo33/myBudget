import 'package:flutter/material.dart';
import 'package:suivi_budget/models/helpers/animations_budget.dart';

/// Affiche un montant entier en interpolant sobrement ses variations.
///
/// Le premier affichage est immédiat (aucun décompte artificiel depuis zéro) ;
/// seules les mises à jour ultérieures sont interpolées avec une courbe de
/// décélération franche, ou appliquées instantanément si le mouvement réduit
/// système est activé.
class MontantAnime extends StatefulWidget {
  final int montant;
  final String Function(int valeur) formateur;
  final TextStyle style;
  final bool animer;

  const MontantAnime({
    super.key,
    required this.montant,
    required this.formateur,
    required this.style,
    this.animer = true,
  });

  @override
  State<MontantAnime> createState() => _MontantAnimeState();
}

class _MontantAnimeState extends State<MontantAnime>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AnimationsBudget.dureeMesure,
    value: 1.0,
  );
  late final CurvedAnimation _courbe = CurvedAnimation(
    parent: _controller,
    curve: AnimationsBudget.courbeArrivee,
  );

  late int _debut = widget.montant;
  late int _fin = widget.montant;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AnimationsBudget.animationsReduites(context) &&
        _controller.isAnimating) {
      _debut = _fin;
      _controller.value = 1.0;
    }
  }

  int _valeurCourante() {
    if (_controller.value >= 1.0 || _debut == _fin) {
      return _fin;
    }
    return (_debut + (_fin - _debut) * _courbe.value).round();
  }

  @override
  void didUpdateWidget(covariant MontantAnime oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animer) {
      _debut = widget.montant;
      _fin = widget.montant;
      _controller.value = 1.0;
      return;
    }
    if (widget.montant == oldWidget.montant) {
      return;
    }
    final Duration duree = AnimationsBudget.dureeEffective(
      context,
      AnimationsBudget.dureeMesure,
    );
    if (duree == Duration.zero) {
      _debut = widget.montant;
      _fin = widget.montant;
      _controller.value = 1.0;
      return;
    }
    _debut = _valeurCourante();
    _fin = widget.montant;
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
    return Semantics(
      label: widget.formateur(widget.montant),
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _courbe,
        builder: (_, _) => Text(
          widget.formateur(reduit ? _fin : _valeurCourante()),
          style: widget.style,
        ),
      ),
    );
  }
}
