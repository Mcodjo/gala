import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api.dart';
import '../state.dart';
import '../theme.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late bool inscription = ref.read(authInscriptionProvider);
  bool busy = false;
  String? erreur;
  final pseudo = TextEditingController();
  final email = TextEditingController();
  final mdp = TextEditingController();

  Future<void> _envoyer() async {
    setState(() {
      busy = true;
      erreur = null;
    });
    try {
      final auth = ref.read(authProvider.notifier);
      if (inscription) {
        await auth.register(pseudo.text.trim(), email.text.trim(), mdp.text);
      } else {
        await auth.login(email.text.trim(), mdp.text);
      }
    } on ApiException catch (e) {
      setState(() => erreur = e.message);
    } catch (_) {
      setState(() => erreur = 'Connexion au serveur impossible.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _champ(String label, TextEditingController c, {bool secret = false, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c,
          obscureText: secret,
          keyboardType: type,
          style: ts(14, w: FontWeight.w600),
          decoration: InputDecoration(
            labelText: label.toUpperCase(),
            labelStyle: ts(11, spacing: 1),
            filled: true,
            fillColor: C.white,
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.ink, width: 3)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: C.violetDeep, width: 3)),
          ),
        ),
      );

  Widget _onglet(String t, bool actif, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: actif ? C.lime : C.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: C.ink, width: 3),
            ),
            child: Text(t.toUpperCase(), style: ts(12, spacing: .6)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 30),
            Center(child: Text('codly', style: ts(44, color: C.white))),
            Center(child: Text('Code. Joue. Progresse.', style: ts(14, w: FontWeight.w600, color: C.white))),
            const SizedBox(height: 32),
            ChunkyCard(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Row(children: [
                  _onglet('Connexion', !inscription, () => setState(() => inscription = false)),
                  const SizedBox(width: 8),
                  _onglet('Inscription', inscription, () => setState(() => inscription = true)),
                ]),
                const SizedBox(height: 18),
                if (inscription) _champ('Pseudo', pseudo),
                _champ('E-mail', email, type: TextInputType.emailAddress),
                _champ('Mot de passe', mdp, secret: true),
                if (erreur != null)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(erreur!, style: ts(12, color: const Color(0xFFD0003A)))),
                ChunkyButton(inscription ? 'Créer mon compte' : 'Se connecter', onPressed: busy ? null : _envoyer),
                const SizedBox(height: 14),
                Text("Ton e-mail n'est jamais affiché dans le classement.", textAlign: TextAlign.center, style: ts(11.5, w: FontWeight.w600, color: C.muted)),
              ]),
            ),
          ]),
        ),
      );
}
