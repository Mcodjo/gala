import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state.dart';
import '../theme.dart';
import '../api.dart';
import '../widgets/avatar.dart';
import 'parcours_screen.dart';

class ProfilScreen extends ConsumerWidget {
  const ProfilScreen({super.key});

  Future<void> _modifier(BuildContext context, WidgetRef ref, Map<String, dynamic> joueur) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditionProfil(pseudoInitial: (joueur['pseudo'] ?? '') as String, avatarInitial: (joueur['avatar'] ?? 'sky') as String),
    );
    rafraichirProgression(ref);
  }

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
              AvatarCircle(couleur: (joueur['avatar'] ?? 'sky') as String, taille: 62),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${joueur['pseudo']}', style: ts(18)),
                Text('${d['score_total']} pts · ${d['parties']} parties', style: ts(12, w: FontWeight.w600, color: C.muted)),
              ])),
              GestureDetector(
                onTap: () => _modifier(context, ref, joueur),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: C.ink, width: 2.5)),
                  child: const Icon(Icons.edit, size: 18, color: C.ink),
                ),
              ),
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

/// Feuille de modification du pseudo et de la couleur d'avatar.
class _EditionProfil extends ConsumerStatefulWidget {
  const _EditionProfil({required this.pseudoInitial, required this.avatarInitial});
  final String pseudoInitial;
  final String avatarInitial;
  @override
  ConsumerState<_EditionProfil> createState() => _EditionProfilState();
}

class _EditionProfilState extends ConsumerState<_EditionProfil> {
  late final pseudo = TextEditingController(text: widget.pseudoInitial);
  late String avatar = widget.avatarInitial;
  bool busy = false;
  String? erreur;

  Future<void> _enregistrer() async {
    setState(() {
      busy = true;
      erreur = null;
    });
    try {
      await ref.read(apiProvider).patch('/joueurs/me', {'pseudo': pseudo.text.trim(), 'avatar': avatar});
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          decoration: const BoxDecoration(
            color: C.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: C.ink, width: 3), left: BorderSide(color: C.ink, width: 3), right: BorderSide(color: C.ink, width: 3)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Text('MODIFIER MON PROFIL', style: ts(18))),
            const SizedBox(height: 18),
            Center(child: AvatarCircle(couleur: avatar, taille: 80)),
            const SizedBox(height: 18),
            ChoixAvatar(valeur: avatar, onChanged: (v) => setState(() => avatar = v)),
            const SizedBox(height: 18),
            Text('PSEUDO', style: ts(11, spacing: 1.2)),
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
            if (erreur != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(erreur!, style: ts(12, color: const Color(0xFFD0003A)))),
            const SizedBox(height: 18),
            ChunkyButton('Enregistrer', onPressed: busy ? null : _enregistrer),
          ]),
        ),
      );
}
