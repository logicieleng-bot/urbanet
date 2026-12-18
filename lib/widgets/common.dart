import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:urbanet/core/statuts.dart';
import 'package:urbanet/core/theme.dart';

class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Pill(this.text, this.bg, this.fg, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600, height: 1.33)),
      );
}

/// Pastille de statut (signalement ou mission) à partir de la valeur brute de la base.
class StatusPill extends StatelessWidget {
  final String statut;
  const StatusPill(this.statut, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (Statuts.lire(statut)) {
      case StatutVue.nouveau:
        return const Pill('Nouveau', Color(0xFFEBEEF3), Color(0xFF364055));
      case StatutVue.enCours:
        return const Pill('En cours', Color(0xFFE6EDFF), Color(0xFF1740B0));
      case StatutVue.resolu:
        return const Pill('Résolu', Color(0xFFDDF4EA), Color(0xFF0B5A32));
    }
  }
}

class UrgencePill extends StatelessWidget {
  final int n;
  const UrgencePill(this.n, {super.key});

  @override
  Widget build(BuildContext context) {
    const m = {
      3: [Color(0xFFFDE7E4), Color(0xFFA11B12)],
      2: [Color(0xFFFFE4CC), Color(0xFF7A3300)],
      1: [Color(0xFFFFF6CC), Color(0xFF6B5200)],
    };
    final c = m[n] ?? m[1]!;
    return Pill('Urgence $n', c[0], c[1]);
  }
}

/// Photo d'un signalement : image réseau mise en cache (avec emplacement pendant le chargement),
/// fichier local (envois en attente) ou emplacement neutre.
///
/// [integrale] = true : la photo est affichée en entier (BoxFit.contain, rien n'est coupé en haut
/// ni en bas), sur un fond formé de la même photo agrandie et floutée. À utiliser pour les grands
/// formats (carte de la liste, détail). Sinon : recadrage (BoxFit.cover), adapté aux miniatures.
class PhotoSlot extends StatelessWidget {
  final double height;
  final String? url;
  final String? filePath;
  final BorderRadius radius;
  final bool integrale;
  const PhotoSlot({
    this.height = 128,
    this.url,
    this.filePath,
    this.radius = BorderRadius.zero,
    this.integrale = false,
    super.key,
  });

  Widget _image(BoxFit fit) {
    final u = url;
    final f = filePath;
    if (u != null && u.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: u,
        fit: fit,
        width: double.infinity,
        height: height,
        placeholder: (c, _) => const ColoredBox(color: Color(0xFFE3E8F0)),
        errorWidget: (c, _, __) => const ColoredBox(color: C.photo, child: Center(child: Icon(Icons.broken_image_outlined))),
      );
    }
    return Image.file(File(f!), fit: fit, width: double.infinity, height: height);
  }

  @override
  Widget build(BuildContext context) {
    final u = url;
    final f = filePath;
    final aUneImage = (u != null && u.isNotEmpty) || (f != null && File(f).existsSync());
    Widget child;
    if (!aUneImage) {
      child = const ColoredBox(
        color: C.photo,
        child: Center(child: Text('Pas de photo', style: TextStyle(color: Color(0xFF44506A), fontSize: 13))),
      );
    } else if (integrale) {
      child = Stack(fit: StackFit.expand, children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: _image(BoxFit.cover),
        ),
        const ColoredBox(color: Color(0x33000000)),
        _image(BoxFit.contain),
      ]);
    } else {
      child = _image(BoxFit.cover);
    }
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(height: height, width: double.infinity, child: child),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final bool shadow;
  const RoundIconButton(this.icon, this.onTap, this.label, {this.shadow = false, super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: Colors.white,
          shape: CircleBorder(side: shadow ? BorderSide.none : const BorderSide(color: C.line)),
          elevation: shadow ? 3 : 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, color: C.ink, size: 22)),
          ),
        ),
      );
}

