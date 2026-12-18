import '../erreurs.dart';

String tempsRelatif(DateTime date) {
  final d = DateTime.now().difference(date.toLocal());
  if (d.inMinutes < 1) return 'à l’instant';
  if (d.inMinutes < 60) return 'il y a ${d.inMinutes} min';
  if (d.inHours < 24) return 'il y a ${d.inHours} h';
  if (d.inDays == 1) return 'hier';
  if (d.inDays < 30) return 'il y a ${d.inDays} j';
  return 'il y a ${d.inDays ~/ 30} mois';
}

String formatDistance(double metres) {
  if (metres < 1000) return '${metres.round()} m';
  return '${(metres / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

String formatChrono(int secondes) =>
    '${(secondes ~/ 60).toString().padLeft(2, '0')}:${(secondes % 60).toString().padLeft(2, '0')}';

String pluriel(int n, String singulier, [String? plur]) => '$n ${n > 1 ? (plur ?? '${singulier}s') : singulier}';

String messageErreur(Object e) => e is ErreurMetier ? e.message : 'Une erreur est survenue : $e';
