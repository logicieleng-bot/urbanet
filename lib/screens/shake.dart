import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';

/// Alerte par secousse : compte à rebours de 5 s annulable, puis envoi de l'alerte d'urgence.
/// En mode [simulation] (test depuis le compte), rien n'est envoyé.
class ShakeScreen extends ConsumerStatefulWidget {
  final bool simulation;
  const ShakeScreen({this.simulation = false, super.key});

  @override
  ConsumerState<ShakeScreen> createState() => _ShakeScreenState();
}

class _ShakeScreenState extends ConsumerState<ShakeScreen> {
  int n = 5;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (x) {
      if (n <= 1) {
        x.cancel();
        _envoyer();
      } else {
        setState(() => n--);
      }
    });
  }

  Future<void> _envoyer() async {
    int kind = 0;
    String? message;
    if (!widget.simulation) {
      try {
        final envoyee = await ref.read(alerteServiceProvider).envoyerAlerte();
        kind = envoyee ? 0 : 1;
        ref.invalidate(enAttenteProvider);
      } catch (e) {
        kind = 2;
        message = messageErreur(e);
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => AlertResultScreen(kind: kind, message: message, simulation: widget.simulation)),
    );
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.darkRed,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Column(children: [
              const Spacer(),
              Text(widget.simulation ? 'TEST · AUCUN ENVOI' : 'ALERTE D’URGENCE',
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
              const SizedBox(height: 36),
              Container(
                width: 180,
                height: 180,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 6)),
                child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 88, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 32),
              const Text(
                'Envoi aux personnes proches et aux services compétents dans quelques secondes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 18, height: 1.45),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: C.darkRed),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Résultat : 0 = envoyée, 1 = enregistrée hors ligne, 2 = erreur.
class AlertResultScreen extends ConsumerStatefulWidget {
  final int kind;
  final String? message;
  final bool simulation;
  const AlertResultScreen({required this.kind, this.message, this.simulation = false, super.key});

  @override
  ConsumerState<AlertResultScreen> createState() => _AlertResultScreenState();
}

class _AlertResultScreenState extends ConsumerState<AlertResultScreen> {
  late int kind = widget.kind;
  late String? message = widget.message;
  bool _envoi = false;

  Future<void> _reessayer() async {
    setState(() => _envoi = true);
    try {
      final envoyee = await ref.read(alerteServiceProvider).envoyerAlerte();
      if (mounted) setState(() => kind = envoyee ? 0 : 1);
    } catch (e) {
      if (mounted) setState(() => message = messageErreur(e));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = [Color(0xFFDDF4EA), Color(0xFFFFE4CC), Color(0xFFFDE7E4)];
    const fg = [Color(0xFF0B5A32), Color(0xFF7A3300), Color(0xFFA11B12)];
    const icons = [Icons.check, Icons.schedule, Icons.error_outline];
    const titles = ['Alerte envoyée', 'Enregistrée hors ligne', 'Erreur'];
    const texts = [
      'Les personnes proches et la mairie ont été prévenues.',
      'Elle partira dès le retour du réseau.',
      'L’alerte n’a pas pu être envoyée.',
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            CircleAvatar(radius: 40, backgroundColor: bg[kind], child: Icon(icons[kind], size: 40, color: fg[kind])),
            const SizedBox(height: 24),
            Text(widget.simulation ? 'Test terminé' : titles[kind], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              widget.simulation ? 'Simulation : aucune alerte n’a été envoyée.' : (kind == 2 && message != null ? message! : texts[kind]),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, height: 1.45, color: C.muted),
            ),
            const Spacer(),
            if (kind == 2 && !widget.simulation) ...[
              FilledButton(onPressed: _envoi ? null : _reessayer, child: const Text('Réessayer')),
              const SizedBox(height: 10),
            ],
            OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Terminé')),
          ]),
        ),
      ),
    );
  }
}
