import 'package:flutter/material.dart';
import '../theme.dart';

class ResultScreen extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final etoiles = resume['etoiles'] as int;
    final reussi = resume['reussi'] == true;
    final final_ = niveau['defi_final'] == true;
    final bonnes = resume['bonnes'] as int;
    final total = resume['total'] as int;
    final message = final_
        ? (reussi ? (resume['nouveau_badge'] == true ? 'Badge débloqué !' : 'Défi réussi !') : 'Défi perdu, retente ta chance')
        : (bonnes == total ? 'Aucune erreur, bravo !' : (reussi ? 'Niveau validé' : 'Il faut 60 % pour valider, rejoue !'));
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            const SizedBox(height: 30),
            if (!final_) Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 1; i <= 3; i++) StarIcon(on: i <= etoiles, size: i == 2 ? 64 : 48)]),
            if (final_) Icon(reussi ? Icons.emoji_events : Icons.heart_broken, size: 72, color: reussi ? C.lime : C.coral),
            const SizedBox(height: 22),
            Text('SCORE', style: ts(14, color: C.white, spacing: 3)),
            Text('${resume['score']}', style: ts(64, color: C.white)),
            const SizedBox(height: 22),
            Row(children: [_tuile('$bonnes / $total', 'bonnes réponses'), const SizedBox(width: 14), _tuile(_duree(resume['duree_ms'] as int), 'de jeu')]),
            const SizedBox(height: 26),
            ChunkyButton('Continuer', onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
            const SizedBox(height: 26),
            Text(message, textAlign: TextAlign.center, style: ts(17, color: C.white)),
          ]),
        ),
      ),
    );
  }
}
