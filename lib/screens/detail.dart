import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/statuts.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/services/reaction_service.dart';
import 'package:urbanet/widgets/common.dart';
import 'package:urbanet/widgets/osm.dart';

/// Détail d'un signalement. [agent] = true affiche les actions de l'agent de mairie.
class DetailScreen extends ConsumerStatefulWidget {
  final Signalement r;
  final bool agent;
  const DetailScreen(this.r, {this.agent = false, super.key});

  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  // Réactions de l'utilisateur : « aime » et « naime_pas » s'excluent, « insiste » est indépendant.
  Set<String> mes = {};
  late int aime, naimePas, insiste;

  @override
  void initState() {
    super.initState();
    aime = widget.r.nbAime;
    naimePas = widget.r.nbNaimePas;
    insiste = widget.r.nbInsiste;
    _chargerMaReaction();
  }

  Future<void> _chargerMaReaction() async {
    if (!ref.read(estConnecteProvider)) return;
    try {
      final v = await ref.read(reactionServiceProvider).mesReactions(widget.r.id);
      if (mounted) setState(() => mes = v);
    } catch (_) {}
  }

  void _ajuster(String type, int delta) {
    switch (type) {
      case ReactionService.aime:
        aime += delta;
      case ReactionService.naimePas:
        naimePas += delta;
      case ReactionService.insiste:
        insiste += delta;
    }
  }

  Future<void> _voter(String type) async {
    if (!ref.read(estConnecteProvider)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connectez-vous pour réagir.')));
      return;
    }
    final service = ref.read(reactionServiceProvider);
    try {
      if (mes.contains(type)) {
        await service.retirer(widget.r.id, type);
        setState(() {
          _ajuster(type, -1);
          mes = {...mes}..remove(type);
        });
      } else {
        await service.reagir(widget.r.id, type);
        final contraire = ReactionService.oppose(type);
        setState(() {
          if (contraire != null && mes.contains(contraire)) _ajuster(contraire, -1);
          _ajuster(type, 1);
          mes = {...mes}
            ..remove(contraire)
            ..add(type);
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  Future<void> _supprimer() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ce signalement ?'),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(signalementServiceProvider).supprimer(widget.r.id);
      ref.invalidate(carteProvider);
      ref.read(listeProvider.notifier).rafraichir();
      nav.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Signalement supprimé')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  Widget _react(String type, IconData icon, String text, {int flex = 1, Color couleur = C.green}) {
    final on = mes.contains(type);
    final label = Text(text, style: const TextStyle(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis);
    return Expanded(
      flex: flex,
      child: SizedBox(
        height: 56,
        child: on
            ? FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: couleur, foregroundColor: Colors.white),
                onPressed: () => _voter(type),
                icon: Icon(icon, size: 20),
                label: label,
              )
            : OutlinedButton.icon(
                onPressed: () => _voter(type),
                icon: Icon(icon, size: 20),
                label: label,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final libelle = ref.watch(typeLibelleProvider(r.type));
    final estAuteur = ref.watch(utilisateurIdProvider) == r.userId;
    const hauteurPhoto = 300.0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(fit: StackFit.expand, children: [
        // Photo en haut, fixe.
        Positioned(top: 0, left: 0, right: 0, height: hauteurPhoto, child: PhotoSlot(height: hauteurPhoto, url: r.photoUrl, integrale: true)),
        // Feuille blanche : occupe tout l'espace restant (Expanded), contenu défilant + barre de réactions en bas.
        Positioned.fill(
          top: hauteurPhoto - 24,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: ColoredBox(
              color: Colors.white,
              child: Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [UrgencePill(r.urgence), const SizedBox(width: 8), StatusPill(r.statut)]),
                      const SizedBox(height: 12),
                      Text(r.titre, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.25)),
                      const SizedBox(height: 6),
                      Text(
                        '$libelle${r.serviceNom == null ? '' : ' · Service concerné : ${r.serviceNom}'} · ${tempsRelatif(r.createdAt)}',
                        style: const TextStyle(fontSize: 13, color: C.muted),
                      ),
                      if (r.description != null && r.description!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(r.description!, style: const TextStyle(fontSize: 15, height: 1.5, color: Color(0xFF364055))),
                      ],
                      if (r.audioUrl != null) ...[
                        const SizedBox(height: 16),
                        VoicePlayer(url: r.audioUrl!),
                      ],
                      const SizedBox(height: 16),
                      if (widget.agent)
                        _AgentActions(r)
                      else
                        MiniCarte(latitude: r.latitude, longitude: r.longitude, couleur: couleurUrgence(r.urgence)),
                    ]),
                  ),
                ),
                if (!widget.agent)
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: C.line)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Row(children: [
                          _react(ReactionService.aime, Icons.thumb_up_outlined, '$aime'),
                          const SizedBox(width: 10),
                          _react(ReactionService.naimePas, Icons.thumb_down_outlined, '$naimePas', couleur: C.red),
                          const SizedBox(width: 10),
                          _react(ReactionService.insiste, Icons.arrow_upward, 'J’insiste · $insiste', flex: 2),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        // Boutons retour / menu, par-dessus la photo.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              RoundIconButton(Icons.arrow_back, () => Navigator.pop(context), 'Retour', shadow: true),
              if (estAuteur)
                PopupMenuButton<String>(
                  tooltip: 'Plus d’actions',
                  onSelected: (_) => _supprimer(),
                  itemBuilder: (_) => const [PopupMenuItem(value: 'del', child: Text('Supprimer mon signalement'))],
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [
                      BoxShadow(color: Color(0x260E1726), blurRadius: 12, offset: Offset(0, 4)),
                    ]),
                    child: const Icon(Icons.more_horiz, color: C.ink),
                  ),
                ),
            ]),
          ),
          ),
        ),
      ]),
    );
  }
}

