import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/nouveau_signalement.dart';
import '../models/signalement.dart';
import '../models/type_signalement.dart';

class LocalDbService {
  LocalDbService._();
  static final instance = LocalDbService._();

  Database? _base;

  Future<Database> get base async => _base ??= await _ouvrir();

  Future<Database> _ouvrir() async {
    final chemin = join(await getDatabasesPath(), 'signalement.db');
    return openDatabase(
      chemin,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE signalement (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            type TEXT,
            titre TEXT,
            description TEXT,
            photo_url TEXT,
            audio_url TEXT,
            latitude REAL,
            longitude REAL,
            statut TEXT,
            urgence INTEGER,
            service_id INTEGER,
            service_nom TEXT,
            en_deplacement INTEGER,
            alerte_secousse INTEGER,
            nb_aime INTEGER,
            nb_naime_pas INTEGER,
            nb_insiste INTEGER,
            created_at TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_signalement_type ON signalement(type)');
        await db.execute('CREATE INDEX idx_signalement_date ON signalement(created_at)');
        await db.execute('''
          CREATE TABLE envoi_en_attente (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            donnees TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await _creerTableTypes(db);
      },
      onUpgrade: (db, ancienne, nouvelle) async {
        if (ancienne < 2) await _creerTableTypes(db);
      },
    );
  }

  Future<void> _creerTableTypes(Database db) async {
    await db.execute('''
      CREATE TABLE type_signalement (
        code TEXT PRIMARY KEY,
        libelle TEXT NOT NULL,
        service_id INTEGER
      )
    ''');
  }

  Future<void> enregistrerTypes(List<TypeSignalement> types) async {
    final db = await base;
    final lot = db.batch();
    for (final t in types) {
      lot.insert(
        'type_signalement',
        {'code': t.code, 'libelle': t.libelle, 'service_id': t.serviceId},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await lot.commit(noResult: true);
  }

  Future<List<TypeSignalement>> lireTypes() async {
    final db = await base;
    final lignes = await db.query('type_signalement', orderBy: 'libelle ASC');
    return lignes.map(TypeSignalement.fromJson).toList();
  }

  Future<void> enregistrer(List<Signalement> liste) async {
    final db = await base;
    final lot = db.batch();
    for (final s in liste) {
      lot.insert('signalement', s.versLocal(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await lot.commit(noResult: true);
  }

  Future<List<Signalement>> lire({String? type, String? statut, int limite = 10, int decalage = 0}) async {
    final db = await base;
    final conditions = <String>[];
    final valeurs = <Object>[];
    if (type != null) {
      conditions.add('type = ?');
      valeurs.add(type);
    }
    if (statut != null) {
      conditions.add('statut = ?');
      valeurs.add(statut);
    }
    final lignes = await db.query(
      'signalement',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: valeurs.isEmpty ? null : valeurs,
      orderBy: 'created_at DESC',
      limit: limite,
      offset: decalage,
    );
    return lignes.map(Signalement.fromJson).toList();
  }

  Future<void> supprimer(String id) async {
    final db = await base;
    await db.delete('signalement', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> ajouterEnAttente(NouveauSignalement s) async {
    final db = await base;
    await db.insert('envoi_en_attente', {
      'donnees': jsonEncode(s.toJson()),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<EnvoiEnAttente>> lireEnAttente() async {
    final db = await base;
    final lignes = await db.query('envoi_en_attente', orderBy: 'id ASC');
    return lignes
        .map((l) => EnvoiEnAttente(
              id: l['id'] as int,
              signalement: NouveauSignalement.fromJson(
                jsonDecode(l['donnees'] as String) as Map<String, dynamic>,
              ),
            ))
        .toList();
  }

  Future<void> supprimerEnAttente(int id) async {
    final db = await base;
    await db.delete('envoi_en_attente', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toutEffacer() async {
    final db = await base;
    await db.delete('signalement');
    await db.delete('envoi_en_attente');
  }
}
