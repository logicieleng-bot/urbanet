import 'dart:async';

import 'connexion_service.dart';
import 'local_db_service.dart';
import 'signalement_service.dart';
import 'supabase_client.dart';

class SyncService {
  StreamSubscription<bool>? _abonnement;
  bool _enCours = false;

  void demarrer() {
    _abonnement?.cancel();
    _abonnement = ConnexionService().changements.listen((enLigne) {
      if (enLigne) _essayerPlusieursFois();
    });
    _essayerPlusieursFois();
  }

  void arreter() => _abonnement?.cancel();

  Future<void> _essayerPlusieursFois() async {
    for (var i = 0; i < 4; i++) {
      await Future.delayed(Duration(seconds: i == 0 ? 2 : 5));
      await envoyerEnAttente();
      if (await nombreEnAttente() == 0) return;
    }
  }

  Future<int> envoyerEnAttente() async {
    if (_enCours || supabase.auth.currentUser == null) return 0;
    _enCours = true;
    var envoyes = 0;
    try {
      final local = LocalDbService.instance;
      final service = SignalementService();
      for (final envoi in await local.lireEnAttente()) {
        try {
          await service.envoyer(envoi.signalement);
          await local.supprimerEnAttente(envoi.id);
          envoyes++;
        } catch (_) {
          break;
        }
      }
    } finally {
      _enCours = false;
    }
    return envoyes;
  }

  Future<int> nombreEnAttente() async {
    final liste = await LocalDbService.instance.lireEnAttente();
    return liste.length;
  }
}