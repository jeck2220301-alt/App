import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

class RitmoApi {
  static final base = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  ).replaceFirst(RegExp(r'/$'), '');
  final _client = http.Client();
  final _storage = const FlutterSecureStorage();
  String? _cookie;
  String _csrf = '';

  String get origin => base.isNotEmpty
      ? base
      : Platform.isAndroid
      ? 'http://10.0.2.2:5000'
      : 'http://127.0.0.1:5000';

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? form,
  }) async {
    final request = http.Request(
      data == null && form == null ? 'GET' : 'POST',
      Uri.parse('$origin$path'),
    )..followRedirects = false;
    if (_cookie != null) request.headers['Cookie'] = _cookie!;
    if (_csrf.isNotEmpty) request.headers['X-CSRF-Token'] = _csrf;
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    if (form != null) request.bodyFields = form;
    final response = await http.Response.fromStream(
      await _client.send(request).timeout(const Duration(seconds: 20)),
    );
    final cookie = response.headers['set-cookie'];
    if (cookie != null) {
      _cookie = cookie.split(';').first;
      await _storage.write(key: 'ritmo_session', value: _cookie);
    }
    Map<String, dynamic> result = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) result = decoded;
    } on FormatException {
      /* Web forms return HTML. */
    }
    if (response.statusCode >= 400) {
      final error = result['error'];
      throw ApiError(
        error is Map
            ? (error['message'] as String? ??
                  'No se pudo completar la operación.')
            : 'No se pudo completar la operación. Revisa los datos e inténtalo de nuevo.',
      );
    }
    return result;
  }

  Future<Map<String, dynamic>> session() async {
    _cookie ??= await _storage.read(key: 'ritmo_session');
    final result = await _request('/api/v1/session');
    _csrf = result['csrf'] as String;
    return result;
  }

  Future<void> authenticate(
    String email,
    String password, {
    String? name,
  }) async {
    await session();
    if (name == null) {
      await _request(
        '/iniciar-sesion',
        form: {'email': email, 'password': password},
      );
    } else {
      await _request(
        '/registro',
        form: {
          'email': email,
          'password': password,
          'password_confirm': password,
          'display_name': name,
        },
      );
    }
  }

  Future<void> logout() async {
    await _request('/cerrar-sesion', form: {});
  }

  Future<Map<String, dynamic>> get(String path) => _request('/api/v1$path');
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> data) =>
      _request('/api/v1$path', data: data);
  void close() => _client.close();
}
