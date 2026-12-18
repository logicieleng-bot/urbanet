import 'dart:async';
import 'dart:io';

import 'package:uuid/uuid.dart';

import '../erreurs.dart';
import '../models/nouveau_signalement.dart';
import '../models/signalement.dart';
import '../models/type_signalement.dart';
import 'connexion_service.dart';
import 'local_db_service.dart';
import 'supabase_client.dart';

class SignalementService {
  static const taillePage = 10;

  final _local = LocalDbService.instance;

  Future<List<TypeSignalement>> types() async {
    try {
      final lignes = await supabase.from('types_signalement').select();
      final liste = lignes.map(TypeSignalement.fromJson).toList();
      await _local.enregistrerTypes(liste);
      return liste;
    } catch (_) {
      final locaux = await _local.lireTypes();
      if (locaux.isEmpty) rethrow;
      return locaux;
    }
  }

  Future<List<Signalement>> liste({int page = 0, String? type}) async {
    try {
      var requete = supabase.from('signalements_details').select();
      if (type != null) requete = requete.eq('type', type);
      final debut = page * taillePage;
      final lignes = await requete
          .order('created_at', ascending: false)
          .range(debut, debut + taillePage - 1);
      final liste = lignes.map(Signalement.fromJson).toList();
      await _local.enregistrer(liste);
      return liste;
    } catch (_) {
      return _local.lire(type: type, limite: taillePage, decalage: page * taillePage);
    }
  }

  Future<List<Signalement>> pourCarte() async {
    try {
      final lignes = await supabase
          .from('signalements_details')
          .select()
          .order('created_at', ascending: false)
          .limit(500);
      final liste = lignes.map(Signalement.fromJson).toList();
      await _local.enregistrer(liste);
      return liste;
    } catch (_) {
      final locaux = await _local.lire(limite: 500);
      if (locaux.isEmpty) rethrow;
      return locaux;
    }
  }

  Future<bool> creer(NouveauSignalement s) async {
    if (supabase.auth.currentUser == null) {
      throw ErreurMetier('Connectez-vous pour créer un signalement');
    }
    if (!await ConnexionService().enLigne()) {
      await _local.ajouterEnAttente(s);
      return false;
    }
    try {
      await envoyer(s);
      return true;
    } catch (e) {
      if (!_erreurReseau(e)) rethrow;
      await _local.ajouterEnAttente(s);
      return false;
    }
  }

  bool _erreurReseau(Object e) {
    return e is SocketException ||
        e is TimeoutException ||
        e.toString().contains('SocketException');
  }

  Future<Signalement> envoyer(NouveauSignalement s) async {
    final photoUrl = s.photoPath == null ? null : await _televerser('photos', s.photoPath!);
    final audioUrl = s.audioPath == null ? null : await _televerser('audios', s.audioPath!);

    final ligne = await supabase
        .from('signalements')
        .insert({
          ...s.versInsertion(),
          'photo_url': photoUrl,
          'audio_url': audioUrl,
        })
        .select()
        .single();
    return Signalement.fromJson(ligne);
  }

  Future<void> changerStatut(String id, String statut) async {
    await supabase.from('signalements').update({'statut': statut}).eq('id', id);
  }

  Future<void> changerUrgence(String id, int urgence) async {
    if (urgence < 1 || urgence > 3) throw ErreurMetier('Urgence entre 1 et 3');
    await supabase.from('signalements').update({'urgence': urgence}).eq('id', id);
  }

  Future<void> supprimer(String id) async {
    await supabase.from('signalements').delete().eq('id', id);
    await _local.supprimer(id);
  }

  Future<String> _televerser(String bucket, String chemin) async {
    final extension = chemin.split('.').last;
    final nom = '${const Uuid().v4()}.$extension';
    await supabase.storage.from(bucket).upload(nom, File(chemin));
    return supabase.storage.from(bucket).getPublicUrl(nom);
  }
}
