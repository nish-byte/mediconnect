import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class AppUser {
  final String uid, email, role;
  const AppUser({required this.uid, required this.email, required this.role});
}

class AppService {
  AppService._();
  static final instance = AppService._();
  static String get _baseUrl =>
      kIsWeb ? 'http://127.0.0.1:3000' : 'http://10.0.2.2:3000';
  AppUser? currentUser;
  String? _token;
  Future<void> initialize() async {
    final p = await SharedPreferences.getInstance();
    _token = p.getString('sessionToken');
    final raw = p.getString('sessionUser');
    if (_token != null && raw != null) {
      final u = jsonDecode(raw);
      currentUser = AppUser(uid: u['id'], email: u['email'], role: u['role']);
    }
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token'
      };
  Future<Map<String, dynamic>> _request(String method, String path,
      [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$_baseUrl$path');
    final r = switch (method) {
      'GET' => await http.get(uri, headers: _headers),
      'POST' => await http.post(uri, headers: _headers, body: jsonEncode(body)),
      'PATCH' =>
        await http.patch(uri, headers: _headers, body: jsonEncode(body)),
      _ => throw UnsupportedError(method)
    };
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception(data['message'] ?? 'Request failed');
    }
    return data;
  }

  Future<void> _save(Map<String, dynamic> data) async {
    _token = data['token'];
    final u = data['user'] as Map<String, dynamic>;
    currentUser = AppUser(
        uid: '${u['id']}', email: '${u['email']}', role: '${u['role']}');
    final p = await SharedPreferences.getInstance();
    await p.setString('sessionToken', _token!);
    await p.setString('sessionUser', jsonEncode(u));
  }

  Future<void> register(
          {required String name,
          required String email,
          required String password,
          required String role,
          String? phone}) async =>
      _save(await _request('POST', '/auth/register', {
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        'phone': phone ?? ''
      }));
  Future<void> login(String email, String password) async =>
      _save(await _request(
          'POST', '/auth/login', {'email': email, 'password': password}));
  Future<void> logout() async {
    _token = null;
    currentUser = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('sessionToken');
    await p.remove('sessionUser');
  }

  Future<void> resetPassword(String email) async => throw Exception(
      'Password reset is not configured for the local MongoDB server.');
  Future<Map<String, dynamic>> getUserProfile(String uid) async =>
      (await _request('GET', '/me'))['user'];
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _request('PATCH', '/me', data);
  }

  Future<List<DoctorModel>> getDoctors() async =>
      ((await _request('GET', '/doctors'))['doctors'] as List)
          .map((e) => DoctorModel.fromJson(e))
          .toList();
  Future<List<AppointmentModel>> getAppointments() async =>
      ((await _request('GET', '/appointments'))['appointments'] as List)
          .map((e) => AppointmentModel.fromJson(e))
          .toList();
  Future<void> createAppointment(
          {required DoctorModel doctor,
          required DateTime dateTime,
          required String reason,
          bool paymentSubmitted = false}) async =>
      _request('POST', '/appointments', {
        'doctorId': doctor.id,
        'dateTime': dateTime.toUtc().toIso8601String(),
        'reason': reason,
        'paymentSubmitted': paymentSubmitted
      });
  Future<Map<String, dynamic>> createRazorpayOrder({
    required DoctorModel doctor,
    required DateTime dateTime,
    required String reason,
  }) async =>
      await _request('POST', '/payments/orders', {
        'doctorId': doctor.id,
        'dateTime': dateTime.toUtc().toIso8601String(),
        'reason': reason,
      });
  Future<void> verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async =>
      _request('POST', '/payments/verify', {
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
      });
  Future<void> updateAppointment(String id, Map<String, dynamic> data) async =>
      _request('PATCH', '/appointments/$id', data);
}
