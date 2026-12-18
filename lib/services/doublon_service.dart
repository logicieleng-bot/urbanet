import '../models/signalement.dart';
import 'reaction_service.dart';
import 'supabase_client.dart';

class DoublonService {
  Future<List<Signalement>> chercher({
    required String type,
    required double latitude,
    required double longitude,
    double rayonMetres = 100,
  }) async {
    final reponse = await supabase.rpc('signalements_proches', params: {
      'lat': latitude,
      'lng': longitude,
      'rayon_m': rayonMetres,
      'type_filtre': type,
    });
    return (reponse as List)
        .map((l) => Signalement.fromJson(l as Map<String, dynamic>))
        .toList();
  }

  Future<void> confirmerExistant(String signalementId) {
    return ReactionService().reagir(signalementId, ReactionService.insiste);
  }
}
