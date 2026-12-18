import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/format.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/models/signalement.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/widgets/common.dart';

class ReportCard extends ConsumerWidget {
  final Signalement r;
  final VoidCallback onTap;
  const ReportCard(this.r, {required this.onTap, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libelle = ref.watch(typeLibelleProvider(r.type));
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Material(
        color: Colors.white,
        elevation: 1,
        shadowColor: const Color(0x330E1726),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              PhotoSlot(height: 190, url: r.photoUrl, integrale: true),
              Positioned(left: 12, top: 12, child: UrgencePill(r.urgence)),
              Positioned(right: 12, top: 12, child: StatusPill(r.statut)),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '$libelle${r.serviceNom == null ? '' : ' · ${r.serviceNom}'}'.toUpperCase(),
                  style: const TextStyle(fontSize: 11, letterSpacing: .6, fontWeight: FontWeight.w700, color: C.muted),
                ),
                const SizedBox(height: 2),
                Text(r.titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3)),
                const SizedBox(height: 2),
                Text(
                  '${tempsRelatif(r.createdAt)}${r.enDeplacement ? ' · en déplacement' : ''}',
                  style: const TextStyle(fontSize: 13, color: C.muted),
                ),
                const Padding(padding: EdgeInsets.only(top: 10), child: Divider(height: 1, color: Color(0xFFEDF0F4))),
                const SizedBox(height: 10),
                Row(children: [
                  ReactionCount(Icons.thumb_up_outlined, r.nbAime),
                  const SizedBox(width: 18),
                  ReactionCount(Icons.thumb_down_outlined, r.nbNaimePas),
                  const SizedBox(width: 18),
                  ReactionCount(Icons.arrow_upward, r.nbInsiste),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
