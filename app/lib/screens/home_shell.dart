import 'package:flutter/material.dart';
import '../theme.dart';
import 'classement_screen.dart';
import 'parcours_screen.dart';
import 'profil_screen.dart';

/// Navigation : Jouer / Parcours / Classement / Profil.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [ParcoursListScreen(), ParcoursScreen(slug: 'html'), ClassementScreen(), ProfilScreen()];
    return Scaffold(
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: C.white, border: Border(top: BorderSide(color: C.ink, width: 3))),
        child: NavigationBar(
          backgroundColor: C.white,
          indicatorColor: C.sky,
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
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
