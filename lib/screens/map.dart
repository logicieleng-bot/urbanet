import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:latlong2/latlong.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/models/type_signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/detail.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';
import 'package:urbanet/widgets/osm.dart';

/// Carte OpenStreetMap (flutter_map) : signalements du backend sous forme de marqueurs.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _carte = MapController();
  final _recherche = TextEditingController();
  String? _selection; // id du signalement sélectionné
  String? _filtre; // code de type
  Position? _moi;

  @override
  void dispose() {
    _recherche.dispose();
    _carte.dispose();
    super.dispose();
  }

  Future<void> _maPosition() async {
    final loc = ref.read(localisationServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final probleme = await loc.problemeAutorisation();
    if (probleme != null) {
      messenger.showSnackBar(SnackBar(
        content: Text(probleme),
        action: SnackBarAction(label: 'Réglages', onPressed: loc.ouvrirReglages),
      ));
      return;
    }
    final p = await loc.positionActuelle();
    if (p == null || !mounted) return;
    setState(() => _moi = p);
    _carte.move(LatLng(p.latitude, p.longitude), 16);
  }

  List<Signalement> _filtrer(List<Signalement> tous) {
    final q = _recherche.text.trim().toLowerCase();
    return tous.where((s) {
      if (_filtre != null && s.type != _filtre) return false;
      if (q.isNotEmpty && !s.titre.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  Widget _barreHaute(List<TypeSignalement> types) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [
                    BoxShadow(color: Color(0x1F0E1726), blurRadius: 16, offset: Offset(0, 4)),
                  ]),
                  child: Row(children: [
                    const Icon(Icons.search, color: C.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _recherche,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Rechercher à ${AppConst.commune}',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              RoundIconButton(Icons.refresh, () => ref.invalidate(carteProvider), 'Actualiser', shadow: true),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoicePill('Tous', _filtre == null, () => setState(() => _filtre = null)),
                ),
                for (final t in types)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoicePill(t.libelle, _filtre == t.code, () => setState(() => _filtre = t.code)),
                  ),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final donnees = ref.watch(carteProvider);
    final types = ref.watch(typesProvider).valueOrNull ?? const <TypeSignalement>[];
    final profil = ref.watch(profilProvider).valueOrNull;

    return donnees.when(
      loading: () => const Center(child: CircularProgressIndicator(color: C.green)),
      error: (e, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: StateBlock('ERREUR', 'Impossible de charger la carte', 'Vérifiez votre connexion et réessayez.', 'Réessayer',
              () => ref.invalidate(carteProvider)),
        ),
      ),
      data: (tous) {
        final liste = _filtrer(tous);
        Signalement? sel;
        for (final s in liste) {
          if (s.id == _selection) sel = s;
        }
        sel ??= liste.isEmpty ? null : liste.first;
        final selection = sel;
        final moi = _moi;

        return Stack(children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _carte,
              options: MapOptions(
                initialCenter: selection == null ? centreNgaoundere : LatLng(selection.latitude, selection.longitude),
                initialZoom: 14,
              ),
              children: [
                tuilesOsm(),
                MarkerLayer(markers: [
                  for (final s in liste)
                    pastille(
                      LatLng(s.latitude, s.longitude),
                      couleurUrgence(s.urgence),
                      taille: s.id == selection?.id ? 48 : 36,
                      onTap: () => setState(() => _selection = s.id),
                    ),
                  if (moi != null)
                    Marker(
                      point: LatLng(moi.latitude, moi.longitude),
                      width: 22,
                      height: 22,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1740B0),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                ]),
                attributionOsm(),
              ],
            ),
          ),
          _barreHaute(types),
          Positioned(
            right: 20,
            bottom: selection == null ? 40 : 140,
            child: FloatingActionButton.small(
              heroTag: 'loc',
              onPressed: _maPosition,
              backgroundColor: Colors.white,
              foregroundColor: C.green,
              tooltip: 'Ma position',
              child: const Icon(Icons.my_location),
            ),
          ),
          if (selection != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: _carteSelection(selection, moi, profil?.estAgent ?? false),
            ),
        ]);
      },
    );
  }

  Widget _carteSelection(Signalement r, Position? moi, bool agent) {
    final distance = moi == null ? null : ref.read(localisationServiceProvider).distance(moi.latitude, moi.longitude, r.latitude, r.longitude);
    return Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(r, agent: agent))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            SizedBox(width: 76, height: 76, child: PhotoSlot(height: 76, url: r.photoUrl, radius: const BorderRadius.all(Radius.circular(14)))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                UrgencePill(r.urgence),
                const SizedBox(height: 6),
                Text(r.titre, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3)),
                Text(
                  '${r.serviceNom ?? ref.watch(typeLibelleProvider(r.type))}${distance == null ? '' : ' · à ${formatDistance(distance)}'}',
                  style: const TextStyle(fontSize: 13, color: C.muted),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
