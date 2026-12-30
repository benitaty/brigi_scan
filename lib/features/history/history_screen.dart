import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/local/file_sync.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<(int, List<Map<String, dynamic>>)> _charger() async {
    final attente = await FileSync.synchroniser();
    final vols = await Supabase.instance.client
        .from('flights')
        .select('*, drones(name), profiles(display_name), detections(type)')
        .order('started_at', ascending: false);
    return (attente, vols);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes vols')),
      body: FutureBuilder(
        future: _charger(),
        builder: (context, s) {
          if (s.hasError) {
            return const Center(child: Text('Serveur injoignable.'));
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (attente, vols) = s.data!;
          if (vols.isEmpty && attente == 0) {
            return const Center(child: Text('Aucun vol pour le moment.'));
          }
          return ListView(
            children: [
              if (attente > 0)
                ListTile(title: Text('$attente vol(s) en attente')),
              for (final v in vols)
                ExpansionTile(
                  title: Text('${DateTime.parse(v['started_at']).toLocal()}'
                      .substring(0, 16)),
                  subtitle: Text('${v['drones']['name']} · '
                      '${v['duration_s']} s · '
                      '${v['detections'].length} alerte(s) · '
                      '${v['profiles']['display_name']}'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                          'Distance : ${v['distance_m'].round()} m\n'
                          'Batterie restante : ${v['battery_end']} %\n'
                          'Alertes : ${v['detections'].map((d) => d['type']).join(', ')}'),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}