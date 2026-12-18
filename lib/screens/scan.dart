import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/services/qr_service.dart';
import 'package:urbanet/widgets/common.dart';

final _uuid = RegExp(r'^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$');

/// Scan du code QR du commercial par l'agent (mobile_scanner, permission caméra gérée par le plugin).
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _traite = false;

  void _detecte(BarcodeCapture capture) {
    if (_traite) return;
    final valeur = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (valeur == null) return;
    if (!_uuid.hasMatch(valeur.trim())) {
      _traite = true;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code non reconnu.')));
      Future<void>.delayed(const Duration(seconds: 2), () => _traite = false);
      return;
    }
    _traite = true;
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => VisitScreen(codeId: valeur.trim())));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.ink,
        body: Stack(children: [
          Positioned.fill(
            child: MobileScanner(
              onDetect: _detecte,
              errorBuilder: (context, error, child) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Caméra indisponible. Autorisez l’accès à la caméra dans les réglages.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Stack(children: [
              Positioned(
                left: 20,
                top: 12,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Retour',
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 240, height: 240, child: CustomPaint(painter: _Corners())),
                  const SizedBox(height: 32),
                  const Text('Scannez le code du commercial',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  const Text('Placez le code dans le cadre', style: TextStyle(color: Color(0xBFFFFFFF), fontSize: 14)),
                ]),
              ),
            ]),
          ),
        ]),
      );
}

class _Corners extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = C.yellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const l = 40.0;
    final w = s.width, h = s.height;
    for (final a in [
      [0.0, 0.0, 1.0, 1.0],
      [w, 0.0, -1.0, 1.0],
      [0.0, h, 1.0, -1.0],
      [w, h, -1.0, -1.0],
    ]) {
      c.drawLine(Offset(a[0], a[1]), Offset(a[0] + a[2] * l, a[1]), p);
      c.drawLine(Offset(a[0], a[1]), Offset(a[0], a[1] + a[3] * l), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Formulaire de visite : objet + informations de collecte.
class VisitScreen extends ConsumerStatefulWidget {
  final String codeId;
  const VisitScreen({required this.codeId, super.key});

  @override
  ConsumerState<VisitScreen> createState() => _VisitScreenState();
}

class _VisitScreenState extends ConsumerState<VisitScreen> {
  int objet = 0;
  bool _envoi = false;
  final _quantite = TextEditingController();
  final _observations = TextEditingController();

  @override
  void dispose() {
    _quantite.dispose();
    _observations.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _envoi = true);
    try {
      await ref.read(qrServiceProvider).enregistrerVisite(
        codeId: widget.codeId,
        objet: QrService.objetsDeVisite[objet],
        informations: {
          if (_quantite.text.trim().isNotEmpty) 'quantite': _quantite.text.trim(),
          if (_observations.text.trim().isNotEmpty) 'observations': _observations.text.trim(),
        },
      );
      nav.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Visite enregistrée')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(messageErreur(e))));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            const ScreenBar('Visite'),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                const Align(alignment: Alignment.centerLeft, child: Pill('Code scanné', Color(0xFFDDF4EA), Color(0xFF0B5A32))),
                const SizedBox(height: 16),
                const SectionLabel('Objet de la visite'),
                Row(children: [
                  for (var i = 0; i < QrService.objetsDeVisite.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                        child: ChoicePill(QrService.objetsDeVisite[i], objet == i, () => setState(() => objet = i),
                            expand: true, selectedBg: C.green),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                LabeledField('Quantité collectée', hint: 'Ex. 12', controller: _quantite, keyboardType: TextInputType.number),
                LabeledField('Observations', hint: 'Remarques sur la visite', lines: 4, controller: _observations),
              ]),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              color: Colors.white,
              child: FilledButton(
                onPressed: _envoi ? null : _enregistrer,
                child: _envoi
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Enregistrer la visite'),
              ),
            ),
          ]),
        ),
      );
}
