import '../erreurs.dart';
import 'supabase_client.dart';

/// Réactions d'un utilisateur sur un signalement.
///
/// Règles : « j'aime » et « je n'aime pas » s'excluent (on ne peut pas faire les deux),
/// mais « j'insiste » est indépendant : on peut aimer ET insister (ou ne pas aimer ET insister).
/// La clé primaire de la table est (signalement_id, user_id, type) : voir mise_a_jour_reactions.sql.
class ReactionService {
  static const aime = 'aime';
  static const naimePas = 'naime_pas';
  static const insiste = 'insiste';

  String get _moi {
    final id = supabase.auth.currentUser?.id;
    if (id == null) throw ErreurMetier('Connectez-vous pour réagir');
    return id;
  }

  /// Type opposé pour les réactions exclusives, null pour « insiste ».
  static String? oppose(String type) => switch (type) {
        aime => naimePas,
        naimePas => aime,
        _ => null,
      };

  Future<void> reagir(String signalementId, String type) async {
    final moi = _moi;
    final contraire = oppose(type);
    if (contraire != null) {
      await supabase
          .from('reactions')
          .delete()
          .eq('signalement_id', signalementId)
          .eq('user_id', moi)
          .eq('type', contraire);
    }
    await supabase.from('reactions').upsert(
      {'signalement_id': signalementId, 'user_id': moi, 'type': type},
      onConflict: 'signalement_id,user_id,type',
    );
  }

  Future<void> retirer(String signalementId, String type) async {
    await supabase
        .from('reactions')
        .delete()
        .eq('signalement_id', signalementId)
        .eq('user_id', _moi)
        .eq('type', type);
  }

  Future<Set<String>> mesReactions(String signalementId) async {
    final lignes = await supabase
        .from('reactions')
        .select('type')
        .eq('signalement_id', signalementId)
        .eq('user_id', _moi);
    return {for (final l in lignes) l['type'] as String};
  }
}
