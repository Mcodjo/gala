import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/modals.dart';
import 'game_screen.dart';

Widget chargement<T>(AsyncValue<T> v, Widget Function(T) builder) => v.when(
      data: builder,
      loading: () => const Center(child: CircularProgressIndicator(color: C.lime)),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('$e', style: ts(14, color: C.white), textAlign: TextAlign.center))),
    );

/// Onglet Jouer : etoiles gagnees et choix du langage.
class ParcoursListScreen extends ConsumerWidget {
  const ParcoursListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => chargement(ref.watch(parcoursListProvider), (data) {
        final liste = (data['parcours'] as List).cast<Map<String, dynamic>>();
        final pseudo = ref.watch(progressionProvider).valueOrNull?['joueur']?['pseudo'];
        return ListView(padding: const EdgeInsets.all(24), children: [
          Row(children: [
            Text('codly', style: ts(26, color: C.white)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.ink, width: 3), boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 3))]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const StarIcon(size: 18),
                const SizedBox(width: 4),
                Text('${data['etoiles']} / ${data['etoiles_max']}', style: ts(13)),
              ]),
            ),
          ]),
          const SizedBox(height: 26),
          Text(pseudo == null ? 'Prêt à coder ?' : 'Salut $pseudo,\nprêt à coder ?', style: ts(28, color: C.white)),
          const SizedBox(height: 8),
          Text('Choisis ton langage et continue ton parcours.', style: ts(13, w: FontWeight.w600, color: C.white)),
          const SizedBox(height: 24),
          for (final p in liste) carteParcours(context, ref, p),
        ]);
      });
}

/// Sigle court affiche dans la pastille d'un langage.
String _abrege(String slug, String nom) => const {'javascript': 'JS', 'python': 'PY'}[slug] ?? nom.toUpperCase();

/// Carte d'un langage : progression et etat (ouvert ou verrouille). Un appui ouvre sa carte de niveaux.
Widget carteParcours(BuildContext context, WidgetRef ref, Map<String, dynamic> p, {bool interactive = true}) {
  final debloque = p['debloque'] != false;
  final prerequis = p['prerequis'] as String?;
  final total = (p['niveaux_total'] ?? 0) as int;
  final reussis = (p['niveaux_reussis'] ?? 0) as int;
  final etoiles = (p['etoiles'] ?? 0) as int;
  final progression = total == 0 ? 0.0 : reussis / total;
  return Opacity(
    opacity: debloque ? 1 : .75,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: !interactive
            ? null
            : () {
                if (!debloque) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Termine d\'abord le défi final de ${prerequis ?? 'ce parcours'} pour débloquer ${p['nom']}.')));
                  return;
                }
                ref.read(parcoursActifProvider.notifier).state = p['slug'] as String;
                ref.read(ongletProvider.notifier).state = 1;
              },
        child: ChunkyCard(
          child: Row(children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: debloque ? C.lime : C.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.ink, width: 3)),
              child: Text(_abrege(p['slug'] as String, p['nom'] as String), style: ts(12)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p['nom'] as String, style: ts(17)),
                Text(
                  debloque ? (reussis >= total && total > 0 ? 'Défi final disponible · $etoiles étoiles' : 'Étape ${reussis + 1} sur $total · $etoiles étoiles') : 'Termine le défi final de ${prerequis ?? '…'} pour débloquer',
                  style: ts(11.5, w: FontWeight.w600, color: C.muted),
                ),
                if (debloque)
                  Container(
                    height: 12,
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(color: C.paper, border: Border.all(color: C.ink, width: 2.5), borderRadius: BorderRadius.circular(99)),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(widthFactor: progression, child: Container(decoration: BoxDecoration(color: C.lime, borderRadius: BorderRadius.circular(99)))),
                  ),
              ]),
            ),
            const SizedBox(width: 10),
            if (!debloque) const Icon(Icons.lock, color: C.ink) else if (interactive) Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 3)),
              child: const Icon(Icons.play_arrow_rounded, color: C.ink, size: 22),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// Carte des niveaux d'un parcours.
