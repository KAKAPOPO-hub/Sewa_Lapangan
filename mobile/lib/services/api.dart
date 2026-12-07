import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://5rtjfbbz-5000.asse.devtunnels.ms/api',
  );
  static const String _tokenKey = 'token';
  static const String _userKey = 'user';
  static const Set<String> _supportedRoles = {
    'user',
    'owner',
    'community',
    'admin',
  };
  static http.Client _client = http.Client();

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
    if (decoded is! Map) {
      throw const FormatException('Data user tersimpan tidak valid');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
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
      } catch (_) {
        throw Exception(
          'Server mengirim respons tidak valid (${response.statusCode})',
        );
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final message = body is Map ? body['message'] : null;
    throw Exception(message ?? 'Terjadi kesalahan');
  }

  static Uri _uri(String endpoint) {
    final parsedBaseUrl = Uri.parse(_baseUrl);
    final basePath = parsedBaseUrl.path.replaceFirst(RegExp(r'/+$'), '');
    final apiBasePath = basePath.toLowerCase().endsWith('/api')
        ? basePath
        : '$basePath/api';
    final baseUrl = parsedBaseUrl.replace(path: '$apiBasePath/');
    var path = endpoint.startsWith('/') ? endpoint.substring(1) : endpoint;
    if (path.startsWith('api/')) {
      path = path.substring('api/'.length);
    }
    return baseUrl.resolve(path);
  }

  static Map<String, dynamic> _responseData(dynamic response, String action) {
    if (response is! Map<String, dynamic> || response['success'] != true) {
      final message = response is Map ? response['message'] : null;
      throw Exception(message is String ? message : '$action gagal');
    }
    return response;
  }

  static Future<List<Map<String, dynamic>>> _getList(
    String endpoint,
    String key,
    String action,
  ) async {
    final response = _responseData(await get(endpoint), action);
    final data = response['data'];
    if (data is! Map || data[key] is! List) {
      throw FormatException('Data $action tidak ditemukan');
    }
    return (data[key] as List).map((item) {
      if (item is! Map) {
        throw FormatException('Data $action tidak valid');
      }
      return Map<String, dynamic>.from(item);
    }).toList();
  }

  static Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = _responseData(
      await post('/auth/register', {
        'username': username,
        'email': email,
        'password': password,
      }),
      'Pendaftaran',
    );
    if (response['data'] is! Map) {
      throw const FormatException('Data pendaftaran tidak valid');
    }
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = _responseData(
      await post('/auth/login', {'email': email, 'password': password}),
      'Login',
    );
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Data login tidak valid');
    }

    final token = data['token'];
    final user = data['user'];
    if (token is! String || token.isEmpty || user is! Map) {
      throw const FormatException('Data sesi login tidak valid');
    }

    final userData = Map<String, dynamic>.from(user);
    final role = userData['role'];
    if (role is! String || !_supportedRoles.contains(role)) {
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

  static Future<void> createVenue({
    required String name,
    required String category,
    required String address,
    String? imagePath,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final request = http.MultipartRequest('POST', _uri('/venues'))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll({'name': name, 'category': category, 'address': address});

    if (imagePath != null) {
      final mimeType = lookupMimeType(imagePath);
      if (mimeType == null || !mimeType.startsWith('image/')) {
        throw Exception('Format foto venue tidak dikenali.');
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imagePath,
          contentType: MediaType.parse(mimeType),
        ),
      );
    }

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    _responseData(_handleResponse(response), 'Pembuatan venue');
  }

  static Future<Map<String, dynamic>> createCourt({
    required int venueId,
    required String name,
    required String sportType,
    required int pricePerHour,
    required String imagePath,
    String? description,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final mimeType = lookupMimeType(imagePath);
    if (mimeType == null || !mimeType.startsWith('image/')) {
      throw Exception('Format gambar Court tidak dikenali.');
    }

    final request =
        http.MultipartRequest('POST', _uri('/venues/$venueId/courts'))
          ..headers['Accept'] = 'application/json'
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({
            'name': name,
            'sportType': sportType,
            'pricePerHour': pricePerHour.toString(),
            if (description != null && description.trim().isNotEmpty)
              'description': description.trim(),
          })
          ..files.add(
            await http.MultipartFile.fromPath(
              'image',
              imagePath,
              contentType: MediaType.parse(mimeType),
            ),
          );

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    return _responseData(_handleResponse(response), 'Pembuatan Court');
  }

  static Future<Map<String, dynamic>> updateCourt({
    required int courtId,
    required String name,
    required String sportType,
    required int pricePerHour,
    required String status,
    String? description,
  }) async {
    final trimmedDescription = description?.trim();
    final response = await _client.patch(
      _uri('/courts/$courtId'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'sportType': sportType,
        'pricePerHour': pricePerHour,
        'description': trimmedDescription == null || trimmedDescription.isEmpty
            ? null
            : trimmedDescription,
        'status': status,
      }),
    );
    return _responseData(_handleResponse(response), 'Pembaruan Court');
  }

  static Future<Map<String, dynamic>> getCourt(int courtId) async {
    return _responseData(await get('/courts/$courtId'), 'Detail Court');
  }

  static Future<Map<String, dynamic>> createBooking({
    required int courtId,
    required String bookingDate,
    required int startHour,
    required int durationHours,
    required String paymentMethod,
  }) async {
    final response = await post('/bookings', {
      'court_id': courtId,
      'booking_date': bookingDate,
      'start_hour': startHour,
      'duration_hours': durationHours,
      'payment_method': paymentMethod,
    });
    return _responseData(response, 'Pembuatan booking');
  }

  static Future<Map<String, dynamic>> getPayment(int paymentId) async {
    final response = _responseData(
      await get('/payments/me/$paymentId'),
      'Invoice Payment',
    );
    final data = response['data'];
    if (data is! Map || data['payment'] is! Map) {
      throw const FormatException('Data invoice Payment tidak ditemukan');
    }
    return Map<String, dynamic>.from(data['payment'] as Map);
  }

  static Future<List<Map<String, dynamic>>> getMyPayments() async {
    final response = _responseData(
      await get('/payments/me'),
      'Riwayat Payment',
    );
    final data = response['data'];
    if (data is! Map || data['payments'] is! List) {
      throw const FormatException('Data riwayat Payment tidak ditemukan');
    }
    return (data['payments'] as List).map((payment) {
      if (payment is! Map) {
        throw const FormatException('Data Payment tidak valid');
      }
      return Map<String, dynamic>.from(payment);
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> getMyBookings() {
    return _getList('/bookings/me', 'bookings', 'Riwayat booking');
  }

  static Future<List<Map<String, dynamic>>> getOwnerBookings() {
    return _getList('/owner/bookings', 'bookings', 'Booking owner');
  }

  static Future<List<Map<String, dynamic>>> getFunGames() {
    return _getList('/fun-games', 'games', 'Fun Game');
  }

  static Future<Map<String, dynamic>> payDummy(int paymentId) async {
    final response = _responseData(
      await post('/payments/$paymentId/pay', {}),
      'Pembayaran Dummy',
    );
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Respons pembayaran tidak valid');
    }
    return Map<String, dynamic>.from(response);
  }

  static Future<Map<String, dynamic>> checkCourtAvailability({
    required int courtId,
    required String date,
    required int startHour,
    required int endHour,
  }) async {
    final startTime = '${startHour.toString().padLeft(2, '0')}:00';
    final endTime = '${endHour.toString().padLeft(2, '0')}:00';
    final response = await get(
      '/courts/$courtId/availability'
      '?date=$date&startTime=$startTime&endTime=$endTime',
    );
    return _responseData(response, 'Pengecekan ketersediaan');
  }

  static Future<Map<String, dynamic>> getBookedSlots({
    required int courtId,
    required String date,
  }) async {
    final response = await get('/courts/$courtId/booked-slots?date=$date');
    return _responseData(response, 'Pengambilan slot booked');
  }

  static Future<Map<String, dynamic>> deleteCourt(int courtId) async {
    return _responseData(await delete('/courts/$courtId'), 'Penghapusan Court');
  }

  static Future<dynamic> get(String endpoint) async {
    final response = await _client.get(
      _uri(endpoint),
      headers: await _headers(),
    );
    return _handleResponse(response);
  }

  static Future<dynamic> getOwnerVenue() => get('/venues/me');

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
