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

/// Onglet Jouer : choix du langage.
class ParcoursListScreen extends ConsumerWidget {
  const ParcoursListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => chargement(ref.watch(parcoursListProvider), (data) {
        final liste = (data['parcours'] as List).cast<Map<String, dynamic>>();
        return ListView(padding: const EdgeInsets.all(24), children: [
          Text('Prêt à coder ?', style: ts(28, color: C.white)),
          const SizedBox(height: 6),
          Text('Choisis ton langage et continue ton parcours.', style: ts(13, w: FontWeight.w600, color: C.white)),
          const SizedBox(height: 22),
          for (final p in liste) _carteParcours(context, p),
        ]);
      });
}

Widget _carteParcours(BuildContext context, Map<String, dynamic> p) {
  final debloque = p['debloque'] != false;
  final prerequis = p['prerequis'] as String?;
  return Opacity(
    opacity: debloque ? 1 : .75,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          if (!debloque) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Termine d\'abord le défi final de ${prerequis ?? 'ce parcours'} pour débloquer ${p['nom']}.')));
            return;
          }
          Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(body: SafeArea(child: ParcoursScreen(slug: p['slug'] as String, retour: true)))));
        },
        child: ChunkyCard(
          child: Row(children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: debloque ? C.lime : C.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.ink, width: 3)),
              child: Text(p['nom'] as String, style: ts(13)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p['nom'] as String, style: ts(17)),
                Text(debloque ? '${p['niveaux']} étapes' : 'Termine le défi final de ${prerequis ?? '…'} pour débloquer', style: ts(11.5, w: FontWeight.w600, color: C.muted)),
              ]),
            ),
            if (!debloque) const Icon(Icons.lock, color: C.ink),
          ]),
        ),
      ),
    ),
  );
}

/// Carte des niveaux d'un parcours.
class ParcoursScreen extends ConsumerWidget {
  const ParcoursScreen({super.key, required this.slug, this.retour = false});
  final String slug;
  final bool retour;

  Future<void> _ouvrir(BuildContext context, WidgetRef ref, Map<String, dynamic> n) async {
    if (n['debloque'] != true) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => RecitScreen(niveau: n)));
    ref.invalidate(parcoursProvider(slug));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => chargement(ref.watch(parcoursProvider(slug)), (data) {
        final parcours = data['parcours'] as Map<String, dynamic>;
        final niveaux = (data['niveaux'] as List).cast<Map<String, dynamic>>();
        return ListView(padding: const EdgeInsets.all(24), children: [
          Row(children: [
            if (retour) IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: C.white)),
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
          const Spacer(),
          if (erreur != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(erreur!, style: ts(13, color: C.coral))),
          ChunkyButton('Commencer', onPressed: busy ? null : _commencer),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}
