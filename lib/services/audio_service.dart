import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../erreurs.dart';

class AudioService {
  final _enregistreur = AudioRecorder();

  Future<void> demarrer() async {
    if (!await _enregistreur.hasPermission()) {
      throw ErreurMetier('Autorisation du micro refusée');
    }
    final dossier = await getTemporaryDirectory();
    final chemin = '${dossier.path}/${const Uuid().v4()}.m4a';
    await _enregistreur.start(const RecordConfig(), path: chemin);
  }

  Future<String?> arreter() => _enregistreur.stop();

  Future<bool> enCours() => _enregistreur.isRecording();

  Future<void> liberer() => _enregistreur.dispose();
}