class ChoicePill extends StatelessWidget {
  final String label;
  final bool selected, expand;
  final VoidCallback onTap;
  final Color selectedBg;
  const ChoicePill(this.label, this.selected, this.onTap,
      {this.selectedBg = C.ink, this.expand = false, super.key});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: expand ? Alignment.center : null,
          decoration: BoxDecoration(
            color: selected ? selectedBg : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: selected ? selectedBg : C.line),
          ),
          child: expand ? _t() : Row(mainAxisSize: MainAxisSize.min, children: [_t()]),
        ),
      );

  Widget _t() => Text(label,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: selected ? Colors.white : C.ink));
}

class LabeledField extends StatelessWidget {
  final String label;
  final String? hint, error;
  final bool obscure;
  final int lines;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  const LabeledField(
    this.label, {
    this.hint,
    this.error,
    this.obscure = false,
    this.lines = 1,
    this.controller,
    this.keyboardType,
    this.textInputAction,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            obscureText: obscure,
            minLines: lines,
            maxLines: obscure ? 1 : lines,
            decoration: InputDecoration(hintText: hint, errorText: error),
          ),
        ]),
      );
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}

class ReactionCount extends StatelessWidget {
  final IconData icon;
  final int n;
  const ReactionCount(this.icon, this.n, {super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 18, color: C.muted),
        const SizedBox(width: 6),
        Text('$n', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted)),
      ]);
}

/// Lecteur de note vocale (just_audio) pour l'URL d'un signalement.
class VoicePlayer extends StatefulWidget {
  final String url;
  const VoicePlayer({required this.url, super.key});

  @override
  State<VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<VoicePlayer> {
  final _player = AudioPlayer();
  bool _pret = false;
  bool _erreur = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// Charge la note dès l'affichage pour connaître sa durée avant le premier clic.
  Future<void> _charger() async {
    try {
      await _player.setUrl(widget.url);
      _pret = true;
      if (mounted) setState(() {});
    } catch (_) {
      // La lecture réessaiera au clic (voir _basculer).
    }
  }

  Future<void> _basculer() async {
    try {
      if (!_pret) {
        await _player.setUrl(widget.url);
        _pret = true;
      }
      if (_player.playing) {
        await _player.pause();
      } else {
        if (_player.processingState == ProcessingState.completed) await _player.seek(Duration.zero);
        await _player.play();
      }
    } catch (_) {
      if (mounted) setState(() => _erreur = true);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          StreamBuilder<PlayerState>(
            stream: _player.playerStateStream,
            builder: (context, snap) {
              final lecture = snap.data?.playing ?? false;
              final fini = snap.data?.processingState == ProcessingState.completed;
              return IconButton.filled(
                onPressed: _basculer,
                tooltip: 'Écouter la note vocale',
                style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: Icon(lecture && !fini ? Icons.pause : Icons.play_arrow),
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _erreur
                ? const Text('Lecture impossible', style: TextStyle(color: C.muted, fontSize: 13))
                : StreamBuilder<Duration?>(
                    stream: _player.durationStream,
                    builder: (context, durSnap) => StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (context, snap) {
                      final pos = snap.data ?? Duration.zero;
                      final total = durSnap.data ?? _player.duration ?? Duration.zero;
                      final v = total.inMilliseconds == 0 ? 0.0 : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
                      return Row(children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.all(Radius.circular(2)),
                            child: LinearProgressIndicator(
                                value: v, minHeight: 4, backgroundColor: const Color(0xFFD5DBE6), color: C.green),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(_fmt(total == Duration.zero ? pos : total),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted)),
                      ]);
                    },
                  ),
                  ),
          ),
        ]),
      );
}

/// Barre d'écran : bouton retour + titre.
class ScreenBar extends StatelessWidget {
  final String title;
  const ScreenBar(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Row(children: [
          RoundIconButton(Icons.arrow_back, () => Navigator.pop(context), 'Retour'),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
        ]),
      );
}

/// Logo de l'application (assets/images/logo.png).
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo(this.size, {super.key});

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/logo.png', width: size, height: size, semanticLabel: 'Logo Urbanet');
}
