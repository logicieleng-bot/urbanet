class TypeSignalement {
  final String code;
  final String libelle;
  final int? serviceId;

  const TypeSignalement({required this.code, required this.libelle, this.serviceId});

  factory TypeSignalement.fromJson(Map<String, dynamic> j) => TypeSignalement(
        code: j['code'] as String,
        libelle: j['libelle'] as String,
        serviceId: (j['service_id'] as num?)?.toInt(),
      );
}
