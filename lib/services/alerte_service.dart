import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

import '../erreurs.dart';
import '../models/nouveau_signalement.dart';
import 'localisation_service.dart';
import 'signalement_service.dart';

class AlerteService {
  static const _forceMinimale = 20.0;

  StreamSubscription<UserAccelerometerEvent>? _abonnement;
  DateTime _derniere = DateTime.fromMillisecondsSinceEpoch(0);

  void demarrer(void Function() surSecousse) {
    _abonnement?.cancel();
    _abonnement = userAccelerometerEventStream().listen((e) {
      final force = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final maintenant = DateTime.now();
      if (force > _forceMinimale && maintenant.difference(_derniere).inSeconds > 10) {
        _derniere = maintenant;
        surSecousse();
      }
    });
  }

  void arreter() => _abonnement?.cancel();

  Future<bool> envoyerAlerte({String type = 'insecurite'}) async {
    final localisation = LocalisationService();
    final probleme = await localisation.problemeAutorisation();
    if (probleme != null) throw ErreurMetier(probleme);
    final position = await localisation.positionActuelle();
    if (position == null) throw ErreurMetier('Position indisponible');
    return SignalementService().creer(NouveauSignalement(
      type: type,
      titre: 'Alerte urgente',
      description: 'Alerte envoyée par secousse du téléphone',
      latitude: position.latitude,
      longitude: position.longitude,
      urgence: 3,
      alerteSecousse: true,
    ));
  }
}
