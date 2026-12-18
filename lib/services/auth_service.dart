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

  /// Confirmation d'inscription : vérifie le code reçu par e-mail (ouvre la session).
  Future<void> verifierEmail({required String email, required String code}) async {
    try {
      await supabase.auth.verifyOTP(type: OtpType.signup, email: email, token: code);
    } on AuthException catch (e) {
      throw ErreurMetier(e.message);
    }
  }

  Future<void> renvoyerCodeInscription(String email) async {
    try {
      await supabase.auth.resend(type: OtpType.signup, email: email);
    } on AuthException catch (e) {
      throw ErreurMetier(e.message);
    }
  }

  /// Étape 1 du mot de passe oublié : envoie un code par e-mail.
  Future<void> envoyerCodeReinitialisation(String email) async {
    try {
      await supabase.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw ErreurMetier(e.message);
    }
  }

  /// Étape 2 : vérifie le code reçu (ouvre une session de récupération) puis change le mot de passe.
  Future<void> reinitialiserMotDePasse({required String email, required String code, required String nouveauMotDePasse}) async {
    try {
      await supabase.auth.verifyOTP(type: OtpType.recovery, email: email, token: code);
      await supabase.auth.updateUser(UserAttributes(password: nouveauMotDePasse));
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
