import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/navigation.dart';
import 'package:urbanet/screens/shake.dart';
import 'package:urbanet/services/alerte_service.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/screens/account.dart';
import 'package:urbanet/screens/home.dart';
import 'package:urbanet/screens/map.dart';

/// Barre du bas : Accueil, Carte, bouton central « Signaler », Compte.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int i = 0;
  late final AlerteService _alerte;
  bool _alerteOuverte = false;

  @override
  void initState() {
    super.initState();
    _alerte = ref.read(alerteServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _appliquerSecousse());
  }

  @override
  void dispose() {
    _alerte.arreter();
    super.dispose();
  }

  /// A9 : écoute la secousse uniquement si l'option est active et l'utilisateur connecté.
  void _appliquerSecousse() {
    if (!mounted) return;
    if (ref.read(secousseProvider) && ref.read(estConnecteProvider)) {
      _alerte.demarrer(() async {
        if (_alerteOuverte || !mounted) return;
        _alerteOuverte = true;
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShakeScreen()));
        _alerteOuverte = false;
      });
    } else {
      _alerte.arreter();
    }
  }

  void _create() => ouvrirCreation(context, ref);

  Widget _item(IconData icon, String label, int idx) {
    final on = i == idx;
    final col = on ? C.green : C.muted;
    return InkWell(
      onTap: () => setState(() => i = idx),
      child: SizedBox(
        width: 72,
        height: 60,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: col),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: col)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(secousseProvider, (_, __) => _appliquerSecousse());
    ref.listen<bool>(estConnecteProvider, (_, __) => _appliquerSecousse());
    return Scaffold(
        body: IndexedStack(index: i, children: const [HomeScreen(), MapScreen(), AccountScreen()]),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.line))),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _item(Icons.home_outlined, 'Accueil', 0),
                _item(Icons.map_outlined, 'Carte', 1),
                Transform.translate(
                  offset: const Offset(0, -16),
                  child: Semantics(
                    button: true,
                    label: 'Signaler',
                    child: Material(
                      color: C.yellow,
                      elevation: 6,
                      shadowColor: const Color(0x73F5B800),
                      shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 4)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _create,
                        child: const SizedBox(width: 56, height: 56, child: Icon(Icons.add, color: C.ink, size: 28)),
                      ),
                    ),
                  ),
                ),
                _item(Icons.person_outline, 'Compte', 2),
              ]),
            ),
          ),
        ),
    );
  }
}
