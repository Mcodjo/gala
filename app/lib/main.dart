import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: const CodlyApp()));
}

class CodlyApp extends ConsumerWidget {
  const CodlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(authProvider);
    final onboardingVu = ref.watch(onboardingVuProvider);
    final etape = ref.watch(etapeProvider);
    final Widget accueil;
    if (token == null) {
      accueil = onboardingVu ? const AuthScreen() : const OnboardingScreen();
    } else {
      accueil = switch (etape) {
        Etape.profil => const ProfilSetupScreen(),
        Etape.premierParcours => const PremierParcoursScreen(),
        Etape.aucune => const HomeShell(),
      };
    }
    return MaterialApp(
      title: 'Codly',
      debugShowCheckedModeBanner: false,
      theme: codlyTheme(),
      home: accueil,
    );
  }
}
