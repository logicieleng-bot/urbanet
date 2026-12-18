import 'package:flutter/material.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/widgets/common.dart';

/// Bloc d'état réutilisable : liste vide, erreur réseau, permission refusée.
class StateBlock extends StatelessWidget {
  final String label, title, text, action;
  final VoidCallback onTap;
  const StateBlock(this.label, this.title, this.text, this.action, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.muted)),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(text, style: const TextStyle(fontSize: 14, color: C.muted)),
          ),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 20)),
            child: Text(action),
          ),
        ]),
      );
}

/// Emplacements gris pendant le chargement de la liste.
class ReportSkeleton extends StatelessWidget {
  const ReportSkeleton({super.key});

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: const Color(0xFFE3E8F0), borderRadius: BorderRadius.circular(8)),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('CHARGEMENT', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.muted)),
          const SizedBox(height: 10),
          _bar(double.infinity, 72),
          _bar(220, 14),
          _bar(140, 12),
        ]),
      );
}

/// Aperçu de tous les états de l'interface.
class StatesScreen extends StatelessWidget {
  const StatesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
            const ScreenBar('États de l’interface'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                const ReportSkeleton(),
                StateBlock('LISTE VIDE', 'Aucun signalement près de vous', 'Soyez le premier à améliorer votre quartier.',
                    'Créer un signalement', () {}),
                StateBlock('ERREUR', 'Impossible de charger la liste', 'Vérifiez votre connexion et réessayez.', 'Réessayer', () {}),
                StateBlock('PERMISSION REFUSÉE', 'Localisation désactivée', 'Activez-la pour signaler à l’endroit exact.',
                    'Ouvrir les réglages', () {}),
              ]),
            ),
          ]),
        ),
      );
}
