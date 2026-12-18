import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/erreurs.dart';
import 'package:urbanet/models/nouveau_signalement.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/models/type_signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/similar.dart';
import 'package:urbanet/widgets/common.dart';

/// Création d'un signalement en 2 étapes : 1) quoi et où, 2) les détails.
class CreateScreen extends ConsumerStatefulWidget {
  const CreateScreen({super.key});

  @override
  ConsumerState<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends ConsumerState<CreateScreen> {
  int step = 1, urgence = 1;
  String? type;
  bool moving = false, envoi = false;
  String? photoPath, audioPath;
  Position? position;
  String? problemePosition;
  bool localisation = true;

  final _titre = TextEditingController();
  final _description = TextEditingController();

  @override
  void initState() {
    super.initState();
    _localiser();
  }

  @override
  void dispose() {
    _titre.dispose();
    _description.dispose();
    super.dispose();
  }

  void _msg(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _localiser() async {
    setState(() {
      localisation = true;
      problemePosition = null;
    });
    final loc = ref.read(localisationServiceProvider);
    final probleme = await loc.problemeAutorisation();
    if (!mounted) return;
    if (probleme != null) {
      setState(() {
        localisation = false;
        problemePosition = probleme;
      });
      return;
    }
    final p = await loc.positionActuelle();
    if (!mounted) return;
    setState(() {
      localisation = false;
      position = p;
      problemePosition = p == null ? 'Position indisponible' : null;
    });
  }

  Future<void> _photo() async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Prendre une photo'), onTap: () => Navigator.pop(c, true)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choisir dans la galerie'), onTap: () => Navigator.pop(c, false)),
        ]),
      ),
    );
    if (camera == null) return;
    try {
      final chemin = await ref.read(photoServiceProvider).prendre(camera: camera);
      if (chemin != null && mounted) setState(() => photoPath = chemin);
    } catch (e) {
      _msg('Photo impossible : ${e is Exception ? 'autorisation refusée ?' : e}');
    }
  }

  Future<void> _send(List<TypeSignalement> types) async {
    final titre = _titre.text.trim();
    final codeType = type ?? (types.isEmpty ? null : types.first.code);
    if (titre.isEmpty) return _msg('Ajoutez un titre.');
    if (codeType == null) return _msg('Choisissez un type de problème.');
    final pos = position;
    if (pos == null) {
      setState(() => step = 1);
      return _msg(problemePosition ?? 'Position indisponible');
    }

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => envoi = true);
    try {
      final nouveau = NouveauSignalement(
        type: codeType,
        titre: titre,
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        latitude: pos.latitude,
        longitude: pos.longitude,
        photoPath: photoPath,
        audioPath: audioPath,
        urgence: urgence,
        enDeplacement: moving,
      );

      // A6 : signalements du même type à moins de 100 m (uniquement en ligne).
      if (await ref.read(connexionServiceProvider).enLigne()) {
        var doublons = <Signalement>[];
        try {
          doublons = await ref.read(doublonServiceProvider).chercher(type: codeType, latitude: pos.latitude, longitude: pos.longitude);
        } catch (_) {}
        if (doublons.isNotEmpty) {
          if (!mounted) return;
          final choix = await showSimilarSheet(context, doublons, pos);
          if (choix == null) return;
          final existant = choix.existant;
          if (existant != null) {
            await ref.read(doublonServiceProvider).confirmerExistant(existant.id);
            ref.read(listeProvider.notifier).rafraichir();
            nav.pop();
            messenger.showSnackBar(const SnackBar(content: Text('Signalement existant confirmé')));
            return;
          }
        }
      }

      final envoye = await ref.read(signalementServiceProvider).creer(nouveau);
      ref.invalidate(enAttenteProvider);
      ref.invalidate(carteProvider);
      ref.read(listeProvider.notifier).rafraichir();
      nav.pop();
      messenger.showSnackBar(SnackBar(
        content: Text(envoye ? 'Signalement envoyé' : 'Enregistré, sera envoyé au retour du réseau'),
      ));
    } catch (e) {
      _msg(messageErreur(e));
    } finally {
      if (mounted) setState(() => envoi = false);
    }
  }

  Widget _bar(bool on) => Expanded(
        child: Container(
          height: 4,
          decoration: BoxDecoration(color: on ? C.green : const Color(0xFFD5DBE6), borderRadius: BorderRadius.circular(2)),
        ),
      );

  Widget _blocPosition() {
    final ok = position != null;
    final fond = ok ? const Color(0xFFDDF4EA) : const Color(0xFFFFE4CC);
    final encre = ok ? const Color(0xFF0B4F37) : const Color(0xFF7A3300);
    final texte = localisation
        ? 'Recherche de votre position…'
        : ok
            ? 'Position détectée · ${position!.latitude.toStringAsFixed(4)}, ${position!.longitude.toStringAsFixed(4)}'
            : (problemePosition ?? 'Position indisponible');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(ok ? Icons.location_on_outlined : Icons.location_off_outlined, color: encre),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: encre))),
          if (!localisation) TextButton(onPressed: _localiser, child: Text(ok ? 'Actualiser' : 'Réessayer')),
        ]),
        if (!localisation && !ok)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => ref.read(localisationServiceProvider).ouvrirReglages(),
              child: const Text('Ouvrir les réglages'),
            ),
          ),
      ]),
    );
  }

  Widget _step1(List<TypeSignalement> types) {
    final choisi = type ?? (types.isEmpty ? null : types.first.code);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Type de problème'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in types)
          ChoicePill(t.libelle, choisi == t.code, () => setState(() => type = t.code),
              selectedBg: C.green),
      ]),
      const SizedBox(height: 20),
      const SectionLabel('Preuves'),
      Row(children: [
        Expanded(child: _photoTile()),
        const SizedBox(width: 10),
        Expanded(child: VoiceNote(onChanged: (chemin) => audioPath = chemin)),
      ]),
      const SizedBox(height: 20),
      const SectionLabel('Localisation'),
      _blocPosition(),
    ]);
  }

  Widget _photoTile() {
    final p = photoPath;
    if (p == null) return _Tile(Icons.photo_camera_outlined, 'Photo', _photo);
    return Stack(children: [
      SizedBox(height: 96, child: PhotoSlot(height: 96, filePath: p, radius: BorderRadius.circular(16))),
      Positioned(
        right: 4,
        top: 4,
        child: IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          tooltip: 'Retirer la photo',
          onPressed: () => setState(() => photoPath = null),
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
    ]);
  }

  Widget _step2(List<TypeSignalement> types) {
    final codeType = type ?? (types.isEmpty ? '' : types.first.code);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, children: [
        Pill(ref.watch(typeLibelleProvider(codeType)), const Color(0xFFE3F3EA), const Color(0xFF0B5A32)),
        if (photoPath != null) const Pill('1 photo', Color(0xFFEBEEF3), Color(0xFF364055)),
        if (audioPath != null) const Pill('Note vocale', Color(0xFFEBEEF3), Color(0xFF364055)),
      ]),
      const SizedBox(height: 20),
      LabeledField('Titre', hint: 'Ex. Nid-de-poule route de Dang', controller: _titre, textInputAction: TextInputAction.next),
      LabeledField('Description', hint: 'Décrivez le problème', lines: 4, controller: _description),
      const SectionLabel('Niveau d’urgence'),
      Row(children: [
        for (var n = 1; n <= 3; n++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: n < 3 ? 8 : 0),
              child: ChoicePill(['', 'Faible', 'Moyenne', 'Élevée'][n], urgence == n, () => setState(() => urgence = n),
                  expand: true, selectedBg: n == 3 ? const Color(0xFFA11B12) : C.green),
            ),
          ),
      ]),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Expanded(child: Text('Je suis en déplacement', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          Switch(value: moving, onChanged: (v) => setState(() => moving = v)),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final typesAsync = ref.watch(typesProvider);
    final types = typesAsync.valueOrNull ?? const <TypeSignalement>[];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              RoundIconButton(
                step == 1 ? Icons.close : Icons.arrow_back,
                () => step == 1 ? Navigator.pop(context) : setState(() => step = 1),
                step == 1 ? 'Fermer' : 'Retour',
              ),
              const SizedBox(width: 12),
              const Text('Nouveau signalement', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(children: [_bar(true), const SizedBox(width: 6), _bar(step == 2)]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(step == 1 ? 'Étape 1 sur 2 · Quoi et où ?' : 'Étape 2 sur 2 · Les détails',
                  style: const TextStyle(fontSize: 12, color: C.muted)),
            ),
          ),
          Expanded(
            child: typesAsync.isLoading && types.isEmpty
                ? const Center(child: CircularProgressIndicator(color: C.green))
                : typesAsync.hasError && types.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('Impossible de charger les types de problème.'),
                            TextButton(onPressed: () => ref.invalidate(typesProvider), child: const Text('Réessayer')),
                          ]),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        child: step == 1 ? _step1(types) : _step2(types),
                      ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(color: Color(0x140E1726), blurRadius: 24, offset: Offset(0, -8)),
            ]),
            child: FilledButton(
              onPressed: envoi || types.isEmpty ? null : (step == 1 ? () => setState(() => step = 2) : () => _send(types)),
              child: envoi
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : Text(step == 1 ? 'Continuer' : 'Envoyer le signalement'),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Tile(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF9AA5BA)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

/// Note vocale : repos → enregistrement → enregistré (supprimer). Utilise le service d'enregistrement.
class VoiceNote extends ConsumerStatefulWidget {
  final void Function(String? chemin) onChanged;
  const VoiceNote({required this.onChanged, super.key});

  @override
  ConsumerState<VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState extends ConsumerState<VoiceNote> {
  int state = 0; // 0 repos, 1 enregistrement, 2 enregistré
  int secs = 0;
  Timer? _t;

  Future<void> _start() async {
    try {
      await ref.read(audioServiceProvider).demarrer();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageErreur(e))));
      return;
    }
    if (!mounted) return;
    setState(() {
      state = 1;
      secs = 0;
    });
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => secs++));
  }

  Future<void> _stop() async {
    _t?.cancel();
    final chemin = await ref.read(audioServiceProvider).arreter();
    if (!mounted) return;
    setState(() => state = chemin == null ? 0 : 2);
    widget.onChanged(chemin);
  }

  void _supprimer() {
    setState(() => state = 0);
    widget.onChanged(null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (state == 0) return _Tile(Icons.mic_none, 'Note vocale', _start);
    if (state == 1) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _stop,
        child: Container(
          height: 96,
          decoration: BoxDecoration(color: const Color(0xFFFDE7E4), borderRadius: BorderRadius.circular(16)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.stop_circle_outlined, color: Color(0xFFA11B12)),
            const SizedBox(height: 6),
            Text('Arrêter · ${formatChrono(secs)}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFA11B12))),
          ]),
        ),
      );
    }
    return Container(
      height: 96,
      decoration: BoxDecoration(color: const Color(0xFFDDF4EA), borderRadius: BorderRadius.circular(16)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle_outline, color: Color(0xFF0B5A32)),
        Text('Note · ${formatChrono(secs)}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0B5A32), fontSize: 13)),
        IconButton(onPressed: _supprimer, tooltip: 'Supprimer la note vocale', visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline)),
      ]),
    );
  }
}
