import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocalisationService {
  Future<String?> problemeAutorisation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'La localisation du téléphone est désactivée';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return 'Autorisation refusée définitivement : activez-la dans les réglages de l\'application';
    }
    if (permission == LocationPermission.denied) {
      return 'Autorisation de localisation refusée';
    }
    return null;
  }

  Future<bool> autorisationAccordee() async => await problemeAutorisation() == null;

  Future<Position?> positionActuelle() async {
    if (!await autorisationAccordee()) return null;
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } on TimeoutException {
      return Geolocator.getLastKnownPosition();
    }
  }

  Stream<Position> suivre({int distanceMinimale = 50}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceMinimale,
      ),
    );
  }

  double distance(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  Future<void> ouvrirReglages() => Geolocator.openAppSettings();
}
