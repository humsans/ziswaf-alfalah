import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result/app_result.dart';
import '../../../data/models/user.dart';
import '../../../data/providers.dart';

final class AuthNotifier extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() async {
    return ref.read(authRepositoryProvider).verifyOrKeepCachedSession();
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final result = await ref.read(authRepositoryProvider).login(
          email: email,
          password: password,
        );
    switch (result) {
      case AppSuccess<AuthSession>(:final value):
        state = AsyncData<AuthSession?>(value);
        return null;
      case AppError<AuthSession>(:final message):
        return message;
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData<AuthSession?>(null);
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, AuthSession?>(
  AuthNotifier.new,
);
