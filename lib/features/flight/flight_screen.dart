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
  Offset(0, 0), Offset(-25, -15), Offset(-20, -45),
  Offset(25, -45), Offset(20, -15), Offset(-15, -50),
];

const _messages = {
  'pest': 'Pest hotspot spotted · North Wheat',
  'unhealthy': 'Unhealthy crop spotted · North Wheat',
  'other': 'Water stress spotted · North Wheat',
};

class FlightScreen extends StatefulWidget {
  final Map<String, dynamic> drone;
  const FlightScreen({super.key, required this.drone});

  @override
  State<FlightScreen> createState() => _FlightState();
}

class _FlightState extends State<FlightScreen> {
  static const titres = ['Takeoff', 'Farm exploration', 'Crop scanning', 'Landing'];
  static const durees = [8.0, 15.0, 20.0, 4.0];

  int phase = 0;
  double t = 0, hauteur = 0, vitesse = 0, distance = 0, facteur = 1;
  late double batterie = (widget.drone['batterie'] as int).toDouble();
  Offset pos = Offset.zero, depart = Offset.zero;
  double hauteurDepart = 0;
  bool abandon = false, termine = false, manuel = false;
  String vue = 'Follow';
  double zoom = 1, zoomDebut = 1, rec = 0, resteAlerte = 0;
  String alerte = '';
  final debut = DateTime.now();
  final detections = <String, Map<String, dynamic>>{};
  final volId = const Uuid().v4();
  Timer? timer;

