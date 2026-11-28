import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('override dans main'));

/// Jeton Sanctum du joueur connecte (null = deconnecte).
class AuthNotifier extends Notifier<String?> {
  @override
  String? build() => ref.read(prefsProvider).getString('token');

  Future<void> _save(Map<String, dynamic> r) async {
    await ref.read(prefsProvider).setString('token', r['token'] as String);
    state = r['token'] as String;
  }

  Future<void> login(String email, String password) async =>
      _save(await Api(null).post('/login', {'email': email, 'password': password}));

  Future<void> register(String pseudo, String email, String password) async {
    final r = await Api(null).post('/register', {'pseudo': pseudo, 'email': email, 'password': password});
    ref.read(etapeProvider.notifier).state = Etape.profil; // apres l'inscription : profil puis premier parcours
    await _save(r);
  }

  Future<void> logout() async {
    try {
      await ref.read(apiProvider).post('/logout');
    } catch (_) {}
    await ref.read(prefsProvider).remove('token');
    state = null;
  }

  Future<void> deleteAccount() async {
    await ref.read(apiProvider).delete('/joueurs/me');
    await ref.read(prefsProvider).remove('token');
    state = null;
  }
}

final authProvider = NotifierProvider<AuthNotifier, String?>(AuthNotifier.new);
final apiProvider = Provider<Api>((ref) => Api(ref.watch(authProvider)));

final parcoursListProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ref.watch(apiProvider).get('/parcours'));

final parcoursProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, slug) => ref.watch(apiProvider).get('/parcours/$slug'));

/// Parametres du classement : periode (semaine, mois, tout) et langage (null = global).
typedef ClassementFiltre = ({String periode, String? parcours});

final classementProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, ClassementFiltre>((ref, f) =>
    ref.watch(apiProvider).get('/classement', {'periode': f.periode, if (f.parcours != null) 'parcours': f.parcours!}));

final progressionProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ref.watch(apiProvider).get('/joueurs/me/progression'));

/// Onboarding : slides de bienvenue deja vues ?
class OnboardingVuNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(prefsProvider).getBool('onboarding_vu') ?? false;

  Future<void> terminer({required bool inscription}) async {
    ref.read(authInscriptionProvider.notifier).state = inscription;
    await ref.read(prefsProvider).setBool('onboarding_vu', true);
    state = true;
  }
}

final onboardingVuProvider = NotifierProvider<OnboardingVuNotifier, bool>(OnboardingVuNotifier.new);

/// L'ecran de connexion s'ouvre-t-il sur l'onglet Inscription ?
final authInscriptionProvider = StateProvider<bool>((ref) => true);

/// Etape d'onboarding apres une inscription reussie.
enum Etape { aucune, profil, premierParcours }

final etapeProvider = StateProvider<Etape>((ref) => Etape.aucune);

/// Onglet courant de la barre de navigation (0 Jouer, 1 Parcours, 2 Classement, 3 Profil).
final ongletProvider = StateProvider<int>((ref) => 0);

/// Langage affiche dans l'onglet Parcours.
final parcoursActifProvider = StateProvider<String>((ref) => 'html');

/// Rafraichit les ecrans qui dependent de la progression (apres une partie ou un changement de profil).
void rafraichirProgression(WidgetRef ref) {
  ref.invalidate(parcoursListProvider);
  ref.invalidate(progressionProvider);
  ref.invalidate(parcoursProvider);
  ref.invalidate(classementProvider);
}
