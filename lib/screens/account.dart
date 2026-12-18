import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/profil.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/followed.dart';
import 'package:urbanet/screens/login.dart';
import 'package:urbanet/screens/missions.dart';
import 'package:urbanet/screens/pending.dart';
import 'package:urbanet/screens/qr.dart';
import 'package:urbanet/screens/scan.dart';
import 'package:urbanet/screens/shake.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  void _ouvrir(BuildContext context, Widget ecran) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ecran));

  Widget _row(String label, Widget trailing, {VoidCallback? onTap}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                trailing,
              ]),
            ),
          ),
        ),
      );

  String _initiales(String? nom) {
    final mots = (nom ?? '').trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
    if (mots.isEmpty) return '?';
    if (mots.length == 1) return mots.first.substring(0, 1).toUpperCase();
    return (mots.first.substring(0, 1) + mots.last.substring(0, 1)).toUpperCase();
  }

  String _roleLibelle(Profil? p) {
    if (p == null) return 'Visiteur';
    if (p.estAgent) return 'Agent de mairie';
    if (p.estCommercial) return 'Commercial';
    return 'Citoyen';
  }

  Future<void> _modifierLocalite(BuildContext context, WidgetRef ref, Profil profil) async {
    final messenger = ScaffoldMessenger.of(context);
    final valeur = await showDialog<String>(
      context: context,
      builder: (_) => _DialogueLocalite(initiale: profil.localite ?? ''),
    );
    if (valeur == null || valeur.isEmpty) return;
    try {
      await ref.read(authServiceProvider).changerLocalite(valeur);
      ref.invalidate(profilProvider);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  Future<void> _deconnecter(BuildContext context, WidgetRef ref) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authServiceProvider).deconnecter();
      ref.invalidate(enAttenteProvider);
      ref.invalidate(sujetsProvider);
      ref.invalidate(listeProvider);
      nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const LoginScreen()), (_) => false);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connecte = ref.watch(estConnecteProvider);
    final profil = ref.watch(profilProvider).valueOrNull;
    final secousse = ref.watch(secousseProvider);
    final nbSujets = ref.watch(sujetsProvider).valueOrNull?.length ?? 0;
    final nbAttente = ref.watch(enAttenteProvider).valueOrNull?.length ?? 0;
    final nom = connecte ? (profil?.nom ?? 'Utilisateur') : 'Visiteur';

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: C.green,
            child: Text(connecte ? _initiales(profil?.nom) : '?',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nom, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Pill(_roleLibelle(connecte ? profil : null), const Color(0xFFE3F3EA), const Color(0xFF0B5A32)),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        if (!connecte) ...[
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Vous consultez sans compte', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Connectez-vous pour signaler, réagir et suivre des sujets.', style: TextStyle(color: C.muted)),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => _ouvrir(context, const LoginScreen()), child: const Text('Se connecter')),
            ]),
          ),
          _row('Envois en attente', Pill('$nbAttente', const Color(0xFFFFE4CC), const Color(0xFF7A3300)),
              onTap: () => _ouvrir(context, const PendingScreen())),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.location_on_outlined, color: C.green),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Ma localité', style: TextStyle(fontSize: 12, color: C.muted)),
                  Text('${AppConst.commune}${profil?.localite == null ? '' : ' · ${profil!.localite}'}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ]),
              ),
              if (profil != null) TextButton(onPressed: () => _modifierLocalite(context, ref, profil), child: const Text('Modifier')),
            ]),
          ),
          _row('Sujets suivis', Text('$nbSujets', style: const TextStyle(color: C.muted)),
              onTap: () => _ouvrir(context, const FollowedScreen())),
          _row('Envois en attente', Pill('$nbAttente', const Color(0xFFFFE4CC), const Color(0xFF7A3300)),
              onTap: () => _ouvrir(context, const PendingScreen())),
          _row('Alerte par secousse', Switch(value: secousse, onChanged: (v) => ref.read(secousseProvider.notifier).state = v)),
          _row('Tester l’alerte par secousse', const Icon(Icons.chevron_right),
              onTap: () => _ouvrir(context, const ShakeScreen(simulation: true))),
          if (profil != null && (profil.estAgent || profil.estCommercial))
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 14, 0, 10),
              child: Text('MON ESPACE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.muted)),
            ),
          if (profil?.estAgent ?? false) ...[
            _row('Missions de l’agent', const Icon(Icons.chevron_right), onTap: () => _ouvrir(context, const MissionsScreen())),
            _row('Scanner un code (agent)', const Icon(Icons.chevron_right), onTap: () => _ouvrir(context, const ScanScreen())),
          ],
          if (profil?.estCommercial ?? false)
            _row('Mon code QR (commercial)', const Icon(Icons.chevron_right), onTap: () => _ouvrir(context, const QrScreen())),
          if (kDebugMode)
            _row('Aperçu des états (debug)', const Icon(Icons.chevron_right), onTap: () => _ouvrir(context, const StatesScreen())),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFA11B12), side: const BorderSide(color: Color(0xFFF2C2BD))),
            onPressed: () => _deconnecter(context, ref),
            child: const Text('Se déconnecter'),
          ),
        ],
      ]),
    );
  }
}


/// Dialogue de saisie de la localité. Le contrôleur appartient au State du dialogue :
/// il est libéré après la fermeture complète (le libérer juste après showDialog provoquait
/// l'erreur « _dependents.isEmpty is not true »).
class _DialogueLocalite extends StatefulWidget {
  final String initiale;
  const _DialogueLocalite({required this.initiale});

  @override
  State<_DialogueLocalite> createState() => _DialogueLocaliteState();
}

class _DialogueLocaliteState extends State<_DialogueLocalite> {
  late final TextEditingController _controleur = TextEditingController(text: widget.initiale);

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Ma localité'),
        content: TextField(controller: _controleur, autofocus: true, decoration: const InputDecoration(hintText: 'Ex. Dang')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, _controleur.text.trim()), child: const Text('Enregistrer')),
        ],
      );
}
