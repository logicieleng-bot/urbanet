import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../models/mission.dart';
import '../models/nouveau_signalement.dart';
import '../models/profil.dart';
import '../models/signalement.dart';
import '../models/type_signalement.dart';
import '../services/alerte_service.dart';
import '../services/audio_service.dart';
import '../services/auth_service.dart';
import '../services/connexion_service.dart';
import '../services/doublon_service.dart';
import '../services/local_db_service.dart';
import '../services/localisation_service.dart';
import '../services/mission_service.dart';
import '../services/photo_service.dart';
import '../services/proximite_service.dart';
import '../services/qr_service.dart';
import '../services/reaction_service.dart';
import '../services/signalement_service.dart';
import '../services/sujet_service.dart';
import '../services/sync_service.dart';

// ───────────────────────── Services ─────────────────────────

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final signalementServiceProvider = Provider<SignalementService>((ref) => SignalementService());
final reactionServiceProvider = Provider<ReactionService>((ref) => ReactionService());
final doublonServiceProvider = Provider<DoublonService>((ref) => DoublonService());
final sujetServiceProvider = Provider<SujetService>((ref) => SujetService());
final missionServiceProvider = Provider<MissionService>((ref) => MissionService());
final qrServiceProvider = Provider<QrService>((ref) => QrService());
final localisationServiceProvider = Provider<LocalisationService>((ref) => LocalisationService());
final photoServiceProvider = Provider<PhotoService>((ref) => PhotoService());
final connexionServiceProvider = Provider<ConnexionService>((ref) => ConnexionService());
final proximiteServiceProvider = Provider<ProximiteService>((ref) => ProximiteService());

// Pas d'autoDispose : avec ref.read (sans écoute), un provider autoDispose est détruit
// aussitôt après la lecture, ce qui libérait l'enregistreur avant son utilisation
// (« Recorder has not yet been created or has already been disposed »).
final audioServiceProvider = Provider<AudioService>((ref) {
  final s = AudioService();
  ref.onDispose(s.liberer);
  return s;
});

final alerteServiceProvider = Provider<AlerteService>((ref) {
  final s = AlerteService();
  ref.onDispose(s.arreter);
  return s;
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final s = SyncService();
  ref.onDispose(s.arreter);
  return s;
});

// ───────────────────────── Authentification ─────────────────────────

final authEtatProvider = StreamProvider<AuthState>((ref) => ref.watch(authServiceProvider).changements);

final estConnecteProvider = Provider<bool>((ref) {
  ref.watch(authEtatProvider);
  return ref.watch(authServiceProvider).estConnecte;
});

final utilisateurIdProvider = Provider<String?>((ref) {
  ref.watch(authEtatProvider);
  return ref.watch(authServiceProvider).utilisateur?.id;
});

final profilProvider = FutureProvider<Profil?>((ref) {
  ref.watch(authEtatProvider);
  return ref.watch(authServiceProvider).profil();
});

// ───────────────────────── Réseau et synchronisation ─────────────────────────

final enLigneProvider = StreamProvider<bool>((ref) async* {
  final c = ref.watch(connexionServiceProvider);
  yield await c.enLigne();
  yield* c.changements;
});

final enAttenteProvider = FutureProvider<List<EnvoiEnAttente>>((ref) => LocalDbService.instance.lireEnAttente());

final syncEvenementsProvider = StreamProvider<int>((ref) => ref.watch(syncServiceProvider).envoisTermines);

// ───────────────────────── Types de signalement ─────────────────────────

final typesProvider = FutureProvider<List<TypeSignalement>>((ref) => ref.watch(signalementServiceProvider).types());

final typeLibelleProvider = Provider.family<String, String>((ref, code) {
  final types = ref.watch(typesProvider).valueOrNull;
  if (types == null) return code;
  for (final t in types) {
    if (t.code == code) return t.libelle;
  }
  return code;
});

// ───────────────────────── Liste paginée (B3) ─────────────────────────

final filtreTypeProvider = StateProvider<String?>((ref) => null);

class ListeEtat {
  final List<Signalement> items;
  final bool chargement;
  final bool toutCharge;
  final Object? erreur;
  final int page;

