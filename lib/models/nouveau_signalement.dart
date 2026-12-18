class NouveauSignalement {
  final String type;
  final String titre;
  final String? description;
  final double latitude;
  final double longitude;
  final String? photoPath;
  final String? audioPath;
  final int urgence;
  final bool enDeplacement;
  final bool alerteSecousse;

  const NouveauSignalement({
    required this.type,
    required this.titre,
    this.description,
    required this.latitude,
    required this.longitude,
    this.photoPath,
    this.audioPath,
    this.urgence = 1,
    this.enDeplacement = false,
    this.alerteSecousse = false,
  });

  Map<String, dynamic> versInsertion() => {
        'type': type,
        'titre': titre,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'urgence': urgence,
        'en_deplacement': enDeplacement,
        'alerte_secousse': alerteSecousse,
      };

  Map<String, dynamic> toJson() => {
        ...versInsertion(),
        'photo_path': photoPath,
        'audio_path': audioPath,
      };

  factory NouveauSignalement.fromJson(Map<String, dynamic> j) => NouveauSignalement(
        type: j['type'] as String,
        titre: j['titre'] as String,
        description: j['description'] as String?,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        photoPath: j['photo_path'] as String?,
        audioPath: j['audio_path'] as String?,
        urgence: (j['urgence'] as num).toInt(),
        enDeplacement: j['en_deplacement'] as bool,
        alerteSecousse: j['alerte_secousse'] as bool,
      );
}

class EnvoiEnAttente {
  final int id;
  final NouveauSignalement signalement;

  const EnvoiEnAttente({required this.id, required this.signalement});
}