/// Actions de l'agent : statut, urgence, création d'une mission.
class _AgentActions extends ConsumerStatefulWidget {
  final Signalement r;
  const _AgentActions(this.r);

  @override
  ConsumerState<_AgentActions> createState() => _AgentActionsState();
}

class _AgentActionsState extends ConsumerState<_AgentActions> {
  late StatutVue statut = Statuts.lire(widget.r.statut);
  late int urgence = widget.r.urgence;
  bool _mission = false;

  void _msg(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _changerStatut(StatutVue s) async {
    final ancien = statut;
    setState(() => statut = s);
    try {
      await ref.read(signalementServiceProvider).changerStatut(widget.r.id, Statuts.ecrireSignalement(s));
      ref.read(listeProvider.notifier).rafraichir();
    } catch (e) {
      if (mounted) setState(() => statut = ancien);
      _msg(messageErreur(e));
    }
  }

  Future<void> _changerUrgence(int n) async {
    final ancien = urgence;
    setState(() => urgence = n);
    try {
      await ref.read(signalementServiceProvider).changerUrgence(widget.r.id, n);
      ref.read(listeProvider.notifier).rafraichir();
    } catch (e) {
      if (mounted) setState(() => urgence = ancien);
      _msg(messageErreur(e));
    }
  }

  Future<void> _creerMission() async {
    setState(() => _mission = true);
    try {
      await ref.read(missionServiceProvider).creer(widget.r.id);
      ref.invalidate(missionsProvider);
      _msg('Mission créée');
    } catch (e) {
      _msg(messageErreur(e));
    } finally {
      if (mounted) setState(() => _mission = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const noms = ['Nouveau', 'En cours', 'Résolu'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Statut'),
      Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
              child: ChoicePill(noms[i], statut.index == i, () => _changerStatut(StatutVue.values[i]), expand: true, selectedBg: C.green),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      const SectionLabel('Urgence'),
      Row(children: [
        for (var n = 1; n <= 3; n++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: n < 3 ? 8 : 0),
              child: ChoicePill('$n', urgence == n, () => _changerUrgence(n),
                  expand: true, selectedBg: n == 3 ? const Color(0xFFA11B12) : C.green),
            ),
          ),
      ]),
      const SizedBox(height: 16),
      FilledButton(onPressed: _mission ? null : _creerMission, child: const Text('Créer une mission')),
    ]);
  }
}
