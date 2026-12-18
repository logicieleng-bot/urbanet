import 'package:flutter/material.dart';

import 'models/nouveau_signalement.dart';
import 'services/auth_service.dart';
import 'services/doublon_service.dart';
import 'services/localisation_service.dart';
import 'services/reaction_service.dart';
import 'services/signalement_service.dart';
import 'services/sync_service.dart';

class EcranTest extends StatefulWidget {
  const EcranTest({super.key});

  @override
  State<EcranTest> createState() => _EcranTestState();
}

class _EcranTestState extends State<EcranTest> {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  final _nom = TextEditingController();
  final _journal = <String>[];

  final _auth = AuthService();
  final _signalements = SignalementService();

  Future<void> _executer(String nom, Future<String> Function() action) async {
    String resultat;
    try {
      resultat = await action();
    } catch (e) {
      resultat = 'ERREUR : $e';
    }
    setState(() => _journal.insert(0, '$nom : $resultat'));
  }

  Future<NouveauSignalement> _nouveauSignalement() async {
    final localisation = LocalisationService();
    final probleme = await localisation.problemeAutorisation();
    if (probleme != null) throw Exception(probleme);
    final position = await localisation.positionActuelle();
    if (position == null) throw Exception('Position indisponible');
    final types = await _signalements.types();
    return NouveauSignalement(
      type: types.first.code,
      titre: 'Test ${DateTime.now().toIso8601String()}',
      description: 'Signalement créé depuis l\'écran de test',
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Urbanet - test des services')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(controller: _nom, decoration: const InputDecoration(labelText: 'Nom')),
            TextField(controller: _email, decoration: const InputDecoration(labelText: 'E-mail')),
            TextField(
              controller: _motDePasse,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mot de passe'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => _executer('Inscription', () async {
                    await _auth.inscrire(
                      email: _email.text.trim(),
                      motDePasse: _motDePasse.text,
                      nom: _nom.text.trim(),
                    );
                    return 'ok';
                  }),
                  child: const Text('Inscrire'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Connexion', () async {
                    await _auth.connecter(
                      email: _email.text.trim(),
                      motDePasse: _motDePasse.text,
                    );
                    return 'connecté';
                  }),
                  child: const Text('Connecter'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Profil', () async {
                    final profil = await _auth.profil();
                    if (profil == null) return 'non connecté';
                    return '${profil.nom} / rôle ${profil.role}';
                  }),
                  child: const Text('Profil'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Types', () async {
                    final types = await _signalements.types();
                    return types.map((t) => t.libelle).join(', ');
                  }),
                  child: const Text('Types'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Création', () async {
                    final envoye = await _signalements.creer(await _nouveauSignalement());
                    return envoye ? 'envoyé' : 'mis en attente (hors ligne)';
                  }),
                  child: const Text('Créer'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Liste', () async {
                    final liste = await _signalements.liste();
                    if (liste.isEmpty) return 'aucun signalement';
                    return liste
                        .map((s) => '${s.titre} [${s.serviceNom ?? '-'}] '
                            '👍${s.nbAime} 👎${s.nbNaimePas} ☝${s.nbInsiste}')
                        .join('\n');
                  }),
                  child: const Text('Liste'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Réaction', () async {
                    final liste = await _signalements.liste();
                    if (liste.isEmpty) return 'aucun signalement';
                    await ReactionService().reagir(liste.first.id, ReactionService.aime);
                    return 'j\'aime sur "${liste.first.titre}"';
                  }),
                  child: const Text('Aimer'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Doublons', () async {
                    final nouveau = await _nouveauSignalement();
                    final doublons = await DoublonService().chercher(
                      type: nouveau.type,
                      latitude: nouveau.latitude,
                      longitude: nouveau.longitude,
                    );
                    return '${doublons.length} signalement(s) proche(s)';
                  }),
                  child: const Text('Doublons'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Envoi en attente', () async {
                    final envoyes = await SyncService().envoyerEnAttente();
                    final restants = await SyncService().nombreEnAttente();
                    return '$envoyes envoyé(s), $restants restant(s)';
                  }),
                  child: const Text('Envoyer file'),
                ),
                ElevatedButton(
                  onPressed: () => _executer('Déconnexion', () async {
                    await _auth.deconnecter();
                    return 'déconnecté';
                  }),
                  child: const Text('Déconnecter'),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                itemCount: _journal.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(_journal[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
