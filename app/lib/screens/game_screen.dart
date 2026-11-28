import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api.dart';
import '../state.dart';
import '../theme.dart';
import 'result_screen.dart';

/// Une partie : chrono serveur-verifie, pas de retour arriere, score calcule par le serveur.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, required this.session});
  final Map<String, dynamic> session;
  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final List<Map<String, dynamic>> questions =
      (widget.session['questions'] as List).cast<Map<String, dynamic>>();
  late final int limite = widget.session['temps_limite_s'] as int;
  late int? vies = widget.session['vies'] as int?;
  int index = 0;
  late int restant = limite;
  final chrono = Stopwatch();
  Timer? timer;
  Map<String, dynamic>? retour; // reponse du serveur apres un choix
  int? choisi;
  Set<int> elimines = {};
  bool indicePris = false;
  bool busy = false;
  String? erreur;

  int get sessionId => widget.session['session_id'] as int;
  Map<String, dynamic> get q => questions[index];

  @override
  void initState() {
    super.initState();
    _demarrerQuestion();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _demarrerQuestion() {
    retour = null;
    choisi = null;
    elimines = {};
    indicePris = false;
    restant = limite;
    chrono
      ..reset()
      ..start();
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (retour != null) return;
      setState(
          () => restant = (limite - chrono.elapsed.inSeconds).clamp(0, limite));
      if (restant == 0) _repondre(null);
    });
  }

  Future<void> _repondre(int? choixId) async {
    if (busy || retour != null) return;
    chrono.stop();
    timer?.cancel();
    setState(() {
      busy = true;
      choisi = choixId;
      erreur = null;
    });
    try {
      final r =
          await ref.read(apiProvider).post('/sessions/$sessionId/reponses', {
        'question_id': q['id'],
        'choix_id': choixId,
        'temps_ms': chrono.elapsedMilliseconds,
      });
      setState(() {
        retour = r;
        vies = r['vies'] as int?;
      });
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _indice() async {
    if (indicePris || retour != null) return;
    try {
      final r = await ref
          .read(apiProvider)
          .post('/sessions/$sessionId/indice', {'question_id': q['id']});
      setState(() {
        indicePris = true;
        elimines = (r['elimines'] as List).cast<int>().toSet();
        vies = r['vies'] as int?;
      });
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    }
  }

  void _suivant() {
    final r = retour!;
    if (r['terminee'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => ResultScreen(
                resume: Map<String, dynamic>.from(r['resume'] as Map),
                niveau: Map<String, dynamic>.from(
                    widget.session['niveau'] as Map))),
      );
      return;
    }
    setState(() => index++);
    _demarrerQuestion();
  }

  /// Pastille de points dans l'en-tete : verte si bonne reponse, rose sinon.
  Widget _pastillePoints() {
    final ok = retour!['correcte'] == true;
    final points = retour!['points'] as int;
    final texte = ok
        ? '+$points pts'
        : (retour!['hors_temps'] == true ? 'Temps écoulé' : '0 pt');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
          color: ok ? C.lime : C.coral,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: C.ink, width: 2.5)),
      child: Text(texte, style: ts(12)),
    );
  }

  /// « Bien joué, en 6 s » apres une bonne reponse, « Pourquoi ? » sinon.
  String _libelleExplication() {
    if (retour!['correcte'] != true) return 'Pourquoi ?';
    final secondes = (chrono.elapsedMilliseconds / 1000).round();
    return 'Bien joué, en $secondes s';
  }

  Color _couleurChoix(int id) {
    final r = retour;
    if (r == null) return C.white;
    if (id == r['bonne_reponse']) return C.lime;
    if (id == choisi) return C.coral;
    return C.white;
  }

  @override
  Widget build(BuildContext context) {
    final code = q['code'] as String?;
    final choix = (q['choix'] as List).cast<Map<String, dynamic>>();
    return Scaffold(
      backgroundColor: C.violetDeep,
      body: SafeArea(
        child: Column(children: [
          Expanded(
              child: ListView(padding: const EdgeInsets.all(24), children: [
            Row(children: [
              Expanded(
                  child: Text(
                      '${(q['categorie'] ?? '').toString().toUpperCase()} · ${index + 1}/${questions.length}',
                      style: ts(12, color: C.white, spacing: 1))),
              if (retour != null) _pastillePoints(),
              if (vies != null) ...[
                const SizedBox(width: 10),
                Row(children: [
                  for (var i = 0; i < 3; i++)
                    Icon(Icons.favorite,
                        color:
                            i < vies! ? C.coral : C.white.withValues(alpha: .3),
                        size: 24)
                ]),
              ],
            ]),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Container(
                height: 18,
                decoration: BoxDecoration(
                    border: Border.all(color: C.ink, width: 3),
                    borderRadius: BorderRadius.circular(99),
                    color: C.violet),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                    widthFactor:
                        (index + (retour != null ? 1 : 0)) / questions.length,
                    child: Container(color: C.lime)),
              ),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: restant <= 5 ? C.coral : C.lime,
                    shape: BoxShape.circle,
                    border: Border.all(color: C.ink, width: 3)),
                child: Text('$restant', style: ts(24)),
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: Text('secondes restantes\nPas de retour arrière',
                      style: ts(12, w: FontWeight.w700, color: C.white))),
            ]),
            const SizedBox(height: 18),
            ChunkyCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q['enonce'] as String, style: ts(18)),
                    if (code != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: C.ink,
                            borderRadius: BorderRadius.circular(18)),
                        child: Text(code,
                            style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13.5,
                                height: 1.6,
                                color: C.white)),
                      ),
                    ],
                  ]),
            ),
            const SizedBox(height: 20),
            for (final c in choix)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Opacity(
                  opacity: elimines.contains(c['id']) ? .3 : 1,
                  child: GestureDetector(
                    onTap: (retour != null || elimines.contains(c['id']))
                        ? null
                        : () => _repondre(c['id'] as int),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: _couleurChoix(c['id'] as int),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: C.ink, width: 3),
                        boxShadow: const [
                          BoxShadow(color: C.ink, offset: Offset(0, 5))
                        ],
                      ),
                      child: Text(c['label'] as String,
                          style: ts(14, w: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            if (erreur != null) Text(erreur!, style: ts(13, color: C.coral)),
            if (retour == null)
              TextButton(
                onPressed: indicePris ? null : _indice,
                child: Text(
                    vies != null
                        ? 'Indice : coûte 1 vie'
                        : 'Indice : points divisés par 2',
                    style: ts(12, w: FontWeight.w600, color: C.white)),
              )
            else ...[
              ChunkyCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_libelleExplication().toUpperCase(),
                          style: ts(12, color: C.violet, spacing: 1.2)),
                      const SizedBox(height: 6),
                      Text((retour!['explication'] as String?) ?? '',
                          style: ts(14, w: FontWeight.w600)),
                    ]),
              ),
            ],
          ])),
          // le bouton reste visible meme quand l'explication est longue
          if (retour != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: ChunkyButton(
                  retour!['terminee'] == true
                      ? 'Voir le résultat'
                      : 'Question suivante',
                  onPressed: _suivant),
            ),
        ]),
      ),
    );
  }
}
