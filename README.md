# Brigi+ Scan

Simulateur de drone agricole (Flutter + Supabase). Projet réalisé seule.

## Installation
1. `flutter pub get`
2. Créer un projet Supabase, puis exécuter `supabase/migrations/001_schema.sql` et `supabase/seed.sql`
3. Créer `config.json` à la racine (non versionné) :
   `{"SUPABASE_URL": "...", "SUPABASE_ANON_KEY": "clé publique"}`
4. `flutter run --dart-define-from-file=config.json`

Tester l'annonce : ajouter `--dart-define=FORCE_SHOW=true`

Si le projet Supabase est en pause : ouvrir le tableau de bord et le réactiver.

## Réalisé
- Annonce d'anniversaire animée
- Inscription, connexion, accueil
- Choix du drone, contrôle avant vol
- Vol automatique et scan en 2D, atterrissage, rapport
- Historique et file d'attente hors ligne
- Règles d'accès RLS, rôle enseignant en lecture

## Non réalisé ou incomplet
Scène 3D, vue caméra, Map, pilotage manuel, écran de profil, export PDF,
suppression d'un vol, filtre enseignant par étudiant, thème mémorisé,
tests automatisés.

Les caractéristiques du Sparrow S4 sont des valeurs choisies.