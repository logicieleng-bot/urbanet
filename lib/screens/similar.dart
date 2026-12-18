import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/widgets/common.dart';

/// Choix de l'utilisateur face aux doublons : confirmer un signalement existant ou créer quand même.
class ChoixDoublon {
  final Signalement? existant;
  const ChoixDoublon.creer() : existant = null;
  const ChoixDoublon.confirmer(Signalement this.existant);
}

/// Affiché avant l'envoi si un signalement du même type existe à proximité.
Future<ChoixDoublon?> showSimilarSheet(BuildContext context, List<Signalement> doublons, Position position) =>
    showModalBottomSheet<ChoixDoublon>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _SimilarSheet(doublons, position),
    );

class _SimilarSheet extends StatelessWidget {
  final List<Signalement> doublons;
  final Position position;
  const _SimilarSheet(this.doublons, this.position);

  Widget _item(BuildContext c, Signalement s) {
    final distance = Geolocator.distanceBetween(position.latitude, position.longitude, s.latitude, s.longitude);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 64, height: 64, child: PhotoSlot(height: 64, url: s.photoUrl, radius: const BorderRadius.all(Radius.circular(12)))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.titre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3)),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                'À ${formatDistance(distance)} · ${tempsRelatif(s.createdAt)}${s.nbInsiste > 0 ? ' · ${pluriel(s.nbInsiste, 'confirmation')}' : ''}',
                style: const TextStyle(fontSize: 13, color: C.muted),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, ChoixDoublon.confirmer(s)),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              child: const Text('Confirmer celui-ci'),
            ),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Déjà signalé ?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Des signalements du même type existent à proximité. Confirmez-en un pour le faire remonter plus vite.',
              style: TextStyle(fontSize: 15, height: 1.45, color: Color(0xFF364055)),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [for (final s in doublons.take(3)) _item(context, s)]),
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton(onPressed: () => Navigator.pop(context, const ChoixDoublon.creer()), child: const Text('Créer quand même')),
          ]),
        ),
      );
}
