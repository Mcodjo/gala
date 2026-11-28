import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'parcours_screen.dart';

class ClassementScreen extends ConsumerStatefulWidget {
  const ClassementScreen({super.key});
  @override
  ConsumerState<ClassementScreen> createState() => _ClassementScreenState();
}

class _ClassementScreenState extends ConsumerState<ClassementScreen> {
  String periode = 'semaine';
  String? parcours; // null = classement global

  Widget _puce(String id, String label) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => periode = id),
          child: Container(
            height: 42,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: periode == id ? C.lime : C.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: C.ink, width: 3),
              boxShadow: periode == id ? const [BoxShadow(color: C.ink, offset: Offset(0, 3))] : null,
            ),
            child: Text(label.toUpperCase(), style: ts(11, spacing: .5)),
          ),
        ),
      );

  Widget _pastille(String? slug, String label) {
    final actif = parcours == slug;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => parcours = slug),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: actif ? C.lime : C.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.ink, width: 2.5)),
          child: Text(label, style: ts(11)),
        ),
      ),
    );
  }

  Widget _ligne(Map<String, dynamic> l, {bool moi = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ChunkyCard(
          radius: 18,
          color: l['rang'] == 1 ? C.lime : C.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            CircleAvatar(radius: 15, backgroundColor: C.paper, child: Text('${l['rang']}', style: ts(13))),
            const SizedBox(width: 10),
            AvatarCircle(couleur: (l['avatar'] ?? 'sky') as String, taille: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(moi ? '${l['pseudo']} (toi)' : '${l['pseudo']}', style: ts(14)),
                Text('${l['badges']} badge(s)', style: ts(10.5, w: FontWeight.w600, color: C.muted)),
              ]),
            ),
            Text('${l['score']}', style: ts(15)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(classementProvider((periode: periode, parcours: parcours)));
    final langages = ref.watch(parcoursListProvider).valueOrNull?['parcours'] as List? ?? const [];
    return ListView(padding: const EdgeInsets.all(24), children: [
      Center(child: Text('CLASSEMENT', style: ts(26, color: C.white, spacing: 3))),
      const SizedBox(height: 20),
      Row(children: [_puce('semaine', 'Semaine'), _puce('mois', 'Mois'), _puce('tout', 'Tout temps')]),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [_pastille(null, 'Global'), for (final p in langages) _pastille((p as Map)['slug'] as String, p['nom'] as String)]),
      ),
      const SizedBox(height: 18),
      chargement(data, (d) {
        final liste = (d['classement'] as List).cast<Map<String, dynamic>>();
        final moi = d['moi'] as Map<String, dynamic>?;
        if (liste.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: Text("Personne n'a encore joué ici sur cette période.", style: ts(14, color: C.white), textAlign: TextAlign.center));
        return Column(children: [
          for (final l in liste) _ligne(l, moi: moi != null && l['rang'] == moi['rang']),
          if (moi != null && (moi['rang'] as int) > liste.length) _ligne(moi, moi: true),
        ]);
      }),
    ]);
  }
}
