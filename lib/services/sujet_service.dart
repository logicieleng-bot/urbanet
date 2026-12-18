import '../erreurs.dart';
import '../models/signalement.dart';
import 'supabase_client.dart';

class SujetService {
  String get _moi {
    final id = supabase.auth.currentUser?.id;
    if (id == null) throw ErreurMetier('Connectez-vous pour suivre des sujets');
    return id;
  }

  Future<List<String>> mesSujets() async {
    final lignes = await supabase.from('sujets_suivis').select('type').eq('user_id', _moi);
    return lignes.map((l) => l['type'] as String).toList();
  }

  Future<void> suivre(String type) async {
    await supabase.from('sujets_suivis').upsert({'user_id': _moi, 'type': type});
  }

  Future<void> nePlusSuivre(String type) async {
    await supabase.from('sujets_suivis').delete().eq('user_id', _moi).eq('type', type);
  }

  Future<List<Signalement>> nouveauxDepuis(DateTime depuis) async {
    final sujets = await mesSujets();
    if (sujets.isEmpty) return [];
    final lignes = await supabase
        .from('signalements_details')
        .select()
        .inFilter('type', sujets)
        .gt('created_at', depuis.toUtc().toIso8601String())
        .order('created_at', ascending: false);
    return lignes.map(Signalement.fromJson).toList();
  }
}
