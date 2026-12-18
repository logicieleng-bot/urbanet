import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/create.dart';
import 'package:urbanet/screens/login.dart';

/// Ouvre la création d'un signalement. Réservée aux comptes connectés (B4) :
/// un visiteur est invité à se connecter.
Future<void> ouvrirCreation(BuildContext context, WidgetRef ref) async {
  if (ref.read(estConnecteProvider)) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const CreateScreen()),
    );
    return;
  }
  final seConnecter = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Connexion requise'),
      content: const Text('Pour créer un signalement, connectez-vous. Vous pouvez continuer à consulter sans compte.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Plus tard')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Se connecter'),
        ),
      ],
    ),
  );
  if (seConnecter == true && context.mounted) {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
  }
}
