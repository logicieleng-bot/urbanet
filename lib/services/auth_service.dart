import 'package:supabase_flutter/supabase_flutter.dart';

import '../erreurs.dart';
import '../models/profil.dart';
import 'local_db_service.dart';
import 'supabase_client.dart';

class AuthService {
  User? get utilisateur => supabase.auth.currentUser;

  bool get estConnecte => utilisateur != null;

  Stream<AuthState> get changements => supabase.auth.onAuthStateChange;

  Future<void> inscrire({required String email, required String motDePasse, required String nom}) async {
    try {
      await supabase.auth.signUp(email: email, password: motDePasse, data: {'nom': nom});
    } on AuthException catch (e) {
      throw ErreurMetier(e.message);
    }
  }

  Future<void> connecter({required String email, required String motDePasse}) async {
    try {
      await supabase.auth.signInWithPassword(email: email, password: motDePasse);
    } on AuthException catch (e) {
      throw ErreurMetier(e.message);
    }
  }

  Future<void> deconnecter() async {
    await supabase.auth.signOut();
    await LocalDbService.instance.toutEffacer();
  }

  Future<Profil?> profil() async {
    final id = utilisateur?.id;
    if (id == null) return null;
    final ligne = await supabase.from('profiles').select().eq('id', id).maybeSingle();
    return ligne == null ? null : Profil.fromJson(ligne);
  }

  Future<void> changerLocalite(String localite) async {
    final id = utilisateur?.id;
    if (id == null) throw ErreurMetier('Connexion requise');
    await supabase.from('profiles').update({'localite': localite}).eq('id', id);
  }
}
