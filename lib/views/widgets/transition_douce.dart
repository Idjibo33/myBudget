import 'package:flutter/material.dart';
import 'package:suivi_budget/models/helpers/animations_budget.dart';

/// Révélation discrète (fondu + micro-glissement vertical) déclenchée
/// uniquement lorsque [valeur] change, sans démonter [child].
///
/// Respecte automatiquement la préférence système de mouvement réduit.
class TransitionDouce<T> extends StatefulWidget {
  final T valeur;
  final Widget child;
  final Duration duree;
  final Curve courbe;
  final double opaciteInitiale;
  final double decalageY;

  const TransitionDouce({
    super.key,
    required this.valeur,
    required this.child,
    this.duree = AnimationsBudget.dureeEtat,
    this.courbe = AnimationsBudget.courbeArrivee,
    this.opaciteInitiale = 0.0,
    this.decalageY = 4.0,
  }) : assert(opaciteInitiale >= 0.0 && opaciteInitiale <= 1.0);

  @override
  State<TransitionDouce<T>> createState() => _TransitionDouceState<T>();
}

class _TransitionDouceState<T> extends State<TransitionDouce<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duree,
    value: 1.0,
  );
  late final CurvedAnimation _courbe = CurvedAnimation(
    parent: _controller,
    curve: widget.courbe,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AnimationsBudget.animationsReduites(context) &&
        _controller.isAnimating) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant TransitionDouce<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.courbe != oldWidget.courbe) {
      _courbe.curve = widget.courbe;
    }
    if (widget.valeur == oldWidget.valeur) {
      return;
    }
    final Duration duree = AnimationsBudget.dureeEffective(
      context,
      widget.duree,
    );
    if (duree <= Duration.zero) {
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
        final double opacite =
            (widget.opaciteInitiale + (1.0 - widget.opaciteInitiale) * t)
                .clamp(0.0, 1.0);
        return Opacity(
          opacity: opacite,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * widget.decalageY),
            child: contenu,
          ),
        );
      },
    );
  }
}
