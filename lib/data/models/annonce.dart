import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Annonce {
  final String titre, nom, message;
  final int mois, jour;
  final bool active;

  const Annonce({
    this.titre = 'Joyeux anniversaire !',
    this.nom = 'Monsieur Gaëtan MVIBUNDULU',
    this.message =
        'Toute l’équipe Brigi+ Scan vous souhaite une merveilleuse journée.',
    this.mois = 12,
    this.jour = 30,
    this.active = true,
  });

  factory Annonce.fromMap(Map<String, dynamic> m) => Annonce(
        titre: m['title'],
        nom: m['name'],
        message: m['message'],
        mois: m['month'],
        jour: m['day'],
        active: m['enabled'],
      );

  bool estAujourdhui(DateTime d) => active && d.month == mois && d.day == jour;

  // Serveur, sinon copie locale, sinon valeurs par défaut
  static Future<Annonce> charger() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final lignes = await Supabase.instance.client
          .from('announcements')
          .select()
          .order('enabled', ascending: false)
          .limit(1)
          .timeout(const Duration(seconds: 3));
      if (lignes.isNotEmpty) {
        await prefs.setString('annonce', jsonEncode(lignes.first));
        return Annonce.fromMap(lignes.first);
      }
    } catch (_) {}
    final copie = prefs.getString('annonce');
    return copie == null
        ? const Annonce()
        : Annonce.fromMap(jsonDecode(copie));
  }
}