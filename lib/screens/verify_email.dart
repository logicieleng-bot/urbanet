import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/shell.dart';
import 'package:urbanet/widgets/common.dart';

/// Confirmation de l'adresse e-mail après l'inscription, avec le code reçu par e-mail.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  final String email;
  const VerifyEmailScreen({required this.email, super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _code = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final code = _code.text.trim();
    if (code.length < 6 || code.length > 8) {
      setState(() => _erreur = 'Saisissez le code reçu par e-mail.');
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final nav = Navigator.of(context);
    try {
      await ref.read(authServiceProvider).verifierEmail(email: widget.email, code: code);
      ref.invalidate(listeProvider);
      nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const Shell()), (_) => false);
    } catch (e) {
      if (mounted) setState(() => _erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _renvoyer() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authServiceProvider).renvoyerCodeInscription(widget.email);
      messenger.showSnackBar(const SnackBar(content: Text('Un nouveau code a été envoyé.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(backgroundColor: Colors.white, elevation: 0, title: const Text('Confirmer votre e-mail')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'Un code de confirmation a été envoyé à ${widget.email}. Saisissez-le pour activer votre compte.',
                style: const TextStyle(fontSize: 15, height: 1.5, color: C.muted),
              ),
              const SizedBox(height: 20),
              LabeledField('Code reçu par e-mail',
                  hint: 'Code reçu par e-mail', controller: _code, keyboardType: TextInputType.number, error: _erreur),
              FilledButton(
                onPressed: _chargement ? null : _valider,
                child: _chargement
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Confirmer'),
              ),
              const SizedBox(height: 8),
              Center(child: TextButton(onPressed: _chargement ? null : _renvoyer, child: const Text('Renvoyer le code'))),
            ]),
          ),
        ),
      );
}
