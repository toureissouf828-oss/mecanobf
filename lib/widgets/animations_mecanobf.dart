import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../configuration/theme_mecanobf.dart';

/// Transition de navigation fluide (glissement léger + fondu),
/// appliquée à toute l'application via [PageTransitionsTheme].
class TransitionFluideMecanobf extends PageTransitionsBuilder {
  const TransitionFluideMecanobf();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) {
      return child;
    }

    final CurvedAnimation courbe = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final Animation<Offset> glissement = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(courbe);

    final Animation<double> fondu = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );

    return FadeTransition(
      opacity: fondu,
      child: SlideTransition(
        position: glissement,
        child: child,
      ),
    );
  }
}

/// Fond animé en vagues diagonales dans la palette MécanoBF
/// (vert forêt profond + nuances d'atelier + fin reflet vert lime).
///
/// Inspiré des transitions fluides modernes (type « Duet ») tout en
/// gardant strictement l'identité visuelle de MécanoBF.
class FondVaguesMecanobf extends StatefulWidget {
  const FondVaguesMecanobf({
    required this.hauteur,
    this.child,
    super.key,
  });

  final double hauteur;
  final Widget? child;

  @override
  State<FondVaguesMecanobf> createState() =>
      _FondVaguesMecanobfState();
}

class _FondVaguesMecanobfState extends State<FondVaguesMecanobf>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.hauteur,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          AnimatedBuilder(
            animation: _controleur,
            builder: (BuildContext context, _) {
              return CustomPaint(
                painter: _PeintreVaguesMecanobf(
                  progression: _controleur.value,
                ),
              );
            },
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _PeintreVaguesMecanobf extends CustomPainter {
  const _PeintreVaguesMecanobf({required this.progression});

  final double progression;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double phase = progression * 2 * math.pi;

    // Fond dégradé vert forêt profond -> vert atelier.
    final Paint fond = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          CouleursMecanobf.vertForetProfond,
          CouleursMecanobf.vertForet,
          Color(0xFF0E5A43),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), fond);

    // Vague diagonale arrière (douce, vert atelier plus clair).
    final Path vague1 = Path()
      ..moveTo(0, h * (0.44 + 0.03 * math.sin(phase)))
      ..quadraticBezierTo(
        w * 0.32,
        h * (0.28 + 0.04 * math.cos(phase)),
        w * 0.65,
        h * (0.50 + 0.03 * math.sin(phase + 1.2)),
      )
      ..quadraticBezierTo(
        w * 0.85,
        h * (0.62 + 0.03 * math.cos(phase + 0.6)),
        w,
        h * (0.42 + 0.03 * math.sin(phase + 2.0)),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      vague1,
      Paint()..color = const Color(0xFF13624A).withValues(alpha: 0.65),
    );

    // Vague intermédiaire profonde.
    final Path vague2 = Path()
      ..moveTo(0, h * (0.62 + 0.03 * math.cos(phase)))
      ..quadraticBezierTo(
        w * 0.28,
        h * (0.76 + 0.03 * math.sin(phase + 0.9)),
        w * 0.58,
        h * (0.56 + 0.04 * math.cos(phase + 1.6)),
      )
      ..quadraticBezierTo(
        w * 0.82,
        h * (0.40 + 0.03 * math.sin(phase + 2.4)),
        w,
        h * (0.58 + 0.03 * math.cos(phase + 0.4)),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      vague2,
      Paint()
        ..color =
            CouleursMecanobf.vertForetProfond.withValues(alpha: 0.55),
    );

    // Ruban fin vert lime (signature lumineuse MécanoBF).
    final Path rubanLime = Path()
      ..moveTo(0, h * (0.72 + 0.025 * math.sin(phase + 0.5)))
      ..quadraticBezierTo(
        w * 0.38,
        h * (0.54 + 0.03 * math.cos(phase + 1.0)),
        w * 0.72,
        h * (0.70 + 0.025 * math.sin(phase + 2.1)),
      )
      ..quadraticBezierTo(
        w * 0.88,
        h * (0.78 + 0.02 * math.cos(phase)),
        w,
        h * (0.64 + 0.025 * math.sin(phase + 0.9)),
      );

    canvas.drawPath(
      rubanLime,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = CouleursMecanobf.vertLime.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _PeintreVaguesMecanobf oldDelegate) {
    return oldDelegate.progression != progression;
  }
}

