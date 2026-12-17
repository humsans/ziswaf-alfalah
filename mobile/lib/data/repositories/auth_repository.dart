import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/result/app_result.dart';
import '../../services/api_client.dart';
import '../models/user.dart';

final class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required SharedPreferences prefs,
  })  : _apiClient = apiClient,
        _prefs = prefs;

  static const String _sessionKey = 'ziswaf_auth_session_v1';

  final ApiClient _apiClient;
  final SharedPreferences _prefs;

  AuthSession? restoreLocalSession() {
    final raw = _prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final session = AuthSession.fromJson(decoded);
      if (session.isExpiredAt(DateTime.now())) {
        return null;
      }
      _apiClient.setToken(session.token);
      return session;
    } catch (_) {
      return null;
    }
  }

  Future<AppResult<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _apiClient.postJson(
        '/api/auth/login',
        <String, dynamic>{
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );
      final session = AuthSession.fromJson(res);
      await _prefs.setString(_sessionKey, jsonEncode(session.toJson()));
      _apiClient.setToken(session.token);
      return AppSuccess<AuthSession>(session);
    } on ApiException catch (e) {
      return AppError<AuthSession>(
        e.message,
        isNetworkError: e.isNetworkError,
        statusCode: e.statusCode,
      );
    } catch (_) {
      return const AppError<AuthSession>('Gagal masuk. Silakan coba lagi.');
    }
  }

  Future<AuthSession?> verifyOrKeepCachedSession() async {
    final local = restoreLocalSession();
    if (local == null) return null;
    try {
      final userJson = await _apiClient.getJson('/api/auth/me');
      final freshUser = AuthUser.fromJson(userJson);
      final refreshed = AuthSession(
        token: local.token,
        expiresAt: local.expiresAt,
        user: freshUser,
      );
      await _prefs.setString(_sessionKey, jsonEncode(refreshed.toJson()));
      return refreshed;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await logout();
        return null;
      }
      // Saat offline atau server sementara tidak terjangkau, pertahankan sesi lokal
      return local;
    } catch (_) {
      return local;
    }
  }

  Future<void> logout() async {
    _apiClient.setToken(null);
    await _prefs.remove(_sessionKey);
  }
}
