class Profil {
  final String id;
  final String? nom;
  final String role;
  final String? localite;

  const Profil({required this.id, this.nom, required this.role, this.localite});

  bool get estAgent => role == 'agent';
  bool get estCommercial => role == 'commercial';

  factory Profil.fromJson(Map<String, dynamic> j) => Profil(
        id: j['id'] as String,
        nom: j['nom'] as String?,
        role: j['role'] as String,
        localite: j['localite'] as String?,
      );
}
