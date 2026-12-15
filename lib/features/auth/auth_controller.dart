import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import 'auth_repository.dart';

enum AuthStatus { needsSetup, loggedOut, loggedIn }

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(databaseProvider),
    ref.watch(secureStorageProvider),
  );
});

class AuthController extends AsyncNotifier<AuthStatus> {
  @override
  Future<AuthStatus> build() async {
    final repo = ref.read(authRepositoryProvider);
    if (await repo.restoreSession()) return AuthStatus.loggedIn;
    return await repo.hasAccount()
        ? AuthStatus.loggedOut
        : AuthStatus.needsSetup;
  }

  // Sengaja tidak set state = AsyncLoading di sini, supaya router
  // tidak berpindah ke splash saat form sedang memproses.
  Future<void> register(String username, String password) async {
    await ref.read(authRepositoryProvider).register(username, password);
    state = const AsyncData(AuthStatus.loggedIn);
  }

  Future<void> login(String username, String password) async {
    await ref.read(authRepositoryProvider).login(username, password);
    state = const AsyncData(AuthStatus.loggedIn);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(AuthStatus.loggedOut);
  }

  Future<void> changePassword(String oldPassword, String newPassword) =>
      ref.read(authRepositoryProvider).changePassword(oldPassword, newPassword);
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthStatus>(AuthController.new);