/// Fait apparaître un bloc (champ, bouton, carte) en glissant
/// doucement vers le haut avec un délai décalé.
class ApparitionDecaleeMecanobf extends StatefulWidget {
  const ApparitionDecaleeMecanobf({
    required this.child,
    this.delai = Duration.zero,
    this.duree = const Duration(milliseconds: 420),
    this.decalageY = 24,
    super.key,
  });

  final Widget child;
  final Duration delai;
  final Duration duree;
  final double decalageY;

  @override
  State<ApparitionDecaleeMecanobf> createState() =>
      _ApparitionDecaleeMecanobfState();
}

class _ApparitionDecaleeMecanobfState
    extends State<ApparitionDecaleeMecanobf>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;
  late final Animation<double> _opacite;
  late final Animation<double> _deplacement;

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(
      vsync: this,
      duration: widget.duree,
    );
    final CurvedAnimation courbe = CurvedAnimation(
      parent: _controleur,
      curve: Curves.easeOutCubic,
    );
    _opacite = Tween<double>(begin: 0, end: 1).animate(courbe);
    _deplacement =
        Tween<double>(begin: widget.decalageY, end: 0).animate(courbe);

    if (widget.delai == Duration.zero) {
      _controleur.forward();
    } else {
      Future<void>.delayed(widget.delai, () {
        if (mounted) {
          _controleur.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controleur,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: _opacite.value,
          child: Transform.translate(
            offset: Offset(0, _deplacement.value),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Écran de démarrage animé aux couleurs de MécanoBF.
///
/// S'affiche brièvement au lancement puis s'efface en fondu doux
/// pour révéler l'écran d'accueil ou de connexion.
class EcranDemarrageAnimeMecanobf extends StatefulWidget {
  const EcranDemarrageAnimeMecanobf({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  State<EcranDemarrageAnimeMecanobf> createState() =>
      _EcranDemarrageAnimeMecanobfState();
}

class _EcranDemarrageAnimeMecanobfState
    extends State<EcranDemarrageAnimeMecanobf>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;
  late final Animation<double> _echelle;
  late final Animation<double> _opaciteLogo;
  bool _masquerOverlay = false;
  bool _termine = false;

  @override
  void initState() {
    super.initState();
    _controleur = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _echelle = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controleur,
        curve: Curves.easeOutBack,
      ),
    );
    _opaciteLogo = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controleur,
        curve: Curves.easeOut,
      ),
    );

    _controleur.forward();

    Future<void>.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _masquerOverlay = true;
      });
    });

    Future<void>.delayed(const Duration(milliseconds: 1450), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _termine = true;
      });
    });
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        widget.child,
        if (!_termine)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _masquerOverlay,
              child: AnimatedOpacity(
                opacity: _masquerOverlay ? 0 : 1,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeInOut,
                child: Material(
                  color: CouleursMecanobf.vertForetProfond,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      const FondVaguesMecanobf(
                        hauteur: double.infinity,
                      ),
                      Center(
                        child: AnimatedBuilder(
                          animation: _controleur,
                          builder: (BuildContext context, _) {
                            return Opacity(
                              opacity: _opaciteLogo.value,
                              child: Transform.scale(
                                scale: _echelle.value,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Container(
                                      width: 84,
                                      height: 84,
                                      decoration: BoxDecoration(
                                        color: CouleursMecanobf
                                            .vertLime,
                                        borderRadius:
                                            BorderRadius.circular(
                                          24,
                                        ),
                                        boxShadow: <BoxShadow>[
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(
                                              alpha: 0.25,
                                            ),
                                            blurRadius: 18,
                                            offset:
                                                const Offset(
                                              0,
                                              8,
                                            ),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.build_rounded,
                                        size: 44,
                                        color: CouleursMecanobf
                                            .vertForet,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    const Text(
                                      'MécanoBF',
                                      style: TextStyle(
                                        fontSize: 34,
                                        fontWeight:
                                            FontWeight.w800,
                                        color: CouleursMecanobf
                                            .blancCasse,
                                        letterSpacing: -0.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
