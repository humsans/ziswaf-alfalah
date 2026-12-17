import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_client.dart';
import '../models/tarif_acuan.dart';

final class TarifRepository {
  TarifRepository({
    required ApiClient apiClient,
    required SharedPreferences prefs,
  })  : _apiClient = apiClient,
        _prefs = prefs;

  static const String _cacheKey = 'ziswaf_tarif_acuan_v1';

  final ApiClient _apiClient;
  final SharedPreferences _prefs;

  TarifAcuan getCachedOrDefault() {
    final raw = _prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return TarifAcuan.defaults;
    try {
      return TarifAcuan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return TarifAcuan.defaults;
    }
  }

  Future<TarifAcuan> fetchLatest() async {
    try {
      final json = await _apiClient.getJson('/api/tarif-acuan');
      final tarif = TarifAcuan.fromJson(json);
      await _prefs.setString(_cacheKey, jsonEncode(tarif.toJson()));
      return tarif;
    } catch (_) {
      return getCachedOrDefault();
    }
  }
}
