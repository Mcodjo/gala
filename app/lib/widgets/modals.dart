import 'package:flutter/material.dart';
import '../theme.dart';

/// Feuille « Comment ça marche ? ».
Future<void> montrerCommentCaMarche(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CommentCaMarche(),
    );

class _Etape extends StatelessWidget {
  const _Etape(this.n, this.couleur, this.titre, this.texte);
  final int n;
  final Color couleur;
  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: couleur, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2.5)),
            child: Text('$n', style: ts(15)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: ts(14)),
              const SizedBox(height: 2),
              Text(texte, style: ts(12, w: FontWeight.w600, color: C.muted)),
            ]),
          ),
        ]),
      );
}

class _CommentCaMarche extends StatelessWidget {
  const _CommentCaMarche();

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: C.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: C.ink, width: 3), left: BorderSide(color: C.ink, width: 3), right: BorderSide(color: C.ink, width: 3)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 44, height: 6, decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 18),
              Text('COMMENT ÇA MARCHE ?', style: ts(22)),
              const SizedBox(height: 8),
              Text('Apprends un langage, notion après notion.', style: ts(12, w: FontWeight.w600, color: C.muted)),
              const SizedBox(height: 22),
              const _Etape(1, C.sky, 'Lis le récit', 'Chaque notion commence par une courte histoire avec un exemple de code.'),
              const _Etape(2, C.lime, 'Réponds en 20 secondes', 'QCM et code à trous. Plus tu réponds vite, plus tu gagnes de points. Pas de retour arrière.'),
              const _Etape(3, C.sky, 'Gagne des étoiles', '1 étoile dès 60 %, 2 dès 80 % sans indice, 3 à 100 % et en moins de 10 s par question.'),
              const _Etape(4, C.lime, 'Avance sur la carte', 'Une notion réussie (au moins 1 étoile) débloque la suivante.'),
              const _Etape(5, C.coral, 'Relève le défi final', '10 questions sur tout le parcours et 3 vies. Réussis-le pour gagner le badge du langage.'),
              const SizedBox(height: 10),
              ChunkyButton("J'ai compris", onPressed: () => Navigator.pop(context)),
            ]),
          ),
        ),
      );
}

/// Fenêtre « Du nouveau ! » : renvoie true si le joueur veut voir les parcours.
Future<bool> montrerDuNouveau(BuildContext context, List<String> nouveaux) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: ChunkyCard(
            padding: const EdgeInsets.fromLTRB(20, 54, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('DU NOUVEAU !', style: ts(22)),
              const SizedBox(height: 8),
              Text(nouveaux.length == 1 ? 'Un nouveau parcours vous attend.' : '${nouveaux.length} nouveaux parcours vous attendent.', style: ts(13, w: FontWeight.w600, color: C.muted), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: C.paper, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final n in nouveaux)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 2.5)),
                          child: const Icon(Icons.check, size: 13, color: C.ink),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Nouveau parcours : $n', style: ts(12.5, w: FontWeight.w700))),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 18),
              Builder(builder: (ctx) => ChunkyButton('Voir les parcours', onPressed: () => Navigator.pop(ctx, true))),
              Builder(builder: (ctx) => TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Plus tard', style: ts(13)))),
            ]),
          ),
        ),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 3)),
          child: const Icon(Icons.auto_awesome, size: 38, color: C.ink),
        ),
      ]),
    ),
  );
  return r ?? false;
}
