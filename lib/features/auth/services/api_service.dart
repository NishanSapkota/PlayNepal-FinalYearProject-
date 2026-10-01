import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/auth_models.dart';
import 'auth_service.dart';

class ApiConfig {
  static String? _customBaseUrl;

  /// Allows overriding the API host (useful when testing on a physical phone via Wi-Fi)
  static void setBaseUrl(String url) {
    _customBaseUrl = url;
  }

  static String get baseUrl {
    if (_customBaseUrl != null && _customBaseUrl!.isNotEmpty) {
      return _customBaseUrl!;
    }

    // Android emulator cannot reach 'localhost'; it must use 10.0.2.2
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:5000/api';
    }

    return 'http://localhost:5000/api';
  }
}

class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 10);

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/register');
    final body = jsonEncode({
      'fullName': fullName,
      'email': email,
      'password': password,
      'phone': phone,
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/login');
    final body = jsonEncode({
      'identifier': identifier,
      'email': identifier,
      'password': password,
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String userId,
    required String token,
    required String fullName,
    required String email,
    required String phone,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userId');
    final body = jsonEncode({
      'fullName': fullName,
      'email': email,
      'phone': phone,
    });

    try {
      final response = await http
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: body,
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getProfile({
    required String userId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/users/$userId');

    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> createActivity({
    required String token,
    required String title,
    required String sportType,
    required String date,
    required String time,
    required String location,
    required int playersNeeded,
    required String description,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/activities');
    final body = jsonEncode({
      'title': title,
      'sportType': sportType,
      'activityDate': date,
      'activityTime': time,
      'location': location,
      'playersNeeded': playersNeeded,
      'description': description,
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: body,
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Map<String, dynamic> _parseResponse(http.Response response) {
    Map<String, dynamic> decoded = {};
    try {
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      decoded = {'message': response.body};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final errorMessage = decoded['message'] ??
        'Request failed with status code ${response.statusCode}';
    throw Exception(errorMessage);
  }
}

class ApiAuthService implements AuthService {
  const ApiAuthService();

  @override
  Future<AuthResult> register(RegisterRequest request) async {
    try {
      final response = await ApiService.register(
        fullName: request.fullName,
        email: request.email,
        password: request.password,
        phone: request.phone,
      );

      final userData = response['user'] as Map<String, dynamic>? ?? response;

      final id = (userData['userId'] ?? userData['id'] ?? userData['user_id'] ?? '')
          .toString();
      final fullName =
          (userData['fullName'] ?? userData['full_name'] ?? request.fullName).toString();
      final email = (userData['email'] ?? request.email).toString();
      final phone = (userData['phone'] ?? request.phone).toString();

      final user = AuthUser(
        id: id,
        fullName: fullName,
        email: email,
        phone: phone,
      );

      return AuthResult.success(user);
    } catch (error) {
      return AuthResult.failure(
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await ApiService.login(
        identifier: identifier,
        password: password,
      );

      final userData = response['user'] as Map<String, dynamic>? ?? response;

      final id = (userData['userId'] ?? userData['id'] ?? userData['user_id'] ?? '')
          .toString();
      final fullName = (userData['fullName'] ?? userData['full_name'] ?? '').toString();
      final email = (userData['email'] ?? '').toString();
      final phone = (userData['phone'] ?? '').toString();
      final token = response['token']?.toString();

      final user = AuthUser(
        id: id,
        fullName: fullName,
        email: email,
        phone: phone,
        token: token,
      );

      return AuthResult.success(user);
    } catch (error) {
      return AuthResult.failure(
        error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}
