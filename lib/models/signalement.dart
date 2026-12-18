class Signalement {
  final String id;
  final String userId;
  final String type;
  final String titre;
  final String? description;
  final String? photoUrl;
  final String? audioUrl;
  final double latitude;
  final double longitude;
  final String statut;
  final int urgence;
  final int? serviceId;
  final String? serviceNom;
  final bool enDeplacement;
  final bool alerteSecousse;
  final int nbAime;
  final int nbNaimePas;
  final int nbInsiste;
  final DateTime createdAt;

  const Signalement({
    required this.id,
    required this.userId,
    required this.type,
    required this.titre,
    this.description,
    this.photoUrl,
    this.audioUrl,
    required this.latitude,
    required this.longitude,
    required this.statut,
    required this.urgence,
    this.serviceId,
    this.serviceNom,
    this.enDeplacement = false,
    this.alerteSecousse = false,
    this.nbAime = 0,
    this.nbNaimePas = 0,
    this.nbInsiste = 0,
    required this.createdAt,
  });

  factory Signalement.fromJson(Map<String, dynamic> j) => Signalement(
        id: j['id'] as String,
        userId: j['user_id'] as String,
        type: j['type'] as String,
        titre: j['titre'] as String,
        description: j['description'] as String?,
        photoUrl: j['photo_url'] as String?,
        audioUrl: j['audio_url'] as String?,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        statut: j['statut'] as String,
        urgence: (j['urgence'] as num).toInt(),
        serviceId: (j['service_id'] as num?)?.toInt(),
        serviceNom: j['service_nom'] as String?,
        enDeplacement: j['en_deplacement'] == true || j['en_deplacement'] == 1,
        alerteSecousse: j['alerte_secousse'] == true || j['alerte_secousse'] == 1,
        nbAime: ((j['nb_aime'] ?? 0) as num).toInt(),
        nbNaimePas: ((j['nb_naime_pas'] ?? 0) as num).toInt(),
        nbInsiste: ((j['nb_insiste'] ?? 0) as num).toInt(),
        createdAt: DateTime.parse(j['created_at'] as String),
      );

  /// Conversion objet → JSON (booléens natifs), à l'inverse de [Signalement.fromJson].
  Map<String, dynamic> toJson() => {
        ...versLocal(),
        'en_deplacement': enDeplacement,
        'alerte_secousse': alerteSecousse,
      };

  Map<String, dynamic> versLocal() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'titre': titre,
        'description': description,
        'photo_url': photoUrl,
        'audio_url': audioUrl,
        'latitude': latitude,
        'longitude': longitude,
        'statut': statut,
        'urgence': urgence,
        'service_id': serviceId,
        'service_nom': serviceNom,
        'en_deplacement': enDeplacement ? 1 : 0,
        'alerte_secousse': alerteSecousse ? 1 : 0,
        'nb_aime': nbAime,
        'nb_naime_pas': nbNaimePas,
        'nb_insiste': nbInsiste,
        'created_at': createdAt.toIso8601String(),
      };
}
