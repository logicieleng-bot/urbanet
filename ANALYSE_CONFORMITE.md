# Urbanet — analyse de conformité au sujet

Base : logique métier (`urbanet.zip`) + interface (`urbanet_flutter.zip`), reliées par Riverpod.
Le code n'a pas pu être compilé dans mon environnement (pas de SDK Flutter) : lancer `flutter pub get && flutter analyze` en premier.

## Fonctionnalités de base (14 points)

| N° | Fonctionnalité | État | Détail |
|---|---|---|---|
| B1 | Création d'un signalement | Fait | Type, titre, description, photo, position, urgence, note vocale. Réservé aux comptes connectés. |
| B2 | Base SQLite | Fait, démo à préparer | Table `signalement` + index `type` et `created_at`, `lire()` filtré. Manque pour GLO 1 : un jeu de mesure « avant/après index ». |
| B3 | Liste, chargement progressif | Fait | Pages de 10 (`taillePage`), chargement au défilement, squelette, pull-to-refresh. |
| B4 | Accès et authentification | Fait | Consultation sans compte ; connexion/inscription Supabase ; session dans `flutter_secure_storage` ; effacement des données locales à la déconnexion. |
| B5 | Serveur HTTPS + JSON | Fait, à renforcer | `fromJson`/`toJson` ajoutés sur `Signalement`. Trafic en clair désormais interdit explicitement dans le manifeste. Gestion fine des codes 4xx/5xx absente (voir points d'attention). |
| B6 | Images sans bloquer l'écran | Fait | `cached_network_image` avec emplacement d'attente. Pas encore de mesure « requêtes avant/après » pour la fiche GLO 3. |
| B7 | Carte et localisation | Fait | `flutter_map` + tuiles OpenStreetMap, attribution visible, bouton « ma position », refus d'autorisation géré. Si votre groupe est RT 1 : Google Maps à la place (clé hors dépôt). |
| B8 | Hors ligne | Fait | File `envoi_en_attente` en SQLite, détection réseau, synchronisation au retour, écran « Envois en attente ». Pas de cas de conflit. |

## Avancées (plafond : 3 × 2 points)

Les dix sont désormais présentes dans le code. Comme seules **trois** comptent, mieux vaut en soigner trois que disperser l'effort.

| N° | Avancée | Dépend de | État |
|---|---|---|---|
| A1 | Note vocale | B1 | Enregistrement (`record`) + lecture (`just_audio`) |
| A2 | Réactions | B3 | Fait ; compteurs mis à jour dans le détail, pas dans la liste avant actualisation |
| A3 | Suivi de sujets | B4 | Fait (nouveautés sur 7 jours) |
| A4 | Urgence | B1 | Fait ; modifiable par l'agent |
| A5 | Routage vers le service | B2 | Fait si la vue `signalements_details` fournit `service_nom` |
| A6 | Doublons | B7 | Fait (RPC `signalements_proches`, rayon 100 m) |
| A7 | Carte des missions | B7 | Fait |
| A8 | Signalement en déplacement | B1 | Partiel : l'indicateur est enregistré ; la diffusion repose sur le Realtime tant que l'application est ouverte |
| A9 | Alerte par secousse | B1 | Fait avec compte à rebours annulable ; pas de notification push |
| A10 | Missions par QR | B4 | Fait (QR via serveur, scan `mobile_scanner`) |

## Points d'attention classés

**Prioritaires**
1. **Valeurs de statut** : `core/statuts.dart` suppose `nouveau / en_cours / resolu` (signalements) et `a_faire / en_cours / terminee` (missions). À aligner avec vos contraintes SQL.
2. **File hors ligne bloquée par un seul élément** : `SyncService` s'arrête au premier échec (`break`). Un envoi invalide bloque toute la file.
3. **Fichiers temporaires** : les chemins photo/audio mis en file proviennent de dossiers temporaires que le système peut vider avant la synchronisation. Copier les médias dans le dossier documents au moment de la mise en file.
4. **Déconnexion** : `deconnecter()` vide aussi la file d'envois en attente. Des signalements non envoyés sont perdus.
5. **`.env` embarqué** comme asset : la clé publique est lisible dans l'APK. Acceptable seulement si les règles RLS Supabase sont strictes.

**À corriger ou compléter**
6. Type `insecurite` utilisé par l'alerte secousse : doit exister dans `types_signalement`.
7. `liste()` masque toutes les erreurs en servant le cache : un 401/500 ressemble à du hors ligne. À distinguer pour la démo RSI 1 (codes 40x/50x).
8. Les erreurs serveur (`PostgrestException`) sont affichées telles quelles : prévoir des messages lisibles.
9. Le Realtime (`ProximiteService`) exige que la table `signalements` soit dans la publication Realtime.
10. Tuiles OSM : usage léger uniquement (politique d'usage) ; User-Agent fixé à `com.example.urbanet` : changer l'identifiant d'application avant publication.
11. Polices Google Fonts téléchargées à l'exécution : prévoir des polices embarquées pour un usage hors ligne.
12. Le test `widget_test.dart` d'origine référençait un `MyApp` inexistant : remplacé par `test/format_test.dart`.

## Livrables du sujet (par groupe)
Fiche d'une page, démonstration reproductible par la promotion et code intégré : rien de tout cela n'est dans le dépôt. La mesure « requêtes avant/après » (GLO 3) et la comparaison « avant/après index » (GLO 1) restent à produire.
