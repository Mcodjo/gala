import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state.dart';
import '../theme.dart';
import 'parcours_screen.dart';

class ProfilScreen extends ConsumerWidget {
  const ProfilScreen({super.key});

  Future<void> _exporter(BuildContext context, WidgetRef ref) async {
    final data = await ref.read(apiProvider).get('/joueurs/me/export');
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Mes données', style: ts(18)),
        content: SingleChildScrollView(child: SelectableText(const JsonEncoder.withIndent('  ').convert(data), style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
      ),
    );
  }

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Supprimer mon compte ?', style: ts(18)),
        content: const Text('Ton pseudo, tes scores et tes badges seront effacés définitivement.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) await ref.read(authProvider.notifier).deleteAccount();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => chargement(ref.watch(progressionProvider), (d) {
        final joueur = d['joueur'] as Map<String, dynamic>;
        final badges = (d['badges'] as List).cast<Map<String, dynamic>>();
        return ListView(padding: const EdgeInsets.all(24), children: [
          Center(child: Text('PROFIL', style: ts(26, color: C.white, spacing: 3))),
          const SizedBox(height: 20),
          ChunkyCard(
            child: Row(children: [
              const CircleAvatar(radius: 30, backgroundColor: C.sky),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${joueur['pseudo']}', style: ts(18)),
                Text('${d['score_total']} pts · ${d['parties']} parties', style: ts(12, w: FontWeight.w600, color: C.muted)),
              ])),
            ]),
          ),
          const SizedBox(height: 16),
          ChunkyCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MES BADGES', style: ts(12, spacing: 1.2)),
              const SizedBox(height: 12),
              if (badges.isEmpty) Text('Réussis un défi final pour gagner ton premier badge.', style: ts(12, w: FontWeight.w600, color: C.muted)),
              Wrap(spacing: 12, children: [
                for (final b in badges)
                  Container(
                    width: 62,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.lime, shape: BoxShape.circle, border: Border.all(color: C.ink, width: 3)),
                    child: Text('${b['nom']}', style: ts(12)),
                  ),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          ChunkyCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MES DONNÉES', style: ts(12, spacing: 1.2)),
              const SizedBox(height: 6),
              Text("Ton pseudo et tes scores sont visibles dans le classement. Ton e-mail n'est jamais affiché.", style: ts(11.5, w: FontWeight.w600, color: C.muted)),
              const SizedBox(height: 14),
              ChunkyButton('Exporter mes données', tone: Tone.sky, onPressed: () => _exporter(context, ref)),
              const SizedBox(height: 14),
              ChunkyButton('Se déconnecter', tone: Tone.white, onPressed: () => ref.read(authProvider.notifier).logout()),
              const SizedBox(height: 14),
              ChunkyButton('Supprimer mon compte', tone: Tone.coral, onPressed: () => _supprimer(context, ref)),
            ]),
          ),
        ]);
      });
}
