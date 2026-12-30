import 'dart:io';

const fichiers = '''
lib/main.dart
lib/router.dart
lib/core/textes.dart
lib/core/theme/app_theme.dart
lib/core/theme/theme_controller.dart
lib/data/remote/supabase_service.dart
lib/data/local/cache_local.dart
lib/data/local/file_sync.dart
lib/data/models/drone.dart
lib/data/models/ferme.dart
lib/data/models/vol.dart
lib/data/models/detection.dart
lib/data/models/annonce.dart
lib/features/splash/splash_screen.dart
lib/features/birthday/birthday_screen.dart
lib/features/birthday/birthday_rule.dart
lib/features/birthday/confetti_painter.dart
lib/features/auth/login_screen.dart
lib/features/auth/register_screen.dart
lib/features/auth/forgot_password_screen.dart
lib/features/home/home_screen.dart
lib/features/home/profile_screen.dart
lib/features/drone_selection/drone_selection_screen.dart
lib/features/preflight/preflight_screen.dart
lib/features/flight/flight_screen.dart
lib/features/flight/flight_controller.dart
lib/features/flight/scene_3d.dart
lib/features/scanning/scan_controller.dart
lib/features/history/history_screen.dart
lib/features/history/report_screen.dart
lib/features/history/pdf_export.dart
assets/data/drones.json
assets/data/ferme.json
assets/data/birthday_default.json
assets/web/scene.html
supabase/migrations/001_schema.sql
supabase/seed.sql
config.json
README.md
''';

const dossiers = [
  'lib/core/widgets',
  'lib/features/flight/widgets',
  'test',
];

void main() {
  for (final dossier in dossiers) {
    Directory(dossier).createSync(recursive: true);
  }

  for (final chemin in fichiers.trim().split('\n')) {
    final fichier = File(chemin.trim());
    // Un fichier existant n'est jamais écrasé
    if (!fichier.existsSync()) {
      fichier.createSync(recursive: true);
      print('Créé : ${fichier.path}');
    }
  }

  final gitignore = File('.gitignore');
  final contenu = gitignore.existsSync() ? gitignore.readAsStringSync() : '';
  if (!contenu.contains('config.json')) {
    gitignore.writeAsStringSync('\nconfig.json\n', mode: FileMode.append);
  }

  print('Terminé.');
}