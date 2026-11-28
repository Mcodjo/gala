import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:codly/main.dart';
import 'package:codly/screens/parcours_screen.dart';
import 'package:codly/state.dart';
import 'package:codly/widgets/avatar.dart';

Future<void> lancer(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: const CodlyApp()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("l'onboarding s'ouvre sur l'ecran de bienvenue", (tester) async {
    await lancer(tester);
    expect(find.text('codly'), findsOneWidget);
    expect(find.text('COMMENCER'), findsOneWidget);
    expect(find.text("J'AI DÉJÀ UN COMPTE"), findsOneWidget);
  });

  testWidgets('les trois slides menent a l\'inscription', (tester) async {
    await lancer(tester);
    await tester.tap(find.text('COMMENCER'));
    await tester.pumpAndSettle();
    expect(find.text('Apprends en jouant'), findsOneWidget);
    await tester.tap(find.text('SUIVANT'));
    await tester.pumpAndSettle();
    expect(find.text('Gagne des étoiles'), findsOneWidget);
    await tester.tap(find.text('SUIVANT'));
    await tester.pumpAndSettle();
    expect(find.text('Relève le défi final'), findsOneWidget);
    await tester.tap(find.text("C'EST PARTI"));
    await tester.pumpAndSettle();
    // onglet Inscription actif : le champ pseudo et le bouton de creation de compte sont visibles
    expect(find.text('CRÉER MON COMPTE'), findsOneWidget);
    expect(find.text('PSEUDO'), findsOneWidget);
  });

  testWidgets('« Passer » saute directement a l\'inscription', (tester) async {
    await lancer(tester);
    await tester.tap(find.text('COMMENCER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();
    expect(find.text('CRÉER MON COMPTE'), findsOneWidget);
  });

  testWidgets("« J'ai deja un compte » ouvre la connexion", (tester) async {
    await lancer(tester);
    await tester.tap(find.text("J'AI DÉJÀ UN COMPTE"));
    await tester.pumpAndSettle();
    expect(find.text('SE CONNECTER'), findsOneWidget);
    expect(find.text('PSEUDO'), findsNothing);
  });

  testWidgets('un langage verrouille affiche son prerequis et un cadenas', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(builder: (context, ref, _) => carteParcours(context, ref, {'slug': 'css', 'nom': 'CSS', 'debloque': false, 'prerequis': 'HTML'})),
        ),
      ),
    ));
    expect(find.text('Termine le défi final de HTML pour débloquer'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsOneWidget);
  });

  testWidgets('un langage ouvert affiche etape et etoiles', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => carteParcours(context, ref, {'slug': 'html', 'nom': 'HTML', 'debloque': true, 'niveaux_total': 5, 'niveaux_reussis': 2, 'etoiles': 7}),
          ),
        ),
      ),
    ));
    expect(find.text('Étape 3 sur 5 · 7 étoiles'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNothing);
  });

  test("les couleurs d'avatar correspondent a celles du backend", () {
    expect(avatarCouleurs.keys.toList(), ['sky', 'lime', 'coral', 'violet', 'paper']);
  });
}
