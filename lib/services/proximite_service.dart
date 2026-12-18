import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/signalement.dart';
import 'localisation_service.dart';
import 'supabase_client.dart';

class ProximiteService {
  Stream<Signalement> ecouter({
    required double latitude,
    required double longitude,
    double rayonMetres = 2000,
  }) {
    final controleur = StreamController<Signalement>();
    final localisation = LocalisationService();

    final canal = supabase
        .channel('signalements_proches')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'signalements',
          callback: (payload) {
            final s = Signalement.fromJson(payload.newRecord);
            final moi = supabase.auth.currentUser?.id;
            final distance = localisation.distance(latitude, longitude, s.latitude, s.longitude);
            if (s.userId != moi && distance <= rayonMetres) {
              controleur.add(s);
            }
          },
        )
        .subscribe();

    controleur.onCancel = () => supabase.removeChannel(canal);
    return controleur.stream;
  }
}
