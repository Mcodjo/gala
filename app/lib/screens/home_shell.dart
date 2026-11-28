import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/modals.dart';
import 'classement_screen.dart';
import 'parcours_screen.dart';
import 'profil_screen.dart';

/// Navigation : Jouer / Parcours / Classement / Profil.
/// Au premier lancement : « Comment ça marche ». Ensuite : « Du nouveau » si des parcours sont apparus.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _accueil());
  }

  Future<void> _accueil() async {
    final prefs = ref.read(prefsProvider);
    try {
      final data = await ref.read(parcoursListProvider.future);
      final slugs = (data['parcours'] as List).map((p) => (p as Map)['slug'] as String).toList();
      final noms = {for (final p in data['parcours'] as List) (p as Map)['slug'] as String: p['nom'] as String};
      final vus = prefs.getStringList('parcours_vus');
      await prefs.setStringList('parcours_vus', slugs);
      if (!mounted) return;
      if (vus == null) {
        await montrerCommentCaMarche(context);
        return;
      }
      final nouveaux = slugs.where((s) => !vus.contains(s)).map((s) => noms[s]!).toList();
      if (nouveaux.isNotEmpty) {
        final voir = await montrerDuNouveau(context, nouveaux);
        if (voir && mounted) ref.read(ongletProvider.notifier).state = 0;
      }
    } catch (_) {
      // Pas de reseau : on ne bloque pas l'accueil.
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(ongletProvider);
    final parcoursActif = ref.watch(parcoursActifProvider);
    final pages = [const ParcoursListScreen(), ParcoursScreen(key: ValueKey(parcoursActif), slug: parcoursActif), const ClassementScreen(), const ProfilScreen()];
    return Scaffold(
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: C.white, border: Border(top: BorderSide(color: C.ink, width: 3))),
        child: NavigationBar(
          backgroundColor: C.white,
          indicatorColor: C.sky,
          selectedIndex: index,
          onDestinationSelected: (i) => ref.read(ongletProvider.notifier).state = i,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'Jouer'),
            NavigationDestination(icon: Icon(Icons.route_outlined), selectedIcon: Icon(Icons.route), label: 'Parcours'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Classement'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}
