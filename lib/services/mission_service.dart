import '../erreurs.dart';
import '../models/mission.dart';
import 'auth_service.dart';
import 'supabase_client.dart';

class MissionService {
  Future<List<Mission>> mesMissions() async {
    final profil = await AuthService().profil();
    if (profil == null || !profil.estAgent) {
      throw ErreurMetier('Réservé aux agents de mairie');
    }
    var requete = supabase.from('missions').select('*, signalements(*)');
    if (profil.localite != null) requete = requete.eq('localite', profil.localite!);
    final lignes = await requete.order('created_at', ascending: false);
    return lignes.map(Mission.fromJson).toList();
  }

  Future<void> creer(String signalementId) async {
    final profil = await AuthService().profil();
    if (profil == null || !profil.estAgent) {
      throw ErreurMetier('Réservé aux agents de mairie');
    }
    await supabase.from('missions').insert({
      'signalement_id': signalementId,
      'agent_id': profil.id,
      'localite': profil.localite,
    });
  }

  Future<void> changerStatut(String missionId, String statut) async {
    await supabase.from('missions').update({'statut': statut}).eq('id', missionId);
  }
}
