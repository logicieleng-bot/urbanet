import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/login.dart';
import 'package:urbanet/screens/shell.dart';
import 'package:urbanet/widgets/common.dart';

/// Écran de démarrage : logo animé pendant l'initialisation, puis accueil ou connexion.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _logo;
  late final Animation<double> _fondu;
  late final Animation<double> _texte;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
    _logo = CurvedAnimation(parent: _ctrl, curve: const Interval(0, .6, curve: Curves.easeOutBack));
    _fondu = CurvedAnimation(parent: _ctrl, curve: const Interval(0, .5, curve: Curves.easeIn));
    _texte = CurvedAnimation(parent: _ctrl, curve: const Interval(.5, 1, curve: Curves.easeIn));
    _demarrer();
  }

  Future<void> _demarrer() async {
    // Démarre la synchronisation hors ligne et précharge types + première page.
    ref.read(syncServiceProvider).demarrer();
    ref.read(typesProvider);
    ref.read(listeProvider);

    await Future<void>.delayed(const Duration(milliseconds: 2000));
    if (!mounted) return;
    final connecte = ref.read(estConnecteProvider);
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => connecte ? const Shell() : const LoginScreen(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.green, C.deepGreen]),
          ),
          child: SafeArea(
            child: Column(children: [
              const Spacer(flex: 3),
              ScaleTransition(
                scale: Tween<double>(begin: .7, end: 1).animate(_logo),
                child: FadeTransition(opacity: _fondu, child: const AppLogo(160)),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _texte,
                child: const Column(children: [
                  Text(AppConst.appName,
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: .5)),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(AppConst.slogan,
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.4, color: Color(0xE0FFFFFF))),
                  ),
                ]),
              ),
              const Spacer(flex: 3),
              FadeTransition(
                opacity: _texte,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 28),
                  child: Column(children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: C.yellow),
                    ),
                    SizedBox(height: 14),
                    Text('Commune de ${AppConst.commune}', style: TextStyle(fontSize: 13, color: Color(0xB3FFFFFF))),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}
