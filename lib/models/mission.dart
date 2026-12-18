import 'signalement.dart';

class Mission {
  final String id;
  final String signalementId;
  final String? agentId;
  final String? localite;
  final String statut;
  final DateTime createdAt;
  final Signalement? signalement;

  const Mission({
    required this.id,
    required this.signalementId,
    this.agentId,
    this.localite,
    required this.statut,
    required this.createdAt,
    this.signalement,
  });

  factory Mission.fromJson(Map<String, dynamic> j) => Mission(
        id: j['id'] as String,
        signalementId: j['signalement_id'] as String,
        agentId: j['agent_id'] as String?,
        localite: j['localite'] as String?,
        statut: j['statut'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        signalement: j['signalements'] == null
            ? null
            : Signalement.fromJson(j['signalements'] as Map<String, dynamic>),
      );
}
