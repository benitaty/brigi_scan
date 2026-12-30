import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/models/annonce.dart';
import 'features/auth/login_screen.dart';
import 'features/birthday/birthday_screen.dart';
import 'features/drone_selection/drone_selection_screen.dart';
import 'features/flight/flight_screen.dart';
import 'features/history/history_screen.dart';
import 'features/home/home_screen.dart';
import 'features/preflight/preflight_screen.dart';
import 'features/splash/splash_screen.dart';

final router = GoRouter(
  redirect: (context, state) {
    final connecte = Supabase.instance.client.auth.currentSession != null;
    final page = state.matchedLocation;
    if (page == '/' || page == '/anniversaire') return null;
    if (!connecte && page != '/login') return '/login';
    if (connecte && page == '/login') return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(
      path: '/anniversaire',
      builder: (_, s) => BirthdayScreen(
        annonce: s.extra as Annonce? ?? const Annonce(),
      ),
    ),
    GoRoute(
        path: '/drones', builder: (_, __) => const DroneSelectionScreen()),
    GoRoute(
      path: '/preflight',
      builder: (_, s) => PreflightScreen(
        drone: s.extra as Map<String, dynamic>? ?? dronesDefaut[1],
      ),
    ),
    GoRoute(
      path: '/flight',
      builder: (_, s) => FlightScreen(
        drone: s.extra as Map<String, dynamic>? ??
            {...dronesDefaut[1], 'batterie': 64},
      ),
    ),
    GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
  ],
);