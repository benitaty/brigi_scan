import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../data/local/file_sync.dart';

const _anomalies = [
  ('unhealthy', Offset(6, -44), 5.0),
  ('pest', Offset(-8, -36), 4.0),
  ('other', Offset(9, -33), 3.0),
];

const _trajet = [
  Offset(0, 0),
  Offset(-25, -15),
  Offset(-20, -45),
  Offset(25, -45),
  Offset(20, -15),
  Offset(-15, -50),
];

class FlightScreen extends StatefulWidget {
  final Map<String, dynamic> drone;
  const FlightScreen({super.key, required this.drone});

  @override
  State<FlightScreen> createState() => _FlightState();
}

class _FlightState extends State<FlightScreen> {
  static const titres = [
    'Takeoff',
    'Farm exploration',
    'Crop scanning',
    'Landing'
  ];
  static const durees = [8.0, 15.0, 20.0, 4.0];

  int phase = 0;
  double t = 0, hauteur = 0, vitesse = 0, distance = 0, facteur = 1;
  late double batterie = (widget.drone['batterie'] as int).toDouble();
  Offset pos = Offset.zero, depart = Offset.zero;
  double hauteurDepart = 0;
  bool abandon = false, termine = false;
  final debut = DateTime.now();
  final detections = <String, Map<String, dynamic>>{};
  final volId = const Uuid().v4();
  Timer? timer;

  double get progres => (t / durees[phase]).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    timer =
        Timer.periodic(const Duration(milliseconds: 100), (_) => _avancer());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _atterrir() {
    setState(() {
      depart = pos;
      hauteurDepart = hauteur;
      phase = 3;
      t = 0;
    });
  }

  void _avancer() {
    final etat = WidgetsBinding.instance.lifecycleState;
    // En pause quand l'application n'est plus au premier plan
    if (termine || (etat != null && etat != AppLifecycleState.resumed)) return;
    final dt = 0.1 * facteur;

    setState(() {
      t += dt;
      batterie = (batterie - dt / 2).clamp(0.0, 100.0);
      final p = progres;
      if (phase == 0) {
        hauteur = 18 * p;
      } else if (phase == 1) {
        hauteur = 15;
        vitesse = [9.0, 16.0, 18.0, 27.0][(p * 3.99).floor()];
        final s = p * (_trajet.length - 1);
        final i = s.floor().clamp(0, _trajet.length - 2);
        pos = Offset.lerp(_trajet[i], _trajet[i + 1], s - i)!;
      } else if (phase == 2) {
        hauteur = 12;
        vitesse = 17;
        // Balayage en 5 bandes parallèles
        final i = (p * 5).floor().clamp(0, 4);
        final f = p * 5 - i;
        pos = Offset(
            i.isEven ? -15 + 30 * f : 15 - 30 * f, -52 + (i + .5) * 4.8);
        for (final (type, centre, rayon) in _anomalies) {
          if ((pos - centre).distance < rayon &&
              !detections.containsKey(type)) {
            detections[type] = {
              'id': const Uuid().v4(),
              'flight_id': volId,
              'type': type,
              'field_name': 'North Wheat',
              'position': {'x': centre.dx, 'z': centre.dy},
              'detected_at': DateTime.now().toUtc().toIso8601String(),
            };
          }
        }
      } else {
        pos = Offset.lerp(depart, Offset.zero, p)!;
        hauteur = hauteurDepart * (1 - p);
        vitesse = 0;
      }
      distance += vitesse / 3.6 * dt;
    });

    if (phase < 3 && batterie <= 10) {
      _atterrir();
    } else if (t >= durees[phase]) {
      if (phase == 3) {
        _terminer();
      } else if (phase == 2) {
        _atterrir();
      } else {
        phase++;
        t = 0;
      }
    }
  }

  Future<void> _terminer() async {
    termine = true;
    timer?.cancel();
    final fin = DateTime.now();

    await FileSync.ajouter({
      'id': volId,
      'user_id': Supabase.instance.client.auth.currentUser!.id,
      'drone_id': widget.drone['id'],
      'farm_id': 'ferme_principale',
      'started_at': debut.toUtc().toIso8601String(),
      'ended_at': fin.toUtc().toIso8601String(),
      'duration_s': fin.difference(debut).inSeconds,
      'distance_m': distance,
      'battery_start': widget.drone['batterie'],
      'battery_end': batterie.round(),
      'status': abandon ? 'aborted' : 'completed',
    }, detections.values.toList());

    final attente = await FileSync.synchroniser();
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('Flight report'),
        content: Text('Distance : ${distance.round()} m\n'
            'Parcelle : ${detections.isEmpty ? '-' : 'North Wheat'}\n'
            'Alertes : ${detections.keys.join(', ')}\n'
            'Batterie : ${batterie.round()} %\n'
            '${attente > 0 ? 'En attente de synchronisation' : 'Vol enregistré'}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
    if (mounted) context.go('/home');
  }

  Future<void> _fermer() async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Abandonner le vol ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Oui')),
        ],
      ),
    );
    if (oui == true && !termine) {
      abandon = true;
      _terminer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: _fermer),
        title: Text('${titres[phase]} · ${(progres * 100).round()} %'),
        actions: [
          TextButton(
            onPressed: () => setState(() =>
                facteur = facteur >= 4 ? 0.5 : facteur * 2),
            child: Text('⚡ ${facteur}x'),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progres),
          Expanded(
            child: InteractiveViewer(
              child: CustomPaint(
                size: Size.infinite,
                painter: _Ferme(pos, hauteur, phase == 2 ? progres : 0,
                    detections.keys.toSet()),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                const Text('Auto-pilot is flying'),
                Text('🔋 ${batterie.round()} %   ↑ ${hauteur.round()} m   '
                    '${vitesse.round()} km/h   🛰 17'),
                if (phase == 2)
                  Text('🔴 ${detections.containsKey('pest') ? 1 : 0}   '
                      '🟠 ${detections.containsKey('unhealthy') ? 1 : 0}   '
                      '🟣 ${detections.containsKey('other') ? 1 : 0}'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: phase < 3 && hauteur > 0 ? _atterrir : null,
                  child: const Text('Land now'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Vue de dessus de la ferme
class _Ferme extends CustomPainter {
  final Offset pos;
  final double hauteur, scan;
  final Set<String> vues;
  _Ferme(this.pos, this.hauteur, this.scan, this.vues);

  @override
  void paint(Canvas canvas, Size s) {
    Offset o(double x, double z) =>
        Offset((x + 35) / 70 * s.width, (z + 60) / 70 * s.height);

    final p = Paint()..color = const Color(0xFF7BAF5C);
    canvas.drawRect(Offset.zero & s, p);

    p.color = const Color(0xFFC9B458);
    canvas.drawRect(Rect.fromPoints(o(-15, -52), o(15, -28)), p);
    p.color = const Color(0x663CCFCF);
    canvas.drawRect(Rect.fromPoints(o(-15, -52), o(15, -52 + 24 * scan)), p);
    p.color = Colors.blue;
    canvas.drawCircle(o(30, -20), 20, p);
    p.color = Colors.black54;
    canvas.drawCircle(o(0, 0), 24, p);

    for (final (type, c, _) in _anomalies) {
      if (!vues.contains(type)) continue;
      p
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(o(c.dx, c.dy), 18, p);
      p.style = PaintingStyle.fill;
    }

    p.color = const Color(0xFFF2B01E);
    canvas.drawCircle(o(pos.dx, pos.dy), 8 + hauteur / 3, p);
  }

  @override
  bool shouldRepaint(_Ferme old) => true;
}