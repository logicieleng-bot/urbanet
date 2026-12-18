import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/detail.dart';
import 'package:urbanet/screens/login.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';

/// Sujets suivis : un interrupteur par type + nouveaux signalements de ces sujets.
class FollowedScreen extends ConsumerWidget {
  const FollowedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connecte = ref.watch(estConnecteProvider);
    final types = ref.watch(typesProvider).valueOrNull ?? const [];
    final sujets = ref.watch(sujetsProvider);
    final suivis = sujets.valueOrNull ?? <String>{};
    final nouveaux = ref.watch(nouveauxSujetsProvider);

    if (!connecte) {
      return Scaffold(
        body: SafeArea(
          child: Column(children: [
            const ScreenBar('Sujets suivis'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StateBlock('COMPTE REQUIS', 'Connectez-vous', 'Le suivi de sujets nécessite un compte.', 'Se connecter',
                  () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const LoginScreen()))),
            ),
          ]),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
          const ScreenBar('Sujets suivis'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              for (final t in types)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.libelle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  value: suivis.contains(t.code),
                  onChanged: (v) async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await ref.read(sujetsProvider.notifier).basculer(t.code, v);
                    } catch (e) {
                      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
                    }
                  },
                ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: Text('NOUVEAUX CES 7 DERNIERS JOURS',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.muted, letterSpacing: .4)),
          ),
          nouveaux.when(
            loading: () => const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: C.green))),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(messageErreur(e), style: const TextStyle(color: C.muted)),
            ),
            data: (liste) => Column(children: [
              if (liste.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Align(alignment: Alignment.centerLeft, child: Text('Aucun nouveau signalement.', style: TextStyle(color: C.muted))),
                ),
              for (final r in liste)
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(r))),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        SizedBox(width: 64, height: 64, child: PhotoSlot(height: 64, url: r.photoUrl, radius: const BorderRadius.all(Radius.circular(12)))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.titre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3)),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text('${ref.watch(typeLibelleProvider(r.type))} · ${tempsRelatif(r.createdAt)}',
                                  style: const TextStyle(fontSize: 13, color: C.muted)),
                            ),
                            const SizedBox(height: 4),
                            StatusPill(r.statut),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
