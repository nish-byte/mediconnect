import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

class AppUser {
  final String uid;
  final String email;
  final String role;

  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
  });
}

class AppService {
  AppService._();

  static final AppService instance = AppService._();

  // Web uses the computer running the browser.
  // Android emulator uses 10.0.2.2.
  // Physical iPhone uses your Mac's current local network IP.
  static const String _webUrl = 'http://127.0.0.1:3000';
  static const String _androidUrl = 'http://10.0.2.2:3000';
  static const String _iosUrl = 'http://172.20.10.3:3000';

  static String get _baseUrl {
    if (kIsWeb) return _webUrl;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidUrl;
    }
    return _iosUrl;
  }

  AppUser? currentUser;
  String? _token;

  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();

    _token = preferences.getString('sessionToken');

    final rawUser = preferences.getString('sessionUser');

    if (_token != null && rawUser != null) {
      try {
        final user = jsonDecode(rawUser) as Map<String, dynamic>;

        currentUser = AppUser(
          uid: '${user['id']}',
          email: '${user['email']}',
          role: '${user['role']}',
        );
      } catch (error) {
        debugPrint('Could not restore saved user: $error');
        await preferences.remove('sessionToken');
        await preferences.remove('sessionUser');
        _token = null;
        currentUser = null;
      }
    }
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = Uri.parse('$_baseUrl$path');

    try {
      late final http.Response response;

      switch (method) {
        case 'GET':
          response = await http
              .get(uri, headers: _headers)
              .timeout(const Duration(seconds: 15));
          break;

        case 'POST':
          response = await http
              .post(
                uri,
                headers: _headers,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(const Duration(seconds: 15));
          break;

        case 'PATCH':
          response = await http
              .patch(
                uri,
                headers: _headers,
                body: jsonEncode(body ?? <String, dynamic>{}),
              )
              .timeout(const Duration(seconds: 15));
          break;

        default:
          throw UnsupportedError('Unsupported HTTP method: $method');
      }

      dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw Exception(
          'The server returned an invalid response '
          '(HTTP ${response.statusCode}).',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('The server returned an unexpected response.');
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded['message']?.toString() ??
              'Request failed (HTTP ${response.statusCode}).',
        );
      }

      return decoded;
    } on TimeoutException {
      throw Exception(
        'The server took too long to respond. '
        'Check that the MediConnect backend is running.',
      );
    } on http.ClientException {
      throw Exception(
        'Cannot connect to the MediConnect server at $_baseUrl. '
        'Check the backend and network connection.',
      );
    } on FormatException {
      throw Exception('The server response could not be read.');
    }
  }

  Future<void> _save(Map<String, dynamic> data) async {
    final token = data['token'];
    final userData = data['user'];

    if (token is! String || userData is! Map<String, dynamic>) {
      throw Exception('The server returned incomplete login information.');
    }

    final user = AppUser(
      uid: '${userData['id']}',
      email: '${userData['email']}',
      role: '${userData['role']}',
    );

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString('sessionToken', token);
    await preferences.setString('sessionUser', jsonEncode(userData));

    _token = token;
    currentUser = user;
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? phone,
  }) async {
    final data = await _request('POST', '/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'phone': phone ?? '',
    });

    await _save(data);
  }

  Future<void> login(String email, String password) async {
    final data = await _request('POST', '/auth/login', {
      'email': email,
      'password': password,
    });

    await _save(data);
  }

  Future<void> logout() async {
    _token = null;
    currentUser = null;

    final preferences = await SharedPreferences.getInstance();

    await preferences.remove('sessionToken');
    await preferences.remove('sessionUser');
  }

  Future<void> resetPassword(String email) async {
    throw Exception(
      'Password reset is not configured for the local MongoDB server.',
    );
  }

  Future<Map<String, dynamic>> getUserProfile(String uid) async {
    final data = await _request('GET', '/me');
    return data['user'] as Map<String, dynamic>;
  }

  Future<void> updateUserProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    await _request('PATCH', '/me', data);
  }

  Future<List<DoctorModel>> getDoctors() async {
    final data = await _request('GET', '/doctors');

    return (data['doctors'] as List)
        .map((doctor) => DoctorModel.fromJson(doctor))
        .toList();
  }

  Future<List<AppointmentModel>> getAppointments() async {
    final data = await _request('GET', '/appointments');

    return (data['appointments'] as List)
        .map((appointment) => AppointmentModel.fromJson(appointment))
        .toList();
  }

  Future<void> createAppointment({
    required DoctorModel doctor,
    required DateTime dateTime,
    required String reason,
    bool paymentSubmitted = false,
  }) async {
    await _request('POST', '/appointments', {
      'doctorId': doctor.id,
      'dateTime': dateTime.toUtc().toIso8601String(),
      'reason': reason,
      'paymentSubmitted': paymentSubmitted,
    });
  }

  Future<Map<String, dynamic>> createRazorpayOrder({
    required DoctorModel doctor,
    required DateTime dateTime,
    required String reason,
  }) async {
    return _request('POST', '/payments/orders', {
      'doctorId': doctor.id,
      'dateTime': dateTime.toUtc().toIso8601String(),
      'reason': reason,
    });
  }

  Future<void> verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    await _request('POST', '/payments/verify', {
      'orderId': orderId,
      'paymentId': paymentId,
      'signature': signature,
    });
  }

  Future<void> updateAppointment(
    String id,
    Map<String, dynamic> data,
  ) async {
    await _request('PATCH', '/appointments/$id', data);
  }
}
