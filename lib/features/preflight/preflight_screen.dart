import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PreflightScreen extends StatefulWidget {
  final Map<String, dynamic> drone;
  const PreflightScreen({super.key, required this.drone});

  @override
  State<PreflightScreen> createState() => _PreflightState();
}

class _PreflightState extends State<PreflightScreen> {
  int batterie = 64;
  int pas = 0;
  Timer? timer;

  int get rotors => widget.drone['rotors'];
  bool get fini => pas >= rotors + 12;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 400), (t) {
      setState(() => pas++);
      if (fini) t.cancel();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Widget _ligne(String titre, String texte, bool ok) {
    return ListTile(
      title: Text(titre),
      subtitle: Text(texte),
      trailing: ok
          ? const Icon(Icons.check_circle, color: Colors.green)
          : const SizedBox(
              width: 20, height: 20, child: CircularProgressIndicator()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final helicesOk = pas >= rotors + 2;
    final satellites = (pas - rotors + 6).clamp(8, 17);
    final autonomie = (widget.drone['endurance_min'] * batterie / 100).round();

    return Scaffold(
      appBar: AppBar(title: Text('Pre-flight check · ${widget.drone['name']}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _ligne('Battery', '$batterie % · $autonomie min', pas >= 2),
            TextButton(
              onPressed: () => setState(() => batterie = 100),
              child: const Text('Charge to 100%'),
            ),
            _ligne(
              'Propellers',
              helicesOk
                  ? '$rotors rotors spinning smoothly'
                  : 'Testing rotor ${(pas - 1).clamp(1, rotors)} / $rotors',
              helicesOk,
            ),
            _ligne('GPS', helicesOk ? '$satellites satellites' : 'Waiting',
                fini),
            const Spacer(),
            FilledButton(
              onPressed: fini
                  ? () => context.go('/flight',
                      extra: {...widget.drone, 'batterie': batterie})
                  : null,
              child: Text(fini ? 'Take off' : 'Checking…'),
            ),
          ],
        ),
      ),
    );
  }
}