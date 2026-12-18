import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:urbanet/core/theme.dart';
import 'package:urbanet/providers/providers.dart';
import 'package:urbanet/screens/splash.dart';
import 'package:urbanet/services/stockage_securise.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
    authOptions: FlutterAuthClientOptions(localStorage: StockageSecurise()),
  );

  runApp(const ProviderScope(child: UrbanetApp()));
}

class UrbanetApp extends ConsumerWidget {
  const UrbanetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Quand la file d'attente se vide (retour du réseau), l'interface se met à jour toute seule.
    ref.listen<AsyncValue<int>>(syncEvenementsProvider, (_, __) {
      ref.invalidate(enAttenteProvider);
      ref.invalidate(carteProvider);
      ref.read(listeProvider.notifier).rafraichir();
    });

    return MaterialApp(
      title: '${AppConst.appName} – ${AppConst.commune}',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const SplashScreen(),
    );
  }
}
