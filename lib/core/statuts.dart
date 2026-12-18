/// Statuts affichés par l'interface. Les valeurs écrites en base sont centralisées ici :
/// à ALIGNER avec les contraintes de votre schéma Supabase (colonnes `statut`).
enum StatutVue { nouveau, enCours, resolu }

class Statuts {
  // signalements.statut
  static const signalementNouveau = 'nouveau';
  static const signalementEnCours = 'en_cours';
  static const signalementResolu = 'resolu';

  // missions.statut
  static const missionAFaire = 'a_faire';
  static const missionEnCours = 'en_cours';
  static const missionTerminee = 'terminee';

  static const _signalement = [signalementNouveau, signalementEnCours, signalementResolu];
  static const _mission = [missionAFaire, missionEnCours, missionTerminee];

  /// Interprète une valeur de la base de façon tolérante (accents, tirets, casse).
  static StatutVue lire(String brut) {
    final v = brut.toLowerCase();
    if (v.contains('cours')) return StatutVue.enCours;
    if (v.contains('resol') || v.contains('résol') || v.contains('termin') || v.contains('clos')) {
      return StatutVue.resolu;
    }
    return StatutVue.nouveau;
  }

  static String ecrireSignalement(StatutVue s) => _signalement[s.index];
  static String ecrireMission(StatutVue s) => _mission[s.index];
}
