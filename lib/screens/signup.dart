import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/shell.dart';
import 'package:urbanet/screens/verify_email.dart';
import 'package:urbanet/widgets/common.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  final _confirmation = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _mdp.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _inscrire() async {
    final nom = _nom.text.trim();
    final email = _email.text.trim();
    if (nom.isEmpty || email.isEmpty) {
      setState(() => _erreur = 'Renseignez votre nom et votre e-mail.');
      return;
    }
    if (_mdp.text.length < 6) {
      setState(() => _erreur = 'Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }
    if (_mdp.text != _confirmation.text) {
      setState(() => _erreur = 'Les mots de passe ne correspondent pas.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final nav = Navigator.of(context);
    try {
      final auth = ref.read(authServiceProvider);
      await auth.inscrire(email: email, motDePasse: _mdp.text, nom: nom);
      if (!mounted) return;
      if (auth.estConnecte) {
        nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const Shell()), (_) => false);
      } else {
        // Confirmation d'e-mail activée : on demande le code reçu par e-mail.
        nav.push(MaterialPageRoute<void>(builder: (_) => VerifyEmailScreen(email: email)));
      }
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          Container(
            width: double.infinity,
            height: 220,
            color: C.deepGreen,
            padding: const EdgeInsets.fromLTRB(12, 0, 28, 0),
            child: SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Retour',
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 16, top: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Créer un compte', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
                    SizedBox(height: 6),
                    Text('Commune de ${AppConst.commune}', style: TextStyle(fontSize: 14, color: Color(0xB3FFFFFF))),
                  ]),
                ),
              ]),
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -32),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(children: [
                    LabeledField('Nom', hint: 'Votre nom', controller: _nom, textInputAction: TextInputAction.next),
                    LabeledField('E-mail',
                        hint: 'vous@exemple.cm', controller: _email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next),
                    LabeledField('Mot de passe', obscure: true, controller: _mdp, textInputAction: TextInputAction.next),
                    LabeledField('Confirmer le mot de passe', obscure: true, controller: _confirmation, error: _erreur),
                    FilledButton(
                      onPressed: _chargement ? null : _inscrire,
                      child: _chargement
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : const Text('Créer mon compte'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Déjà inscrit ? Se connecter'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
}
