import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/forgot_password.dart';
import 'package:urbanet/screens/shell.dart';
import 'package:urbanet/screens/signup.dart';
import 'package:urbanet/widgets/common.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _entrer() => Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const Shell()),
        (_) => false,
      );

  Future<void> _connecter() async {
    final email = _email.text.trim();
    if (email.isEmpty || _motDePasse.text.isEmpty) {
      setState(() => _erreur = 'Saisissez votre e-mail et votre mot de passe.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(authServiceProvider).connecter(email: email, motDePasse: _motDePasse.text);
      ref.invalidate(listeProvider);
      if (mounted) _entrer();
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
            height: 300,
            color: C.deepGreen,
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 0),
            child: SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                const AppLogo(64),
                const SizedBox(height: 18),
                const Text(AppConst.appName, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 8),
                const Text(AppConst.slogan, style: TextStyle(fontSize: 16, height: 1.5, color: Color(0xE0FFFFFF))),
                const SizedBox(height: 6),
                const Text('Commune de ${AppConst.commune}', style: TextStyle(fontSize: 13, color: Color(0xB3FFFFFF))),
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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Connexion', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    LabeledField('E-mail',
                        hint: 'vous@exemple.cm', controller: _email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next),
                    LabeledField('Mot de passe', obscure: true, controller: _motDePasse, error: _erreur),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _chargement
                            ? null
                            : () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(builder: (_) => ForgotPasswordScreen(emailInitial: _email.text.trim())),
                                ),
                        child: const Text('Mot de passe oublié ?'),
                      ),
                    ),
                    FilledButton(
                      onPressed: _chargement ? null : _connecter,
                      child: _chargement
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : const Text('Se connecter'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _chargement ? null : _entrer, child: const Text('Continuer sans compte')),
                    const SizedBox(height: 20),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SignupScreen())),
                        child: const Text('Pas encore de compte ? Créer un compte'),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
}
