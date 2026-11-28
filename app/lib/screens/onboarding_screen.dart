import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'parcours_screen.dart';

/// Cercles concentriques decoratifs du fond.
class _Cercles extends StatelessWidget {
  const _Cercles({required this.tailles, this.haut = 80});
  final List<double> tailles;
  final double haut;
  @override
  Widget build(BuildContext context) => Stack(children: [
        for (final t in tailles)
          Positioned(
            left: (MediaQuery.sizeOf(context).width - t) / 2,
            top: haut + (tailles.first - t) / 2,
            child: Container(width: t, height: t, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .14), width: 3))),
          ),
      ]);
}

/// Ecran de bienvenue puis trois slides, affiches une seule fois avant la connexion.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final controller = PageController();
  int page = 0; // 0 = bienvenue, 1 a 3 = slides

  void _aller(int p) {
    controller.animateToPage(p, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  void _terminer({required bool inscription}) => ref.read(onboardingVuProvider.notifier).terminer(inscription: inscription);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: PageView(
            controller: controller,
            onPageChanged: (p) => setState(() => page = p),
            children: [
              _Bienvenue(onCommencer: () => _aller(1), onCompte: () => _terminer(inscription: false)),
              _Slide(
                index: 0,
                titre: 'Apprends en jouant',
                texte: "Des questions courtes sur HTML, CSS, JavaScript, PHP, SQL et Python. Une petite histoire, un exemple de code, puis c'est à toi.",
                illustration: const _IllustrationQuestions(),
                bouton: 'Suivant',
                onSuivant: () => _aller(2),
                onPasser: () => _terminer(inscription: true),
              ),
              _Slide(
                index: 1,
                titre: 'Gagne des étoiles',
                texte: 'Plus tu réponds juste et vite, plus tu marques de points. 1 étoile dès 60 % de bonnes réponses, 3 étoiles à 100 %.',
                illustration: const _IllustrationEtoiles(),
                bouton: 'Suivant',
                onSuivant: () => _aller(3),
                onPasser: () => _terminer(inscription: true),
              ),
              _Slide(
                index: 2,
                titre: 'Relève le défi final',
                texte: '10 questions, 3 vies. Réussis-le pour gagner le badge du langage et débloquer le suivant. Compare-toi aux autres dans le classement.',
                illustration: const _IllustrationDefi(),
                bouton: "C'est parti",
                onSuivant: () => _terminer(inscription: true),
                onPasser: null,
              ),
            ],
          ),
        ),
      );
}

class _Bienvenue extends StatelessWidget {
  const _Bienvenue({required this.onCommencer, required this.onCompte});
  final VoidCallback onCommencer;
  final VoidCallback onCompte;

  @override
  Widget build(BuildContext context) => Stack(children: [
        const _Cercles(tailles: [520, 360, 200], haut: 40),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(flex: 3),
            const _Symbole(taille: 150, couleur: Colors.white),
            const SizedBox(height: 6),
            Text('codly', style: ts(46, color: C.white)),
            Text('Code. Joue. Progresse.', style: ts(15, w: FontWeight.w700, color: C.white, spacing: .9)),
            const Spacer(flex: 4),
            ChunkyButton('Commencer', onPressed: onCommencer),
            const SizedBox(height: 16),
            ChunkyButton("J'ai déjà un compte", tone: Tone.white, onPressed: onCompte),
            const SizedBox(height: 12),
          ]),
        ),
      ]);
}

/// Le symbole Level Rings dessine en Flutter : deux anneaux en C autour d'un point.
class _Symbole extends StatelessWidget {
  const _Symbole({required this.taille, required this.couleur, this.point = C.lime});
  final double taille;
  final Color couleur;
  final Color point;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(taille, taille), painter: _SymbolePainter(couleur, point));
}

class _SymbolePainter extends CustomPainter {
  _SymbolePainter(this.couleur, this.point);
  final Color couleur;
  final Color point;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 256;
    final centre = Offset(122 * k, 128 * k);
    void anneau(double rExt, double rInt) {
      // ouverture de 80 degres sur la droite (de -40 a +40)
      final milieu = (rExt + rInt) / 2 * k;
      final paint = Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = (rExt - rInt) * k;
      const depart = 0.6981317; // 40 degres en radians
      const balayage = 6.2831853 - 2 * depart;
      canvas.drawArc(Rect.fromCircle(center: centre, radius: milieu), depart, balayage, false, paint);
    }

