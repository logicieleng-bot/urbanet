import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:urbanet/core/theme.dart';

/// Ngaoundéré : centre par défaut des cartes.
const centreNgaoundere = LatLng(7.3167, 13.5833);

/// Tuiles OpenStreetMap. Politique d'usage : identifier l'application (User-Agent via
/// `userAgentPackageName`) et afficher l'attribution. Pas d'usage intensif en production.
TileLayer tuilesOsm() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.urbanet',
    );

/// Attribution OSM compacte et toujours visible (exigée par la politique d'usage des tuiles).
Widget attributionOsm() => Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(6)),
        child: const Text(
          '© OpenStreetMap contributors',
          style: TextStyle(fontSize: 10, color: Color(0xFF364055), decoration: TextDecoration.none, fontWeight: FontWeight.w400),
        ),
      ),
    );

Color couleurUrgence(int urgence) {
  switch (urgence) {
    case 3:
      return C.red;
    case 2:
      return const Color(0xFFE8890C);
    default:
      return const Color(0xFF12805C);
  }
}

Marker pastille(LatLng point, Color couleur, {double taille = 36, VoidCallback? onTap}) => Marker(
      point: point,
      width: taille + 8,
      height: taille + 8,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: couleur,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x400E1726), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: const Center(child: CircleAvatar(radius: 5, backgroundColor: Colors.white)),
        ),
      ),
    );

/// Petite carte non interactive centrée sur un point (détail d'un signalement).
class MiniCarte extends StatelessWidget {
  final double latitude, longitude;
  final Color couleur;
  const MiniCarte({required this.latitude, required this.longitude, this.couleur = C.red, super.key});

  @override
  Widget build(BuildContext context) {
    final p = LatLng(latitude, longitude);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 180,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: p,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            tuilesOsm(),
            MarkerLayer(markers: [pastille(p, couleur)]),
            attributionOsm(),
          ],
        ),
      ),
    );
  }
}