  double get progres => (t / durees[phase]).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _avancer());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _atterrir() => setState(() {
        manuel = false;
        depart = pos;
        hauteurDepart = hauteur;
        phase = 3;
        t = 0;
      });

  void _detecter() {
    if (phase != 2) return;
    for (final (type, centre, rayon) in _anomalies) {
      if ((pos - centre).distance < rayon && !detections.containsKey(type)) {
        detections[type] = {
          'id': const Uuid().v4(),
          'flight_id': volId,
          'type': type,
          'field_name': 'North Wheat',
          'position': {'x': centre.dx, 'z': centre.dy},
          'detected_at': DateTime.now().toUtc().toIso8601String(),
        };
        alerte = _messages[type]!;
        resteAlerte = 3;
      }
    }
  }

  // Pilotage manuel
  void _bouger(double dx, double dz) => setState(() {
        pos = Offset((pos.dx + dx).clamp(-35.0, 35.0),
            (pos.dy + dz).clamp(-60.0, 10.0));
        distance += 3;
        _detecter();
      });

  void _avancer() {
    final etat = WidgetsBinding.instance.lifecycleState;
    if (termine || (etat != null && etat != AppLifecycleState.resumed)) return;
    final dt = 0.1 * facteur;

    setState(() {
      batterie = (batterie - dt / 2).clamp(0.0, 100.0);
      if (vue == 'Camera') rec += 0.1;
      if (resteAlerte > 0) resteAlerte -= 0.1;
      if (manuel) {
        vitesse = 0;
        return;
      }
      t += dt;
      final p = progres;
      if (phase == 0) {
        hauteur = 18 * p;
      } else if (phase == 1) {
        hauteur = 15 + 3 * (1 - 2 * p).abs();
        vitesse = [9.0, 16.0, 18.0, 27.0][(p * 3.99).floor()];
        final s = p * (_trajet.length - 1);
        final i = s.floor().clamp(0, _trajet.length - 2);
        pos = Offset.lerp(_trajet[i], _trajet[i + 1], s - i)!;
      } else if (phase == 2) {
        hauteur = 12;
        vitesse = 17;
        final i = (p * 5).floor().clamp(0, 4);
        final f = p * 5 - i;
        pos = Offset(i.isEven ? -15 + 30 * f : 15 - 30 * f, -52 + (i + .5) * 4.8);
        _detecter();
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
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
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
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Oui')),
        ],
      ),
    );
    if (oui == true && !termine) {
      abandon = true;
      _terminer();
    }
  }

  String get _bulle {
    if (resteAlerte > 0) return '⚠️ $alerte';
    if (manuel) return 'You are flying · utilise les flèches';
    return [
      'Lifting off · Spinning up ${widget.drone['rotors']} rotors',
      'Exploring the farm · Take the sticks any time',
      'Scanning North Wheat · Thermal + multispectral',
      'Landing',
    ][phase];
  }

  Widget _fleche(IconData icone, double dx, double dz) =>
      IconButton.filledTonal(
          onPressed: () => _bouger(dx, dz), icon: Icon(icone));

  Widget _scene() {
    final chrono = '${(rec ~/ 60).toString().padLeft(2, '0')}:'
        '${(rec.toInt() % 60).toString().padLeft(2, '0')}';
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          onScaleStart: (_) => zoomDebut = zoom,
          onScaleUpdate: (d) =>
              setState(() => zoom = (zoomDebut * d.scale).clamp(0.5, 3.0)),
          child: CustomPaint(
            painter: _Ferme(pos, hauteur, phase == 2 ? progres : 0,
                detections.keys.toSet(), vue, zoom),
          ),
        ),
      ),
      Positioned(
        top: 8, left: 8, right: 8,
        child: Center(child: Chip(label: Text(_bulle))),
      ),
      Positioned(
        right: 8, top: 70,
        child: Column(children: [
          IconButton.filledTonal(
              onPressed: () => setState(() => zoom = (zoom * 1.25).clamp(0.5, 3.0)),
              icon: const Icon(Icons.add)),
          IconButton.filledTonal(
              onPressed: () => setState(() => zoom = (zoom / 1.25).clamp(0.5, 3.0)),
              icon: const Icon(Icons.remove)),
        ]),
      ),
      if (vue == 'Camera') ...[
        const Center(child: Icon(Icons.add, color: Colors.white, size: 48)),
        Positioned(
          bottom: 8, left: 8,
          child: Container(
            color: Colors.black54,
            padding: const EdgeInsets.all(6),
            child: Text(
                '● REC $chrono  ${zoom.toStringAsFixed(1)}×  TILT −32°\n'
                'THERMAL + MULTISPECTRAL',
                style: const TextStyle(color: Colors.white, fontFamily: 'monospace')),
          ),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: _fermer),
        title: Text('${titres[phase]} · ${(progres * 100).round()} %'),
        actions: [
          TextButton(
            onPressed: () =>
                setState(() => facteur = facteur >= 4 ? 0.5 : facteur * 2),
            child: Text('⚡ ${facteur}x'),
          ),
        ],
      ),
      body: Column(children: [
        LinearProgressIndicator(value: progres),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'Follow', label: Text('Follow')),
            ButtonSegment(value: 'Camera', label: Text('Camera')),
            ButtonSegment(value: 'Map', label: Text('Map')),
          ],
          selected: {vue},
          onSelectionChanged: (s) => setState(() => vue = s.first),
        ),
        Expanded(child: ClipRect(child: _scene())),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            Text(manuel ? 'You are flying' : 'Auto-pilot is flying'),
            Text(
              '🔋 ${batterie.round()} %   ↑ ${hauteur.round()} m   '
              '${vitesse.round()} km/h   🛰 17',
              style: TextStyle(
                  color: batterie <= 15
                      ? Colors.red
                      : batterie <= 30
                          ? Colors.orange
                          : null),
            ),
            if (phase == 2)
              Text('🔴 ${detections.containsKey('pest') ? 1 : 0}   '
                  '🟠 ${detections.containsKey('unhealthy') ? 1 : 0}   '
                  '🟣 ${detections.containsKey('other') ? 1 : 0}'),
            if (manuel)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _fleche(Icons.arrow_back, -3, 0),
                _fleche(Icons.arrow_upward, 0, -3),
                _fleche(Icons.arrow_downward, 0, 3),
                _fleche(Icons.arrow_forward, 3, 0),
              ]),
            Row(children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: phase == 1 || phase == 2
                      ? () => setState(() => manuel = !manuel)
                      : null,
                  child: Text(manuel ? 'Auto-pilot' : 'Fly myself'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: phase < 3 && hauteur > 0 ? _atterrir : null,
                  child: const Text('Land now'),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Ferme extends CustomPainter {
  final Offset pos;
  final double hauteur, scan, zoom;
  final Set<String> vues;
  final String vue;
  _Ferme(this.pos, this.hauteur, this.scan, this.vues, this.vue, this.zoom);

  @override
  void paint(Canvas canvas, Size s) {
    final centre = vue == 'Map' ? const Offset(0, -25) : pos;
    final k = s.shortestSide / 70 * zoom *
        (vue == 'Map' ? 1 : vue == 'Follow' ? 1.6 : 3.5);
    Offset o(double x, double z) => Offset(
        s.width / 2 + (x - centre.dx) * k, s.height / 2 + (z - centre.dy) * k);

    final p = Paint()..color = const Color(0xFF7BAF5C);
    canvas.drawRect(Offset.zero & s, p);
    p.color = const Color(0xFFC9B458);
    canvas.drawRect(Rect.fromPoints(o(-15, -52), o(15, -28)), p);
    p.color = const Color(0x663CCFCF);
    canvas.drawRect(Rect.fromPoints(o(-15, -52), o(15, -52 + 24 * scan)), p);
    p.color = Colors.blue;
    canvas.drawCircle(o(30, -20), 6 * k, p);
    p.color = Colors.black54;
    canvas.drawCircle(o(0, 0), 4 * k, p);

    if (vue == 'Map') {
      p
        ..color = Colors.white70
        ..strokeWidth = 2;
      for (var i = 0; i < _trajet.length - 1; i++) {
        canvas.drawLine(o(_trajet[i].dx, _trajet[i].dy),
            o(_trajet[i + 1].dx, _trajet[i + 1].dy), p);
      }
    }

    for (final (type, c, rayon) in _anomalies) {
      if (!vues.contains(type)) continue;
      p
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(o(c.dx, c.dy), rayon * k, p);
      p.style = PaintingStyle.fill;
    }

    if (vue != 'Camera') {
      p.color = const Color(0xFFF2B01E);
      canvas.drawCircle(o(pos.dx, pos.dy), 8 + hauteur / 3, p);
    }
  }

  @override
  bool shouldRepaint(_Ferme old) => true;
}