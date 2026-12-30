import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _d(String id, String name, String label, String desc,
        int min, int kmh, int mp, int rotors) =>
    {
      'id': id,
      'name': name,
      'label': label,
      'description': desc,
      'endurance_min': min,
      'speed_kmh': kmh,
      'camera_mp': mp,
      'rotors': rotors,
    };

// Catalogue utilisé hors ligne
final dronesDefaut = [
  _d('sparrow_s4', 'Sparrow S4', 'Light', 'Light and nimble for small plots',
      30, 50, 20, 4),
  _d('kestrel_h6', 'Kestrel H6', 'Balanced',
      'Six rotors and a multispectral eye', 38, 64, 48, 6),
  _d('condor_x8', 'Condor X8', 'Big farms', 'Maps whole farms in one go', 45,
      50, 61, 8),
];

class DroneSelectionScreen extends StatefulWidget {
  const DroneSelectionScreen({super.key});

  @override
  State<DroneSelectionScreen> createState() => _DroneSelectionState();
}

class _DroneSelectionState extends State<DroneSelectionScreen> {
  List<Map<String, dynamic>> drones = dronesDefaut;
  String choix = 'kestrel_h6';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final r = await Supabase.instance.client
          .from('drones')
          .select()
          .order('rotors', ascending: true)
          .timeout(const Duration(seconds: 3));
      if (mounted && r.isNotEmpty) setState(() => drones = r);
    } catch (_) {
      // hors ligne : on garde le catalogue intégré
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = drones.firstWhere((e) => e['id'] == choix);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose your drone'),
        leading: CloseButton(onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Column(
              key: ValueKey(choix),
              children: [
                const Icon(Icons.toys, size: 100),
                Text(d['name'],
                    style: Theme.of(context).textTheme.headlineMedium),
                Text(d['description']),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text('${d['endurance_min']} min')),
                    Chip(label: Text('${d['speed_kmh']} km/h')),
                    Chip(label: Text('${d['camera_mp']} MP')),
                  ],
                ),
              ],
            ),
          ),
          for (final e in drones)
            Card(
              child: ListTile(
                title: Text(e['name']),
                subtitle: Text(e['label']),
                trailing: Icon(e['id'] == choix
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                onTap: () => setState(() => choix = e['id']),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.push('/preflight', extra: d),
            child: const Text('Continue →'),
          ),
        ],
      ),
    );
  }
}