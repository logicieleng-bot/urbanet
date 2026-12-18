import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/statuts.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/mission.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/detail.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';
import 'package:urbanet/widgets/osm.dart';

/// Missions de terrain de l'agent de mairie : carte ou liste.
class MissionsScreen extends ConsumerStatefulWidget {
  const MissionsScreen({super.key});

  @override
  ConsumerState<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends ConsumerState<MissionsScreen> {
  bool showMap = true;

  static const _labels = ['À faire', 'En cours', 'Terminée'];
  static const _bg = [Color(0xFFEBEEF3), Color(0xFFE6EDFF), Color(0xFFDDF4EA)];
  static const _fg = [Color(0xFF364055), Color(0xFF1740B0), Color(0xFF0B5A32)];
  static const _couleurs = [C.muted, Color(0xFF1740B0), Color(0xFF12805C)];

  int _etat(Mission m) {
    final s = m.statut.toLowerCase();
    if (s.contains('cours')) return 1;
    if (s.contains('termin') || s.contains('resol') || s.contains('fini')) return 2;
    return 0;
  }

  /// À faire → en cours → terminée → à faire.
  Future<void> _avancer(Mission m) async {
    final suivant = StatutVue.values[(_etat(m) + 1) % 3];
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(missionServiceProvider).changerStatut(m.id, Statuts.ecrireMission(suivant));
      ref.invalidate(missionsProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final missions = ref.watch(missionsProvider);
    final localite = ref.watch(profilProvider).valueOrNull?.localite;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          ScreenBar(localite == null ? 'Missions' : 'Missions · $localite'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(children: [
              Expanded(child: ChoicePill('Carte', showMap, () => setState(() => showMap = true), expand: true, selectedBg: C.green)),
              const SizedBox(width: 8),
              Expanded(child: ChoicePill('Liste', !showMap, () => setState(() => showMap = false), expand: true, selectedBg: C.green)),
            ]),
          ),
          Expanded(
            child: missions.when(
              loading: () => const Center(child: CircularProgressIndicator(color: C.green)),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: StateBlock('ERREUR', 'Missions indisponibles', messageErreur(e), 'Réessayer', () => ref.invalidate(missionsProvider)),
              ),
              data: (liste) {
                final avecPosition = liste.where((m) => m.signalement != null).toList();
                return Column(children: [
                  if (showMap)
                    SizedBox(
                      height: 260,
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: avecPosition.isEmpty
                              ? centreNgaoundere
                              : LatLng(avecPosition.first.signalement!.latitude, avecPosition.first.signalement!.longitude),
                          initialZoom: 14,
                        ),
                        children: [
                          tuilesOsm(),
                          MarkerLayer(markers: [
                            for (final m in avecPosition)
                              pastille(LatLng(m.signalement!.latitude, m.signalement!.longitude), _couleurs[_etat(m)]),
                          ]),
                          attributionOsm(),
                        ],
                      ),
                    ),
                  Expanded(
                    child: liste.isEmpty
                        ? const Center(child: Text('Aucune mission pour le moment.', style: TextStyle(color: C.muted)))
                        : ListView(padding: const EdgeInsets.all(20), children: [
                            for (final m in liste)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                                child: ListTile(
                                  onTap: m.signalement == null
                                      ? null
                                      : () => Navigator.push(
                                          context, MaterialPageRoute<void>(builder: (_) => DetailScreen(m.signalement!, agent: true))),
                                  title: Text(m.signalement?.titre ?? 'Mission',
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  subtitle: Text('${m.signalement?.serviceNom ?? m.localite ?? ''} · ${tempsRelatif(m.createdAt)}'),
                                  // Toucher le statut le fait avancer : à faire → en cours → terminée.
                                  trailing: GestureDetector(
                                    onTap: () => _avancer(m),
                                    child: Pill(_labels[_etat(m)], _bg[_etat(m)], _fg[_etat(m)]),
                                  ),
                                ),
                              ),
                          ]),
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}
