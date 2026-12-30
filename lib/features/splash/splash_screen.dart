import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/annonce.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  Future<void> _demarrer() async {
    // Charge l'annonce pendant les 2 secondes du splash
    final resultats = await Future.wait([
      Annonce.charger(),
      Future.delayed(const Duration(seconds: 2)),
    ]);
    if (!mounted) return;

    final annonce = resultats[0] as Annonce;
    const force = bool.fromEnvironment('FORCE_SHOW');

    if (force || annonce.estAujourdhui(DateTime.now())) {
      context.go('/anniversaire', extra: annonce);
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.agriculture,
                size: 80, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            const Text('Brigi+ Scan',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}