import 'package:connectivity_plus/connectivity_plus.dart';

class ConnexionService {
  Future<bool> enLigne() async {
    final etat = await Connectivity().checkConnectivity();
    return !etat.contains(ConnectivityResult.none);
  }

  Stream<bool> get changements => Connectivity()
      .onConnectivityChanged
      .map((etat) => !etat.contains(ConnectivityResult.none));
}
