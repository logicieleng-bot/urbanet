import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/detail.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';
import 'package:urbanet/widgets/osm.dart';

/// Alertes près de moi (rayon de 2 km) : signalements récents + nouvelles alertes en direct.
class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  static const _rayon = 2000.0;

  StreamSubscription<Signalement>? _abo;
  Position? _pos;
  String? _probleme;
  bool _chargement = true;
  final List<Signalement> _alertes = [];
  Signalement? _nouvelle;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _abo?.cancel();
    super.dispose();
  }

  double _distance(Signalement s) {
    final p = _pos!;
    return ref.read(localisationServiceProvider).distance(p.latitude, p.longitude, s.latitude, s.longitude);
  }

  Future<void> _init() async {
    setState(() {
      _chargement = true;
      _probleme = null;
    });
    final loc = ref.read(localisationServiceProvider);
    final probleme = await loc.problemeAutorisation();
    if (probleme != null) {
      if (mounted) setState(() {
        _probleme = probleme;
        _chargement = false;
      });
      return;
    }
    final p = await loc.positionActuelle();
    if (!mounted) return;
    if (p == null) {
      setState(() {
        _probleme = 'Position indisponible';
        _chargement = false;
      });
      return;
    }
    _pos = p;
    try {
      final tous = await ref.read(signalementServiceProvider).pourCarte();
      _alertes
        ..clear()
        ..addAll(tous.where((s) => _distance(s) <= _rayon).take(20));
    } catch (_) {}
    if (!mounted) return;
    _abo?.cancel();
    _abo = ref
        .read(proximiteServiceProvider)
        .ecouter(latitude: p.latitude, longitude: p.longitude, rayonMetres: _rayon)
        .listen((s) {
      if (!mounted) return;
      setState(() {
        _alertes.insert(0, s);
        _nouvelle = s;
      });
    });
    setState(() => _chargement = false);
  }

  void _ouvrir(Signalement s) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(s)));

  Widget _alerte(Signalement s) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _ouvrir(s),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            CircleAvatar(radius: 5, backgroundColor: couleurUrgence(s.urgence)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.titre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text('${formatDistance(_distance(s))} · ${tempsRelatif(s.createdAt)}',
                    style: const TextStyle(fontSize: 13, color: C.muted)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final nouvelle = _nouvelle;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
          const ScreenBar('Près de moi'),
          if (_chargement)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: C.green)))
          else if (_probleme != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StateBlock('PERMISSION REFUSÉE', 'Localisation indisponible', _probleme!, 'Ouvrir les réglages',
                  () => ref.read(localisationServiceProvider).ouvrirReglages()),
            )
          else ...[
            if (nouvelle != null)
              Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                decoration: BoxDecoration(color: C.darkRed, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('NOUVELLE ALERTE · ${formatDistance(_distance(nouvelle)).toUpperCase()}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6)),
                      const SizedBox(height: 2),
                      Text(nouvelle.titre, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => _ouvrir(nouvelle),
                    child: const Text('Voir'),
                  ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Dernières alertes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Pill('Rayon 2 km', Color(0xFFE3F3EA), Color(0xFF0B5A32)),
                  ]),
                ),
                if (_alertes.isEmpty) const Align(alignment: Alignment.centerLeft, child: Text('Aucune alerte à proximité.', style: TextStyle(color: C.muted))),
                for (final s in _alertes) _alerte(s),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}
