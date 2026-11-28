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

  Future<void> register(String pseudo, String email, String password) async =>
      _save(await Api(null).post('/register', {'pseudo': pseudo, 'email': email, 'password': password}));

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

final classementProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
    (ref, periode) => ref.watch(apiProvider).get('/classement', {'periode': periode}));

final progressionProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) => ref.watch(apiProvider).get('/joueurs/me/progression'));