  const ListeEtat({
    this.items = const [],
    this.chargement = false,
    this.toutCharge = false,
    this.erreur,
    this.page = 0,
  });

  ListeEtat copie({
    List<Signalement>? items,
    bool? chargement,
    bool? toutCharge,
    Object? erreur,
    bool effacerErreur = false,
    int? page,
  }) =>
      ListeEtat(
        items: items ?? this.items,
        chargement: chargement ?? this.chargement,
        toutCharge: toutCharge ?? this.toutCharge,
        erreur: effacerErreur ? null : (erreur ?? this.erreur),
        page: page ?? this.page,
      );
}

class ListeNotifier extends Notifier<ListeEtat> {
  int _generation = 0;

  @override
  ListeEtat build() {
    ref.watch(filtreTypeProvider);
    _generation++;
    Future.microtask(_charger);
    return const ListeEtat(chargement: true);
  }

  Future<void> _charger({bool suite = false}) async {
    final gen = _generation;
    final type = ref.read(filtreTypeProvider);
    final page = suite ? state.page + 1 : 0;
    try {
      final lot = await ref.read(signalementServiceProvider).liste(page: page, type: type);
      if (gen != _generation) return;
      state = state.copie(
        items: suite ? [...state.items, ...lot] : lot,
        chargement: false,
        toutCharge: lot.length < SignalementService.taillePage,
        page: page,
        effacerErreur: true,
      );
    } catch (e) {
      if (gen != _generation) return;
      state = state.copie(chargement: false, erreur: e);
    }
  }

  /// Charge la page suivante (appelé quand on approche du bas de la liste).
  Future<void> plus() async {
    if (state.chargement || state.toutCharge || state.erreur != null || state.items.isEmpty) return;
    state = state.copie(chargement: true);
    await _charger(suite: true);
  }

  Future<void> rafraichir() async {
    _generation++;
    state = state.copie(chargement: true, effacerErreur: true, toutCharge: false);
    await _charger();
  }

  Future<void> reessayer() async {
    if (state.items.isEmpty) {
      await rafraichir();
    } else {
      state = state.copie(chargement: true, effacerErreur: true);
      await _charger(suite: true);
    }
  }
}

final listeProvider = NotifierProvider<ListeNotifier, ListeEtat>(ListeNotifier.new);

// ───────────────────────── Carte (B7) ─────────────────────────

final carteProvider = FutureProvider<List<Signalement>>((ref) => ref.watch(signalementServiceProvider).pourCarte());

// ───────────────────────── Sujets suivis (A3) ─────────────────────────

class SujetsNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    if (!ref.watch(estConnecteProvider)) return <String>{};
    return (await ref.read(sujetServiceProvider).mesSujets()).toSet();
  }

  Future<void> basculer(String type, bool suivre) async {
    final service = ref.read(sujetServiceProvider);
    final actuel = <String>{...?state.valueOrNull};
    if (suivre) {
      await service.suivre(type);
      actuel.add(type);
    } else {
      await service.nePlusSuivre(type);
      actuel.remove(type);
    }
    state = AsyncData(actuel);
    ref.invalidate(nouveauxSujetsProvider);
  }
}

final sujetsProvider = AsyncNotifierProvider<SujetsNotifier, Set<String>>(SujetsNotifier.new);

final nouveauxSujetsProvider = FutureProvider<List<Signalement>>((ref) async {
  final sujets = await ref.watch(sujetsProvider.future);
  if (sujets.isEmpty) return <Signalement>[];
  return ref.read(sujetServiceProvider).nouveauxDepuis(DateTime.now().subtract(const Duration(days: 7)));
});

// ───────────────────────── Missions (A7) ─────────────────────────

final missionsProvider = FutureProvider<List<Mission>>((ref) {
  ref.watch(estConnecteProvider);
  return ref.watch(missionServiceProvider).mesMissions();
});

// ───────────────────────── Réglages ─────────────────────────

/// Alerte par secousse activée (A9).
final secousseProvider = StateProvider<bool>((ref) => true);
