# Urbanet — Ngaoundéré 3e

Application mobile Flutter de signalement urbain (Supabase + SQLite local + Riverpod).

## Lancer
1. Copier `.env.example` en `.env` et renseigner `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY` (le fichier `.env` est ignoré par git).
2. `flutter pub get`
3. `flutter run`

## Architecture
- `lib/models/`, `lib/services/`, `lib/erreurs.dart` : logique métier (Supabase, SQLite, capteurs).
- `lib/providers/providers.dart` : **Riverpod**, seul point de liaison entre les services et l'interface.
- `lib/screens/`, `lib/widgets/`, `lib/core/` : interface (thème, formats, statuts).
- `assets/images/logo.png` : logo ; icônes et écran de démarrage natifs Android dans `android/app/src/main/res/`.

## Parcours
Splash → (session ? accueil : connexion). Consultation sans compte possible ; création, réactions et sujets suivis demandent une connexion.

## À vérifier côté base (voir ANALYSE_CONFORMITE.md)
Valeurs de `statut` (`core/statuts.dart`), type `insecurite`, fonction RPC `signalements_proches`, vue `signalements_details`, publication Realtime sur `signalements`.