    anneau(104, 82);
    anneau(68, 46);
    canvas.drawCircle(centre, 20 * k, Paint()..color = point);
  }

  @override
  bool shouldRepaint(covariant _SymbolePainter old) => old.couleur != couleur || old.point != point;
}

class _Slide extends StatelessWidget {
  const _Slide({required this.index, required this.titre, required this.texte, required this.illustration, required this.bouton, required this.onSuivant, required this.onPasser});
  final int index;
  final String titre;
  final String texte;
  final Widget illustration;
  final String bouton;
  final VoidCallback onSuivant;
  final VoidCallback? onPasser;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: onPasser == null ? const SizedBox(height: 48) : TextButton(onPressed: onPasser, child: Text('Passer', style: ts(13, color: C.white))),
          ),
          Expanded(flex: 5, child: Center(child: illustration)),
          Text(titre, textAlign: TextAlign.center, style: ts(28, color: C.white)),
          const SizedBox(height: 12),
          Text(texte, textAlign: TextAlign.center, style: ts(14, w: FontWeight.w600, color: C.white)),
          const Spacer(),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == index ? 28 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: i == index ? C.lime : C.white.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: C.ink, width: 2.5),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          ChunkyButton(bouton, onPressed: onSuivant),
        ]),
      );
}

class _IllustrationQuestions extends StatelessWidget {
  const _IllustrationQuestions();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 330,
        height: 330,
        child: Stack(children: [
          Positioned(
            left: 0,
            top: 20,
            child: Transform.rotate(
              angle: -.07,
              child: Container(
                width: 220,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(20)),
                child: const Text('<h1>Mon site</h1>\n<____>Salut</p>', style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.7, color: C.white)),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 100,
            child: Transform.rotate(
              angle: .05,
              child: SizedBox(
                width: 200,
                child: ChunkyCard(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Quelle balise ?', style: ts(13)),
                    const SizedBox(height: 10),
                    for (final (i, c) in ['p', 'para', 'text'].indexed)
                      Container(
                        height: 40,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(color: i == 0 ? C.lime : C.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.ink, width: 3)),
                        child: Text(c, style: ts(12, w: FontWeight.w700)),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
}

class _IllustrationEtoiles extends StatelessWidget {
  const _IllustrationEtoiles();
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          StarIcon(size: 56),
          SizedBox(width: 10),
          StarIcon(size: 96),
          SizedBox(width: 10),
          StarIcon(on: false, size: 56),
        ]),
        const SizedBox(height: 30),
        SizedBox(
          width: 280,
          child: ChunkyCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Score', style: ts(12)), Text('1 840', style: ts(12))]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(color: C.paper, border: Border.all(color: C.ink, width: 3), borderRadius: BorderRadius.circular(99)),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(widthFactor: .78, child: Container(color: C.lime)),
                ),
              ),
              const SizedBox(height: 8),
              Text('8 bonnes réponses sur 10 : 2 étoiles', style: ts(11, w: FontWeight.w600, color: C.muted)),
            ]),
          ),
        ),
      ]);
}

class _IllustrationDefi extends StatelessWidget {
  const _IllustrationDefi();
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 170,
          height: 170,
          decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 4), boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 8))]),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const _Symbole(taille: 56, couleur: C.ink, point: C.violet),
            Text('HTML', style: ts(26)),
          ]),
        ),
        const SizedBox(height: 22),
        Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < 3; i++) const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.favorite, color: C.coral, size: 30))]),
      ]);
}

/// Etape 5 : couleur d'avatar et pseudo, juste apres l'inscription.
class ProfilSetupScreen extends ConsumerStatefulWidget {
  const ProfilSetupScreen({super.key});
  @override
  ConsumerState<ProfilSetupScreen> createState() => _ProfilSetupScreenState();
}

class _ProfilSetupScreenState extends ConsumerState<ProfilSetupScreen> {
  final pseudo = TextEditingController();
  String avatar = 'sky';
  bool busy = false;
  String? erreur;

