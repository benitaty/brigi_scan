import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FileSync {
  static const _cle = 'file_vols';

  static Future<void> ajouter(
      Map<String, dynamic> vol, List<Map<String, dynamic>> detections) async {
    final p = await SharedPreferences.getInstance();
    final file = p.getStringList(_cle) ?? [];
    file.add(jsonEncode({'vol': vol, 'detections': detections}));
    await p.setStringList(_cle, file);
  }

  // Envoie les vols en attente et retourne le nombre restant
  static Future<int> synchroniser() async {
    final p = await SharedPreferences.getInstance();
    final db = Supabase.instance.client;
    final restants = <String>[];

    for (final texte in p.getStringList(_cle) ?? <String>[]) {
      try {
        final e = jsonDecode(texte);
        if (e['vol']['user_id'] != db.auth.currentUser?.id) {
          restants.add(texte);
          continue;
        }
        await db
            .from('flights')
            .upsert(e['vol'], ignoreDuplicates: true)
            .timeout(const Duration(seconds: 5));
        final det = List<Map<String, dynamic>>.from(e['detections']);
        if (det.isNotEmpty) {
          await db
              .from('detections')
              .upsert(det, ignoreDuplicates: true)
              .timeout(const Duration(seconds: 5));
        }
      } catch (_) {
        restants.add(texte);
      }
    }

    await p.setStringList(_cle, restants);
    return restants.length;
  }
}