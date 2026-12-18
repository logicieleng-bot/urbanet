import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/nouveau_signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';

/// Signalements enregistrés hors ligne, en attente de réseau (B8).
class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  bool _envoi = false;

  Widget _item(EnvoiEnAttente e) {
    final s = e.signalement;
    final libelle = ref.watch(typeLibelleProvider(s.type));
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 64, height: 64, child: PhotoSlot(height: 64, filePath: s.photoPath, radius: const BorderRadius.all(Radius.circular(12)))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.titre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(libelle, style: const TextStyle(fontSize: 13, color: C.muted)),
            ),
            const SizedBox(height: 4),
            const Pill('En attente de réseau', Color(0xFFFFE4CC), Color(0xFF7A3300)),
          ]),
        ),
      ]),
    );
  }

  Future<void> _envoyerMaintenant() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _envoi = true);
    try {
      final sync = ref.read(syncServiceProvider);
      if (!await ref.read(connexionServiceProvider).enLigne()) {
        messenger.showSnackBar(const SnackBar(content: Text('Toujours hors ligne : envoi impossible pour le moment.')));
        return;
      }
      if (!ref.read(estConnecteProvider)) {
        messenger.showSnackBar(const SnackBar(content: Text('Connectez-vous pour envoyer vos signalements.')));
        return;
      }
      final envoyes = await sync.envoyerEnAttente();
      final restants = await sync.nombreEnAttente();
      ref.invalidate(enAttenteProvider);
      messenger.showSnackBar(SnackBar(
        content: Text(restants == 0
            ? '${pluriel(envoyes, 'signalement envoyé', 'signalements envoyés')}'
            : '${pluriel(envoyes, 'envoyé')}, $restants restant(s). Réessayez plus tard.'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final attente = ref.watch(enAttenteProvider);
    final enLigne = ref.watch(enLigneProvider).valueOrNull ?? true;
    final liste = attente.valueOrNull ?? const <EnvoiEnAttente>[];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const ScreenBar('Envois en attente'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
              if (!enLigne)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: const Color(0xFFFFF1DC), borderRadius: BorderRadius.circular(14)),
                  child: const Text('Hors ligne · ces signalements partiront au retour du réseau.',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF6B3A00))),
                ),
              if (attente.isLoading && liste.isEmpty) const Center(child: CircularProgressIndicator(color: C.green)),
              if (!attente.isLoading && liste.isEmpty)
                StateBlock('FILE VIDE', 'Aucun envoi en attente', 'Vos signalements créés sans réseau apparaîtront ici.', 'Actualiser',
                    () => ref.invalidate(enAttenteProvider)),
              for (final e in liste) _item(e),
            ]),
          ),
          if (liste.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              color: Colors.white,
              child: FilledButton(
                onPressed: _envoi ? null : _envoyerMaintenant,
                child: _envoi
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Envoyer maintenant'),
              ),
            ),
        ]),
      ),
    );
  }
}