  @override
  void initState() {
    super.initState();
    // pre-remplit avec le pseudo choisi a l'inscription
    ref.read(apiProvider).get('/joueurs/me/progression').then((d) {
      if (!mounted) return;
      final j = d['joueur'] as Map;
      setState(() {
        pseudo.text = (j['pseudo'] ?? '') as String;
        avatar = (j['avatar'] ?? 'sky') as String;
      });
    }).catchError((_) {});
  }

  Future<void> _valider() async {
    setState(() {
      busy = true;
      erreur = null;
    });
    try {
      await ref.read(apiProvider).patch('/joueurs/me', {'pseudo': pseudo.text.trim(), 'avatar': avatar});
      ref.read(etapeProvider.notifier).state = Etape.premierParcours;
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    } catch (_) {
      setState(() => erreur = 'Connexion au serveur impossible.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 24),
            Center(child: Text('DERNIÈRE ÉTAPE', style: ts(13, color: C.white, spacing: 2))),
            const SizedBox(height: 8),
            Center(child: Text('Crée ton profil', style: ts(30, color: C.white))),
            const SizedBox(height: 28),
            ChunkyCard(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: AvatarCircle(couleur: avatar, taille: 96)),
                const SizedBox(height: 22),
                Text('CHOISIS TA COULEUR', style: ts(11, spacing: 1.2)),
                const SizedBox(height: 10),
                ChoixAvatar(valeur: avatar, onChanged: (v) => setState(() => avatar = v)),
                const SizedBox(height: 22),
                Text('TON PSEUDO', style: ts(11, spacing: 1.2)),
                const SizedBox(height: 8),
                TextField(
                  controller: pseudo,
                  maxLength: 20,
                  style: ts(15, w: FontWeight.w700),
                  decoration: InputDecoration(
                    counterText: '',
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.ink, width: 3)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.violetDeep, width: 3)),
                  ),
                ),
                const SizedBox(height: 10),
                Text("Ton pseudo est visible dans le classement. Ton e-mail ne l'est jamais. 3 à 20 caractères : lettres, chiffres, _ et point.", style: ts(11.5, w: FontWeight.w600, color: C.muted)),
                if (erreur != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(erreur!, style: ts(12, color: const Color(0xFFD0003A)))),
              ]),
            ),
            const SizedBox(height: 24),
            ChunkyButton('Valider', onPressed: busy ? null : _valider),
          ]),
        ),
      );
}

/// Etape 6 : le premier parcours (HTML) est ouvert, les suivants sont verrouilles.
class PremierParcoursScreen extends ConsumerWidget {
  const PremierParcoursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liste = ref.watch(parcoursListProvider);
    final prog = ref.watch(progressionProvider);
    final pseudo = prog.valueOrNull?['joueur']?['pseudo'] ?? '';
    return Scaffold(
      body: SafeArea(
        child: chargement(liste, (data) {
          final parcours = (data['parcours'] as List).cast<Map<String, dynamic>>();
          final premier = parcours.first;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const SizedBox(height: 24),
              Text('Bienvenue,\n$pseudo !', textAlign: TextAlign.center, style: ts(30, color: C.white)),
              const SizedBox(height: 12),
              Text('Tout commence par ${premier['nom']}. Réussis son défi final pour débloquer ${parcours.length > 1 ? parcours[1]['nom'] : 'la suite'}, puis les autres langages.', textAlign: TextAlign.center, style: ts(14, w: FontWeight.w600, color: C.white)),
              const SizedBox(height: 28),
              for (final p in parcours.take(3)) carteParcours(context, ref, p, interactive: false),
              const Spacer(),
              ChunkyButton('Commencer ${premier['nom']}', onPressed: () => _commencer(ref, parcours)),
              const SizedBox(height: 12),
            ]),
          );
        }),
      ),
    );
  }

  Future<void> _commencer(WidgetRef ref, List<Map<String, dynamic>> parcours) async {
    // les fenetres d'accueil ne se rejouent pas apres l'onboarding
    await ref.read(prefsProvider).setStringList('parcours_vus', parcours.map((p) => p['slug'] as String).toList());
    ref.read(parcoursActifProvider.notifier).state = parcours.first['slug'] as String;
    ref.read(ongletProvider.notifier).state = 1;
    ref.read(etapeProvider.notifier).state = Etape.aucune;
  }
}
