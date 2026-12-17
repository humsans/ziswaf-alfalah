import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

final class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  @override
  String toString() => message;
}

abstract interface class ApiClient {
  void setToken(String? token);

  Future<Map<String, dynamic>> getJson(String path, {Map<String, String>? query});

  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body);

  Future<String> uploadBuktiBayar(String localFilePath);
}

final class HttpApiClient implements ApiClient {
  HttpApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ?? AppConfig.normalizedApiBaseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _baseUrl;
  String? _token;

  @override
  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers({bool jsonContent = true}) {
    return <String, String>{
      'Accept': 'application/json',
      if (jsonContent) 'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    };
  }

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (query == null || query.isEmpty) return uri;
    final filtered = <String, String>{
      for (final entry in query.entries)
        if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
    };
    return filtered.isEmpty ? uri : uri.replace(queryParameters: filtered);
  }

  @override
  Future<Map<String, dynamic>> getJson(String path, {Map<String, String>? query}) async {
    try {
      final response = await _client
          .get(_buildUri(path, query), headers: _headers(jsonContent: false))
          .timeout(AppConfig.connectTimeout);
      return _decodeResponse(response);
    } on SocketException {
      throw const ApiException(
        'Tidak ada koneksi internet.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server habis waktu (timeout).',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Gagal terhubung ke server API.',
        isNetworkError: true,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            _buildUri(path),
            headers: _headers(),
            body: jsonEncode(body),
          )
          .timeout(AppConfig.connectTimeout);
      return _decodeResponse(response);
    } on SocketException {
      throw const ApiException(
        'Tidak ada koneksi internet.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server habis waktu (timeout).',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Gagal terhubung ke server API.',
        isNetworkError: true,
      );
    }
  }

  @override
  Future<String> uploadBuktiBayar(String localFilePath) async {
    final file = File(localFilePath);
    if (!await file.exists()) {
      throw const ApiException('File foto bukti bayar tidak ditemukan di perangkat.');
    }

    try {
      final req = http.MultipartRequest('POST', _buildUri('/api/uploads/bukti-bayar'));
      req.headers.addAll(_headers(jsonContent: false));
      req.files.add(await http.MultipartFile.fromPath('file', localFilePath));

      final streamed = await _client.send(req).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final data = _decodeResponse(response);
      final url = (data['url'] ?? data['bukti_bayar_path'] ?? '').toString();
      if (url.isEmpty) {
        throw const ApiException('Server tidak mengembalikan URL bukti bayar.');
      }
      return url;
    } on SocketException {
      throw const ApiException(
        'Tidak ada koneksi internet untuk mengunggah foto bukti bayar.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'Unggah bukti bayar timeout.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        'Gagal mengunggah foto bukti bayar ke server.',
        isNetworkError: true,
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> bodyMap = const <String, dynamic>{};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        bodyMap = decoded;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = (bodyMap['error'] ?? 'Permintaan gagal (HTTP ${response.statusCode})').toString();
      throw ApiException(msg, statusCode: response.statusCode);
    }

    return bodyMap;
  }
}