class ParcoursScreen extends ConsumerWidget {
  const ParcoursScreen({super.key, required this.slug});
  final String slug;

  Future<void> _ouvrir(BuildContext context, WidgetRef ref, Map<String, dynamic> n) async {
    if (n['debloque'] != true) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => RecitScreen(niveau: n)));
    rafraichirProgression(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => chargement(ref.watch(parcoursProvider(slug)), (data) {
        final parcours = data['parcours'] as Map<String, dynamic>;
        final niveaux = (data['niveaux'] as List).cast<Map<String, dynamic>>();
        return ListView(padding: const EdgeInsets.all(24), children: [
          Row(children: [
            Expanded(child: Text(parcours['nom'] as String, style: ts(28, color: C.white))),
            GestureDetector(
              onTap: () => montrerCommentCaMarche(context),
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 3)),
                child: Text('?', style: ts(18)),
              ),
            ),
          ]),
          const SizedBox(height: 18),
          for (final n in niveaux) _noeud(context, ref, n),
        ]);
      });

  Widget _noeud(BuildContext context, WidgetRef ref, Map<String, dynamic> n) {
    final debloque = n['debloque'] == true;
    final etoiles = n['etoiles'] as int;
    final final_ = n['defi_final'] == true;
    return Opacity(
      opacity: debloque ? 1 : .7,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GestureDetector(
          onTap: () => _ouvrir(context, ref, n),
          child: ChunkyCard(
            color: final_ ? C.coral : C.white,
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: !debloque ? C.paper : (etoiles > 0 ? C.lime : C.sky),
                  shape: BoxShape.circle,
                  border: Border.all(color: C.ink, width: 3),
                ),
                child: debloque ? Text(final_ ? '★' : '${n['ordre']}', style: ts(18)) : const Icon(Icons.lock, size: 20, color: C.ink),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(n['titre'] as String, style: ts(14)),
                  const SizedBox(height: 2),
                  Text(
                    final_ ? '10 questions · 3 vies' : (debloque ? (etoiles > 0 ? 'Meilleur score : ${n['meilleur_score']}' : 'À jouer') : 'Verrouillé'),
                    style: ts(11, w: FontWeight.w600, color: final_ ? C.ink : C.muted),
                  ),
                ]),
              ),
              if (!final_) Row(children: [for (var i = 1; i <= 3; i++) StarIcon(on: i <= etoiles, size: 22)]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Recit de la notion puis lancement de la partie.
class RecitScreen extends ConsumerStatefulWidget {
  const RecitScreen({super.key, required this.niveau});
  final Map<String, dynamic> niveau;
  @override
  ConsumerState<RecitScreen> createState() => _RecitScreenState();
}

class _RecitScreenState extends ConsumerState<RecitScreen> {
  bool busy = false;
  String? erreur;

  Future<void> _commencer() async {
    setState(() {
      busy = true;
      erreur = null;
    });
    try {
      final session = await ref.read(apiProvider).post('/niveaux/${widget.niveau['id']}/sessions');
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => GameScreen(session: session)));
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _info(String titre, String texte) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withValues(alpha: .35), width: 3)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: ts(12, color: C.white)),
            Text(texte, style: ts(12, w: FontWeight.w600, color: C.white.withValues(alpha: .8))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final n = widget.niveau;
    return Scaffold(
      backgroundColor: C.violetDeep,
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: C.white, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          ChunkyCard(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('LE RÉCIT', style: ts(11, spacing: 1)),
              const SizedBox(height: 10),
              Text(n['titre'] as String, style: ts(26)),
              const SizedBox(height: 12),
              Text((n['recit'] as String?) ?? '', style: ts(15, w: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 22),
          Row(children: [
            _info('5 questions', 'au hasard parmi 24'),
            const SizedBox(width: 10),
            _info('Objectif', '60 % pour 1 étoile'),
          ]),
          const Spacer(),
          if (erreur != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(erreur!, style: ts(13, color: C.coral))),
          ChunkyButton('Commencer', onPressed: busy ? null : _commencer),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}
