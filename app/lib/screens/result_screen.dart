import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state.dart';
import '../theme.dart';

/// Resultat d'une partie : niveau normal, defi final reussi (badge) ou defi final perdu.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.resume, required this.niveau});
  final Map<String, dynamic> resume;
  final Map<String, dynamic> niveau;

  Widget _tuile(String valeur, String legende) => Expanded(
        child: ChunkyCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(children: [
            Text(valeur, style: ts(22)),
            const SizedBox(height: 4),
            Text(legende, style: ts(11, w: FontWeight.w600, color: C.muted)),
          ]),
        ),
      );

  String _duree(int ms) {
    final s = ms ~/ 1000;
    return s >= 60 ? '${s ~/ 60} min ${s % 60} s' : '$s s';
  }

  /// Revient a l'accueil en rafraichissant etoiles, deblocages et classement.
  void _retour(BuildContext context, WidgetRef ref, {int? onglet, String? parcours}) {
    rafraichirProgression(ref);
    if (parcours != null) ref.read(parcoursActifProvider.notifier).state = parcours;
    if (onglet != null) ref.read(ongletProvider.notifier).state = onglet;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final final_ = niveau['defi_final'] == true;
    final reussi = resume['reussi'] == true;
    if (final_) return reussi ? _defiReussi(context, ref) : _defiPerdu(context, ref);
    return _niveau(context, ref);
  }

  Widget _niveau(BuildContext context, WidgetRef ref) {
    final etoiles = resume['etoiles'] as int;
    final reussi = resume['reussi'] == true;
    final bonnes = resume['bonnes'] as int;
    final total = resume['total'] as int;
    final message = bonnes == total ? 'Aucune erreur, bravo !' : (reussi ? 'Niveau validé' : 'Il faut 60 % pour valider, rejoue !');
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            const SizedBox(height: 30),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 1; i <= 3; i++) StarIcon(on: i <= etoiles, size: i == 2 ? 64 : 48)]),
            const SizedBox(height: 22),
            Text('SCORE', style: ts(14, color: C.white, spacing: 3)),
            Text('${resume['score']}', style: ts(64, color: C.white)),
            const SizedBox(height: 22),
            Row(children: [_tuile('$bonnes / $total', 'bonnes réponses'), const SizedBox(width: 14), _tuile(_duree(resume['duree_ms'] as int), 'de jeu')]),
            const SizedBox(height: 26),
            ChunkyButton('Continuer', onPressed: () => _retour(context, ref)),
            const SizedBox(height: 26),
            Text(message, textAlign: TextAlign.center, style: ts(17, color: C.white)),
          ]),
        ),
      ),
    );
  }

  Widget _defiReussi(BuildContext context, WidgetRef ref) {
    final nom = (niveau['parcours'] ?? '') as String;
    final slug = niveau['parcours_slug'] as String?;
    final bonnes = resume['bonnes'] as int;
    final total = resume['total'] as int;
    final vies = resume['vies'] as int?;
    final rang = resume['rang_semaine'];
    final nouveau = resume['nouveau_badge'] == true;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const SizedBox(height: 24),
            Text('DÉFI FINAL RÉUSSI', style: ts(13, color: C.white, spacing: 2.5)),
            const SizedBox(height: 26),
            Container(
              width: 180,
              height: 180,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 4), boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 8))]),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.emoji_events, size: 56, color: C.ink),
                Text(nom, style: ts(28)),
              ]),
            ),
            const SizedBox(height: 26),
            Text(nouveau ? 'Badge $nom\ndébloqué' : 'Défi $nom\nréussi', textAlign: TextAlign.center, style: ts(26, color: C.white)),
            const SizedBox(height: 10),
            Text('$bonnes bonnes réponses sur $total${vies != null ? '\nIl te reste $vies vie${vies > 1 ? 's' : ''} sur 3' : ''}', textAlign: TextAlign.center, style: ts(13, w: FontWeight.w600, color: C.white)),
            const SizedBox(height: 22),
            Row(children: [_tuile('${resume['score']}', 'score du défi'), const SizedBox(width: 14), _tuile(rang == null ? '–' : 'rang $rang', 'cette semaine')]),
            const Spacer(),
            ChunkyButton('Voir le classement', onPressed: () => _retour(context, ref, onglet: 2)),
            const SizedBox(height: 14),
            ChunkyButton('Choisir un autre langage', tone: Tone.white, onPressed: () => _retour(context, ref, onglet: 0, parcours: slug)),
          ]),
        ),
      ),
    );
  }

  Widget _defiPerdu(BuildContext context, WidgetRef ref) {
    final nom = (niveau['parcours'] ?? '') as String;
    final slug = niveau['parcours_slug'] as String?;
    final bonnes = resume['bonnes'] as int;
    final total = resume['total'] as int;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const SizedBox(height: 24),
            Text('DÉFI FINAL PERDU', style: ts(13, color: C.white, spacing: 2.5)),
            const SizedBox(height: 26),
            Container(
              width: 180,
              height: 180,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.coral, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 4), boxShadow: const [BoxShadow(color: C.ink, offset: Offset(0, 8))]),
              child: const Icon(Icons.heart_broken, size: 80, color: C.ink),
            ),
            const SizedBox(height: 26),
            Text('Plus de vies', textAlign: TextAlign.center, style: ts(26, color: C.white)),
            const SizedBox(height: 10),
            Text('Révise les notions de $nom puis retente ta chance.\nChaque tentative pose des questions différentes.', textAlign: TextAlign.center, style: ts(13, w: FontWeight.w600, color: C.white)),
            const SizedBox(height: 22),
            Row(children: [_tuile('${resume['score']}', 'score du défi'), const SizedBox(width: 14), _tuile('$bonnes / $total', 'bonnes réponses')]),
            const Spacer(),
            ChunkyButton('Revoir le parcours', onPressed: () => _retour(context, ref, onglet: 1, parcours: slug)),
            const SizedBox(height: 14),
            ChunkyButton('Fermer', tone: Tone.white, onPressed: () => _retour(context, ref)),
          ]),
        ),
      ),
    );
  }
}
