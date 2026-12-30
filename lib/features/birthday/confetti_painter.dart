import 'dart:math';
import 'package:flutter/material.dart';

const _couleurs = [
  Color(0xFF2F6B4F), Color(0xFFF2B01E), Color(0xFF3CCFCF), Colors.white
];

double _borne(double v) => v.clamp(0.0, 1.0);

class DecorPainter extends CustomPainter {
  final double t; // secondes
  final double? pluie; // instant du dernier toucher
  DecorPainter(this.t, this.pluie);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint();

    // Halo qui s'ouvre puis pulse
    final rayon = s.width *
        0.8 *
        Curves.easeOut.transform(_borne(t / 0.5)) *
        (1 + 0.05 * sin(t * 2));
    final centre = Offset(s.width / 2, s.height * 0.45);
    if (rayon > 0) {
      p.shader = RadialGradient(colors: [
        Colors.white.withValues(alpha: 0.9),
        Colors.white.withValues(alpha: 0),
      ]).createShader(Rect.fromCircle(center: centre, radius: rayon));
      canvas.drawCircle(centre, rayon, p);
      p.shader = null;
    }

    _ballons(canvas, s, p);
    _bouquets(canvas, s, p);
    _confettis(canvas, s, p);
    _droneEtBanderole(canvas, s);
  }

  void _ballons(Canvas canvas, Size s, Paint p) {
    for (var i = 0; i < 7; i++) {
      final d = t - 3.5 - i * 0.2;
      if (d < 0) continue;
      final x = s.width * (i + 0.5) / 7 + sin(d * 2 + i) * 14;
      final y = s.height + 60 - (d * 110) % (s.height + 160);
      p.color = _couleurs[i % 3].withValues(alpha: 0.55);
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 36, height: 46), p);
      canvas.drawRect(Rect.fromLTWH(x, y + 23, 1, 30), p);
    }
  }

  void _bouquets(Canvas canvas, Size s, Paint p) {
    const centres = [Offset(.2, .25), Offset(.8, .35), Offset(.3, .7)];
    for (var b = 0; b < 3; b++) {
      final d = (t - 3.5 - b * 0.4) / 1.1;
      if (d < 0 || d > 1) continue;
      final c = Offset(centres[b].dx * s.width, centres[b].dy * s.height);
      p.color = _couleurs[b].withValues(alpha: 1 - d);
      for (var i = 0; i < 10; i++) {
        final a = i * pi / 5;
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * (70 * d), 3, p);
      }
    }
  }

  void _confetti(Canvas canvas, Paint p, Offset pos, int i, double opacite) {
    p.color = _couleurs[i % 4].withValues(alpha: opacite);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(t * 4 + i);
    canvas.scale(cos(t * 6 + i), 1); // effet de rotation 3D
    canvas.drawRect(const Rect.fromLTWH(-4, -6, 8, 12), p);
    canvas.restore();
  }

  void _confettis(Canvas canvas, Size s, Paint p) {
    // Explosion à 3 s
    final d = t - 3.0;
    if (d >= 0 && d < 2.2) {
      for (var i = 0; i < 120; i++) {
        final r = Random(i);
        final a = r.nextDouble() * 2 * pi;
        final v = 60 + r.nextDouble() * 260;
        final pos = Offset(s.width / 2 + cos(a) * v * d,
            s.height * 0.4 + sin(a) * v * d + 180 * d * d);
        _confetti(canvas, p, pos, i, _borne(1 - d / 2.2));
      }
    }
    // Ambiance après 6 s
    if (t > 6) {
      for (var i = 0; i < 12; i++) {
        final r = Random(i);
        final y = (t * 60 + r.nextDouble() * s.height) % s.height;
        _confetti(
            canvas, p, Offset(r.nextDouble() * s.width, y), i, 0.7);
      }
    }
    // Pluie au toucher
    if (pluie != null && t - pluie! < 3) {
      final e = t - pluie!;
      for (var i = 0; i < 80; i++) {
        final r = Random(i + 500);
        final pos = Offset(r.nextDouble() * s.width,
            -20 - r.nextDouble() * 200 + e * (250 + r.nextDouble() * 250));
        _confetti(canvas, p, pos, i, _borne(1 - e / 3));
      }
    }
  }

  void _droneEtBanderole(Canvas canvas, Size s) {
    if (t < 0.5) return;
    final entree = _borne((t - 0.5) / 1.5);
    final rebond = Curves.easeOutBack.transform(entree);
    final x = -220 + (s.width / 2 + 220) * rebond;
    final y = s.height * 0.16 - sin(entree * pi) * 40;

    // Banderole qui se déroule et ondule
    final largeur = 200 * _borne(entree * 1.5);
    final onde = sin(t * 4) * 4;
    final ruban = Path()
      ..moveTo(x - largeur / 2, y - 18)
      ..quadraticBezierTo(x, y - 18 + onde, x + largeur / 2, y - 18)
      ..lineTo(x + largeur / 2, y + 18)
      ..quadraticBezierTo(x, y + 18 + onde, x - largeur / 2, y + 18)
      ..close();
    canvas.drawPath(ruban, Paint()..color = const Color(0xFF2F6B4F));
    canvas.drawPath(
        ruban,
        Paint()
          ..color = const Color(0xFFF2B01E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    if (largeur > 150) {
      final texte = TextPainter(
        text: const TextSpan(
            text: 'Brigi+ Scan',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      texte.paint(canvas, Offset(x - texte.width / 2, y - 11 + onde / 2));
    }

    // Drone, qui sort par le haut entre 2,4 et 3,2 s
    final sortie = Curves.easeIn.transform(_borne((t - 2.4) / 0.8));
    if (sortie == 1) return;
    final dx = x + 130;
    final dy = y - 10 - sortie * s.height * 0.4;
    final noir = Paint()
      ..color = const Color(0xFF1F2A24)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(x + largeur / 2, y), Offset(dx, dy), noir);
    canvas.drawLine(Offset(dx - 26, dy - 10), Offset(dx + 26, dy + 10), noir);
    canvas.drawLine(Offset(dx - 26, dy + 10), Offset(dx + 26, dy - 10), noir);
    final helice = Paint()..color = Colors.black26;
    for (final o in const [
      Offset(-26, -10), Offset(26, -10), Offset(-26, 10), Offset(26, 10)
    ]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(dx, dy) + o,
              width: 20 + 6 * sin(t * 60).abs(),
              height: 6),
          helice);
    }
    canvas.drawOval(
        Rect.fromCenter(center: Offset(dx, dy), width: 30, height: 20),
        Paint()..color = const Color(0xFFF2B01E));
  }

  @override
  bool shouldRepaint(DecorPainter old) => old.t != t || old.pluie != pluie;
}