import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _inscription = false;
  bool _chargement = false;

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _message(String texte) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Message'),
        content: SelectableText(texte),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _valider() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _chargement = true);
    final auth = Supabase.instance.client.auth;
    try {
      if (_inscription) {
        await auth.signUp(
          email: _email.text.trim(),
          password: _motDePasse.text,
          data: {'display_name': _nom.text.trim()},
        );
      } else {
        await auth.signInWithPassword(
          email: _email.text.trim(),
          password: _motDePasse.text,
        );
      }
      if (mounted) context.go('/home');
    } on AuthException catch (e) {
      if (!mounted) return;
      _message(switch (e.code) {
        'invalid_credentials' => 'E-mail ou mot de passe incorrect.',
        'user_already_exists' => 'Un compte existe déjà avec cet e-mail.',
        _ => 'Erreur : ${e.message}',
      });
     } catch (e) {
      if (mounted) _message('Erreur technique : $e');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _motDePasseOublie() async {
    final email = _email.text.trim();
    if (!email.contains('@')) return _message('Saisis d’abord ton e-mail.');
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) _message('Lien de réinitialisation envoyé.');
    } catch (_) {
      if (mounted) _message('Envoi impossible pour le moment.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  Text(_inscription ? 'Inscription' : 'Connexion',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 24),
                  if (_inscription)
                    TextFormField(
                      controller: _nom,
                      decoration: const InputDecoration(labelText: 'Nom'),
                      validator: (v) =>
                          v!.trim().isEmpty ? 'Nom obligatoire' : null,
                    ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                    validator: (v) =>
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(v!.trim())
                            ? null
                            : 'E-mail invalide',
                  ),
                  TextFormField(
                    controller: _motDePasse,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: 'Mot de passe'),
                    validator: (v) =>
                        v!.length < 8 ? '8 caractères minimum' : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _chargement ? null : _valider,
                    child: Text(_chargement
                        ? 'Patiente…'
                        : _inscription
                            ? 'Créer le compte'
                            : 'Se connecter'),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _inscription = !_inscription),
                    child: Text(_inscription
                        ? 'J’ai déjà un compte'
                        : 'Créer un compte'),
                  ),
                  if (!_inscription)
                    TextButton(
                      onPressed: _motDePasseOublie,
                      child: const Text('Mot de passe oublié ?'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}