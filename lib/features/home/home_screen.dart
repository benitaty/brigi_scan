import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/annonce.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final nom = user?.userMetadata?['display_name'] ??
        user?.email?.split('@').first ??
        '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Brigi+ Scan'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Bonjour $nom',
                style: Theme.of(context).textTheme.headlineMedium),
            const Spacer(),
            FilledButton(
              onPressed: () => context.push('/drones'),
              child: const Text('Nouveau vol'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => context.push('/history'),
              child: const Text('Mes vols'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.cake),
              label: const Text('Revoir l’annonce'),
              onPressed: () async {
                final annonce = await Annonce.charger();
                if (context.mounted) {
                  context.push('/anniversaire', extra: annonce);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}