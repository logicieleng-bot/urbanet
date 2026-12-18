import '../erreurs.dart';
import 'supabase_client.dart';

class ReactionService {
  static const aime = 'aime';
  static const naimePas = 'naime_pas';
  static const insiste = 'insiste';

  String get _moi {
    final id = supabase.auth.currentUser?.id;
    if (id == null) throw ErreurMetier('Connectez-vous pour réagir');
    return id;
  }

  Future<void> reagir(String signalementId, String type) async {
    await supabase.from('reactions').upsert({
      'signalement_id': signalementId,
      'user_id': _moi,
      'type': type,
    });
  }

  Future<void> retirer(String signalementId) async {
    await supabase
        .from('reactions')
        .delete()
        .eq('signalement_id', signalementId)
        .eq('user_id', _moi);
  }

  Future<String?> maReaction(String signalementId) async {
    final ligne = await supabase
        .from('reactions')
        .select('type')
        .eq('signalement_id', signalementId)
        .eq('user_id', _moi)
        .maybeSingle();
    return ligne?['type'] as String?;
  }
}
