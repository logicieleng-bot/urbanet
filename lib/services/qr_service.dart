import '../erreurs.dart';
import 'auth_service.dart';
import 'supabase_client.dart';

class QrService {
  static const objetsDeVisite = ['Collecte', 'Contrôle', 'Maintenance'];

  Future<String> genererCode() async {
    final profil = await AuthService().profil();
    if (profil == null || !profil.estCommercial) {
      throw ErreurMetier('Réservé aux comptes commerciaux');
    }
    final ligne = await supabase.from('codes_qr').insert({}).select().single();
    return ligne['id'] as String;
  }

  Future<void> enregistrerVisite({
    required String codeId,
    required String objet,
    required Map<String, dynamic> informations,
  }) async {
    final profil = await AuthService().profil();
    if (profil == null || !profil.estAgent) {
      throw ErreurMetier('Réservé aux agents');
    }
    if (!objetsDeVisite.contains(objet)) {
      throw ErreurMetier('Objet de visite inconnu');
    }
    final maintenant = DateTime.now().toUtc().toIso8601String();
    final codes = await supabase
        .from('codes_qr')
        .update({'utilise': true})
        .eq('id', codeId)
        .eq('utilise', false)
        .gt('expire_le', maintenant)
        .select();
    if (codes.isEmpty) {
      throw ErreurMetier('Code invalide, expiré ou déjà utilisé');
    }
    await supabase.from('visites').insert({
      'code_qr_id': codeId,
      'objet': objet,
      'informations': informations,
    });
  }
}
