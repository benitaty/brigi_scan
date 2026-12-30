import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/models/annonce.dart';
import 'features/auth/login_screen.dart';
import 'features/birthday/birthday_screen.dart';
import 'features/home/home_screen.dart';
import 'features/splash/splash_screen.dart';

final router = GoRouter(
  redirect: (context, state) {
    final connecte = Supabase.instance.client.auth.currentSession != null;
    final page = state.matchedLocation;
    // Ces deux pages sont visibles sans être connecté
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
      builder: (_, state) => BirthdayScreen(
        annonce: state.extra as Annonce? ?? const Annonce(),
      ),
    ),
  ],
);