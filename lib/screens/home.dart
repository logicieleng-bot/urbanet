import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/type_signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/detail.dart';
import 'package:urbanet/screens/navigation.dart';
import 'package:urbanet/screens/nearby.dart';
import 'package:urbanet/screens/pending.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';
import 'package:urbanet/widgets/report_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Chargement à la demande : page suivante quand on approche du bas de la liste.
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 320) {
        ref.read(listeProvider.notifier).plus();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _banniere(bool enLigne, int enAttente) {
    final texte = !enLigne
        ? 'Hors ligne${enAttente > 0 ? ' · ${pluriel(enAttente, 'envoi')} en attente' : ''}'
        : '${pluriel(enAttente, 'envoi')} en attente';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Material(
        color: const Color(0xFFFFF1DC),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PendingScreen())),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Text(texte, style: const TextStyle(color: Color(0xFF6B3A00), fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              const Text('Voir', style: TextStyle(color: Color(0xFF6B3A00), fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _pied(ListeEtat etat) {
    if (etat.chargement && etat.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [ReportSkeleton(), ReportSkeleton(), ReportSkeleton()]),
      );
    }
    if (etat.chargement) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: C.green))),
      );
    }
    if (etat.erreur != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: StateBlock('ERREUR', 'Impossible de charger la liste', 'Vérifiez votre connexion et réessayez.', 'Réessayer',
            () => ref.read(listeProvider.notifier).reessayer()),
      );
    }
    if (etat.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: StateBlock('LISTE VIDE', 'Aucun signalement', 'Soyez le premier à améliorer votre quartier.',
            'Créer un signalement', () => ouvrirCreation(context, ref)),
      );
    }
    return const SizedBox(height: 8);
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(listeProvider);
    final filtre = ref.watch(filtreTypeProvider);
    final types = ref.watch(typesProvider).valueOrNull ?? const <TypeSignalement>[];
    final enLigne = ref.watch(enLigneProvider).valueOrNull ?? true;
    final enAttente = ref.watch(enAttenteProvider).valueOrNull?.length ?? 0;

    final entete = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Row(children: [
          const AppLogo(36),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppConst.appName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.1)),
              Text('Commune de ${AppConst.commune}', style: TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
          RoundIconButton(Icons.notifications_none,
              () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NearbyScreen())), 'Alertes près de moi'),
        ]),
      ),
      if (!enLigne || enAttente > 0) _banniere(enLigne, enAttente),
      SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoicePill('Tous', filtre == null, () => ref.read(filtreTypeProvider.notifier).state = null),
            ),
            for (final t in types)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoicePill(t.libelle, filtre == t.code, () => ref.read(filtreTypeProvider.notifier).state = t.code),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
    ];

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: C.green,
        onRefresh: () async {
          ref.invalidate(typesProvider);
          ref.invalidate(enAttenteProvider);
          await ref.read(listeProvider.notifier).rafraichir();
        },
        child: ListView.builder(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: entete.length + etat.items.length + 1,
          itemBuilder: (context, i) {
            if (i < entete.length) return entete[i];
            final j = i - entete.length;
            if (j < etat.items.length) {
              final r = etat.items[j];
              return ReportCard(r, onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(r))));
            }
            return _pied(etat);
          },
        ),
      ),
    );
  }
}
