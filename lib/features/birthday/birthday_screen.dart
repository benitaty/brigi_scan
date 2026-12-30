import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/annonce.dart';
import 'confetti_painter.dart';

class BirthdayScreen extends StatefulWidget {
  final Annonce annonce;
  const BirthdayScreen({super.key, required this.annonce});

  @override
  State<BirthdayScreen> createState() => _BirthdayScreenState();
}

class _BirthdayScreenState extends State<BirthdayScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // La valeur du contrôleur est le temps en secondes
  late final AnimationController _temps = AnimationController(
    vsync: this,
    upperBound: 3600,
    duration: const Duration(hours: 1),
    animationBehavior: AnimationBehavior.preserve,
  )..forward();
  double? _pluie;

  static const _texte = Color(0xFF1F2A24);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // Pause en arrière-plan, reprise au même point
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    state == AppLifecycleState.resumed ? _temps.forward() : _temps.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _temps.dispose();
    super.dispose();
  }

  String get _date {
    const mois = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',
      'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];
    final d = DateTime.now();
    return '${d.day} ${mois[d.month - 1]} ${d.year}';
  }

  Widget _apparait(double t, double debut, Widget enfant, {double duree = .5}) {
    final v = Curves.easeOut.transform(((t - debut) / duree).clamp(0.0, 1.0));
    return Opacity(
      opacity: v,
      child: Transform.translate(
          offset: Offset(0, 20 * (1 - v)), child: enfant),
    );
  }

  Widget _titre(double t) {
    final lettres = widget.annonce.titre.characters.toList();
    return Semantics(
      label: widget.annonce.titre,
      excludeSemantics: true,
      child: FittedBox(
        child: Row(children: [
          for (var i = 0; i < lettres.length; i++)
            _apparait(
              t,
              2.0 + i * 0.04,
              Text(lettres[i],
                  style: const TextStyle(
                      color: _texte,
                      fontSize: 34,
                      fontWeight: FontWeight.bold)),
              duree: .3,
            ),
        ]),
      ),
    );
  }

  Widget _nom(double t) {
    final mots = widget.annonce.nom.split(' ');
    final s = -0.2 + 1.4 * ((t - 3.8) / 0.9).clamp(0.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => LinearGradient(
        colors: const [
          Color(0xFF7A5200), Color(0xFFD99A10), Color(0xFF7A5200)
        ],
        stops: [
          (s - 0.15).clamp(0.0, 1.0),
          s.clamp(0.0, 1.0),
          (s + 0.15).clamp(0.0, 1.0),
        ],
      ).createShader(rect),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          for (var i = 0; i < mots.length; i++)
            _apparait(
              t,
              3.0 + i * 0.3,
              Text(mots[i],
                  style: const TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w900)),
            ),
        ],
      ),
    );
  }

  Widget _scene(double t, {required bool sobre}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8FD0F0), Color(0xFFE3F0E6)],
        ),
      ),
      child: CustomPaint(
        painter: sobre ? null : DecorPainter(t, _pluie),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Stack(children: [
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _titre(t),
                  const SizedBox(height: 20),
                  _nom(t),
                  const SizedBox(height: 20),
                  _apparait(t, 4.2,
                      Text(_date, style: const TextStyle(color: _texte))),
                  const SizedBox(height: 8),
                  _apparait(
                    t,
                    4.5,
                    Text(widget.annonce.message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _texte, fontSize: 16)),
                  ),
                ]),
              ),
              if (t >= 1)
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: _texte,
                        backgroundColor: Colors.white54),
                    onPressed: () => context.go('/home'),
                    child: const Text('Skip'),
                  ),
                ),
              if (t >= 5)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _apparait(
                    t,
                    5.0,
                    FilledButton(
                      onPressed: () => context.go('/home'),
                      child: const Text('Continue →'),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // « Réduire les animations » : simple fondu, sans mouvement
    if (MediaQuery.of(context).disableAnimations) {
      return Scaffold(
        body: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(seconds: 1),
          builder: (_, v, __) =>
              Opacity(opacity: v, child: _scene(10, sobre: true)),
        ),
      );
    }
    return Scaffold(
      body: GestureDetector(
        onTap: () {
          if (_temps.value > 5.2) _pluie = _temps.value;
        },
        child: AnimatedBuilder(
          animation: _temps,
          builder: (_, __) => _scene(_temps.value, sobre: false),
        ),
      ),
    );
  }
}