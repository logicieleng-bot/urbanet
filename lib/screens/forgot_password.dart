import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/shell.dart';
import 'package:urbanet/widgets/common.dart';

/// Mot de passe oublié, en deux étapes sans lien externe :
/// 1) saisie de l'e-mail → un code est envoyé ; 2) saisie du code + nouveau mot de passe.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  final String emailInitial;
  const ForgotPasswordScreen({this.emailInitial = '', super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.emailInitial);
  final _code = TextEditingController();
  final _mdp = TextEditingController();
  final _confirmation = TextEditingController();
  bool _codeEnvoye = false;
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _mdp.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _envoyerCode() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _erreur = 'Saisissez une adresse e-mail valide.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(authServiceProvider).envoyerCodeReinitialisation(email);
      if (mounted) setState(() => _codeEnvoye = true);
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _valider() async {
    final code = _code.text.trim();
    if (code.length < 6 || code.length > 8) {
      setState(() => _erreur = 'Saisissez le code reçu par e-mail.');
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
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authServiceProvider).reinitialiserMotDePasse(
            email: _email.text.trim(),
            code: code,
            nouveauMotDePasse: _mdp.text,
          );
      ref.invalidate(listeProvider);
      messenger.showSnackBar(const SnackBar(content: Text('Mot de passe modifié. Vous êtes connecté.')));
      nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const Shell()), (_) => false);
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, elevation: 0, title: const Text('Mot de passe oublié')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                _codeEnvoye
                    ? 'Un code a été envoyé à ${_email.text.trim()}. Saisissez-le avec votre nouveau mot de passe.'
                    : 'Saisissez l’e-mail de votre compte : nous vous enverrons un code de vérification.',
                style: const TextStyle(fontSize: 15, height: 1.5, color: C.muted),
              ),
              const SizedBox(height: 20),
              if (!_codeEnvoye) ...[
                LabeledField('E-mail',
                    hint: 'vous@exemple.cm', controller: _email, keyboardType: TextInputType.emailAddress, error: _erreur),
                FilledButton(
                  onPressed: _chargement ? null : _envoyerCode,
                  child: _chargement ? const _Attente() : const Text('Envoyer le code'),
                ),
              ] else ...[
                LabeledField('Code reçu par e-mail',
                    hint: 'Code reçu par e-mail', controller: _code, keyboardType: TextInputType.number, textInputAction: TextInputAction.next),
                LabeledField('Nouveau mot de passe', obscure: true, controller: _mdp, textInputAction: TextInputAction.next),
                LabeledField('Confirmer le mot de passe', obscure: true, controller: _confirmation, error: _erreur),
                FilledButton(
                  onPressed: _chargement ? null : _valider,
                  child: _chargement ? const _Attente() : const Text('Changer le mot de passe'),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _chargement ? null : _envoyerCode,
                    child: const Text('Renvoyer le code'),
                  ),
                ),
              ],
            ]),
          ),
        ),
      );
}

class _Attente extends StatelessWidget {
  const _Attente();

  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white));
}
