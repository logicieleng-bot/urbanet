import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/states.dart';
import 'package:urbanet/widgets/common.dart';

/// Code QR dynamique du commercial : jeton généré côté serveur, valable 10 minutes.
class QrScreen extends ConsumerStatefulWidget {
  const QrScreen({super.key});

  @override
  ConsumerState<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends ConsumerState<QrScreen> {
  static const _duree = 600;
  String? code;
  String? erreur;
  bool chargement = true;
  int secs = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (secs > 0 && mounted) setState(() => secs--);
    });
    _generer();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _generer() async {
    setState(() {
      chargement = true;
      erreur = null;
    });
    try {
      final id = await ref.read(qrServiceProvider).genererCode();
      if (!mounted) return;
      setState(() {
        code = id;
        secs = _duree;
      });
    } catch (e) {
      if (mounted) setState(() => erreur = messageErreur(e));
    } finally {
      if (mounted) setState(() => chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expire = secs == 0;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const ScreenBar('Mon code de visite'),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              if (chargement)
                const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator(color: C.green)))
              else if (erreur != null)
                StateBlock('ERREUR', 'Code indisponible', erreur!, 'Réessayer', _generer)
              else if (code != null) ...[
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [
                      BoxShadow(color: Color(0x1A0E1726), blurRadius: 28, offset: Offset(0, 8)),
                    ]),
                    child: Semantics(
                      label: 'Code QR de visite',
                      child: Opacity(opacity: expire ? .25 : 1, child: QrImageView(data: code!, size: 224, backgroundColor: Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: expire
                      ? const Pill('Code expiré', Color(0xFFFDE7E4), Color(0xFFA11B12))
                      : Pill('Expire dans ${formatChrono(secs)}', const Color(0xFFE3F3EA), const Color(0xFF0B5A32)),
                ),
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Présentez ce code à l’agent lors de sa visite. Il change toutes les 10 minutes.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.45, color: C.muted)),
                ),
              ],
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            color: Colors.white,
            child: FilledButton(
              onPressed: chargement ? null : _generer,
              child: const Text('Générer un nouveau code'),
            ),
          ),
        ]),
      ),
    );
  }
}
