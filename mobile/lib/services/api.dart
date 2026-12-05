import 'dart:convert';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _tokenKey = 'token';
  static const String _userKey = 'user';
  static const Set<String> _supportedRoles = {
    'user',
    'owner',
    'community',
    'admin',
  };
  static http.Client _client = http.Client();

  static String get _baseUrl {
    const configuredUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredUrl.isNotEmpty) {
      return configuredUrl.endsWith('/') ? configuredUrl : '$configuredUrl/';
    }
    if (kIsWeb) return 'http://127.0.0.1:5000/';

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:5000/';
      default:
        return 'http://127.0.0.1:5000/';
    }
  }

  @visibleForTesting
  static set clientForTesting(http.Client client) {
    _client = client;
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  @visibleForTesting
  static Future<void> saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  @visibleForTesting
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_userKey);
    if (value == null) return null;
    final decoded = jsonDecode(value);
    return decoded is Map<String, dynamic>
        ? decoded
        : Map<String, dynamic>.from(decoded as Map);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await post('/api/auth/register', {
      'username': username,
      'email': email,
      'password': password,
    });

    if (response is! Map<String, dynamic> || response['success'] != true) {
      final message = response is Map<String, dynamic>
          ? response['message']
          : null;
      throw Exception(message is String ? message : 'Pendaftaran gagal');
    }
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await post('/api/auth/login', {
      'email': email,
      'password': password,
    });

    if (response is! Map<String, dynamic>) {
      throw const FormatException('Respons login tidak valid');
    }

    if (response['success'] != true) {
      final message = response['message'];
      throw Exception(message is String ? message : 'Login gagal');
    }

    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Data login tidak valid');
    }

    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Token login tidak ditemukan');
    }

    final user = data['user'];
    if (user is! Map || user['role'] is! String) {
      throw const FormatException('Data user login tidak valid');
    }
    final userData = Map<String, dynamic>.from(user);
    if (!_supportedRoles.contains(userData['role'])) {
      throw const FormatException('Role user tidak dikenal');
    }

    await saveUser(userData);
    await saveToken(token);
  }

  static Future<AuthSession?> getSession() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return null;

    final user = await getUser();
    final role = user?['role'];
    if (user == null || role is! String || !_supportedRoles.contains(role)) {
      await logout();
      return null;
    }

    return AuthSession(token: token, user: user);
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static dynamic _handleResponse(http.Response response) {
    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        body = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final message = body is Map ? body['message'] : null;
    throw Exception(message ?? 'Terjadi kesalahan');
  }

  static Uri _uri(String endpoint) {
    final path = endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;
    return Uri.parse(_baseUrl).resolve(path);
  }

  static Future<dynamic> get(String endpoint) async {
    final response = await _client.get(
      _uri(endpoint),
      headers: await _headers(),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.post(
      _uri(endpoint),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> put(String endpoint, Map<String, dynamic> data) async {
    final response = await _client.put(
      _uri(endpoint),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> delete(String endpoint) async {
    final response = await _client.delete(
      _uri(endpoint),
      headers: await _headers(),
    );
    return _handleResponse(response);
  }
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final Map<String, dynamic> user;
}
