import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/auth_models.dart';
import 'auth_service.dart';

class ApiConfig {
  static String? _customBaseUrl;

  /// Default Wi-Fi IP of the host development computer
  static const String defaultHostIp = '192.168.1.163';

  /// Allows overriding the API host (useful when testing on a physical phone via Wi-Fi)
  static void setBaseUrl(String url) {
    var cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (!cleaned.endsWith('/api')) {
      cleaned = '$cleaned/api';
    }
    _customBaseUrl = cleaned;
  }

  static String get baseUrl {
    if (_customBaseUrl != null && _customBaseUrl!.isNotEmpty) {
      return _customBaseUrl!;
    }

    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) {
      return envUrl;
    }

    // On physical Android phone, default to the Docker Gateway on the computer's Wi-Fi IP
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://$defaultHostIp/api';
    }

    return 'http://localhost/api';
  }

  /// Pings the backend server to verify whether the phone can reach it
  static Future<bool> testConnection([String? url]) async {
    final target = url ?? baseUrl;
    final rootHost = target.replaceAll('/api', '');
    try {
      final response = await http
          .get(Uri.parse(rootHost))
          .timeout(const Duration(seconds: 4));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Resolves an image URL, appending backend host if the URL is relative (e.g. /uploads/...)
  static String resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      return 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?auto=format&fit=crop&w=800&q=80';
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    final host = baseUrl.replaceAll('/api', '');
    return '$host$url';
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

  static Future<List<Map<String, dynamic>>> getActivities({
    String? sport,
    String? token,
  }) async {
    final queryParams = <String, String>{};
    if (sport != null && sport.isNotEmpty && sport.toLowerCase() != 'all') {
      queryParams['sport'] = sport;
    }

    final baseUri = Uri.parse('${ApiConfig.baseUrl}/activities');
    final uri = queryParams.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: queryParams);

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await http
          .get(uri, headers: headers)
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      final rawList = data['activities'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> joinActivity({
    required int activityId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/activities/$activityId/join');

    try {
      final response = await http
          .post(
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

  static Future<List<Map<String, dynamic>>> getActivityRequests({
    required int activityId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/activities/$activityId/requests');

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
      final rawList = data['requests'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> updateRequestStatus({
    required int activityId,
    required int requestId,
    required String status,
    required String token,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/activities/$activityId/requests/$requestId',
    );
    final body = jsonEncode({'status': status});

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

  static Future<List<Map<String, dynamic>>> getTournaments({
    String? sport,
    String? search,
    String? token,
  }) async {
    final queryParams = <String, String>{};
    if (sport != null && sport.isNotEmpty && sport.toLowerCase() != 'all') {
      queryParams['sport'] = sport;
    }
    if (search != null && search.isNotEmpty) {
      queryParams['search'] = search;
    }

    final baseUri = Uri.parse('${ApiConfig.baseUrl}/tournaments');
    final uri = queryParams.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: queryParams);

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await http
          .get(uri, headers: headers)
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      final rawList = data['tournaments'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getTournamentDetails(
    int tournamentId, {
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/tournaments/$tournamentId');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await http
          .get(uri, headers: headers)
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data['tournament'] as Map<String, dynamic>? ?? data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> registerForTournament({
    required int tournamentId,
    required String teamName,
    required String contactPhone,
    required String token,
    String? transactionId,
    String? esewaRefId,
    String? merchantPhone,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/tournaments/$tournamentId/register');
    final body = jsonEncode({
      'teamName': teamName,
      'contactPhone': contactPhone,
      if (transactionId != null) 'transactionId': transactionId,
      if (esewaRefId != null) 'esewaRefId': esewaRefId,
      if (merchantPhone != null) 'merchantPhone': merchantPhone,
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

  static Future<List<Map<String, dynamic>>> getVenues({
    String? sport,
    String? search,
  }) async {
    final queryParams = <String, String>{};
    if (sport != null && sport.isNotEmpty && sport.toLowerCase() != 'all') {
      queryParams['sport'] = sport;
    }
    if (search != null && search.isNotEmpty) {
      queryParams['search'] = search;
    }

    final baseUri = Uri.parse('${ApiConfig.baseUrl}/venues');
    final uri = queryParams.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: queryParams);

    try {
      final response = await http
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      final rawList = data['venues'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getVenueDetails(int venueId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/venues/$venueId');

    try {
      final response = await http
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data['venue'] as Map<String, dynamic>? ?? data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<List<Map<String, dynamic>>> getCourtSlots({
    required int courtId,
    required String date,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/bookings/courts/$courtId/slots?date=$date',
    );

    try {
      final response = await http
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      final rawList = data['slots'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> bookSlot({
    required int slotId,
    required String token,
    String? transactionId,
    String? esewaRefId,
    String? merchantPhone,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/bookings');
    final body = jsonEncode({
      'slotId': slotId,
      if (transactionId != null) 'transactionId': transactionId,
      if (esewaRefId != null) 'esewaRefId': esewaRefId,
      if (merchantPhone != null) 'merchantPhone': merchantPhone,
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

  static Future<List<Map<String, dynamic>>> getMyBookings({
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/bookings/my');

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
      final rawList = data['bookings'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<List<Map<String, dynamic>>> getMyTournamentRegistrations({
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/tournaments/registrations/my');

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
      final rawList = data['registrations'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getNotifications({
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/notifications');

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

  static Future<void> markNotificationAsRead({
    required int notificationId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/notifications/$notificationId/read');

    try {
      await http
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(timeoutDuration);
    } catch (_) {
      // Ignore background read status errors
    }
  }

  static Future<int> getUnreadNotificationCount({
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/notifications/unread-count');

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
      return (data['unreadCount'] as int?) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<Map<String, dynamic>> getPaymentReceipt({
    required String transactionId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/payments/receipt/$transactionId');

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
      return data['receipt'] as Map<String, dynamic>? ?? data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> initiateEsewaPayment({
    required double amount,
    required String paymentType,
    required int referenceId,
    required String merchantPhone,
    required String title,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/payments/initiate-esewa');
    final body = jsonEncode({
      'amount': amount,
      'paymentType': paymentType,
      'referenceId': referenceId,
      'merchantPhone': merchantPhone,
      'title': title,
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
      return data['paymentConfig'] as Map<String, dynamic>? ?? data;
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getEsewaStatus({
    required String transactionId,
    required String token,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/payments/esewa-status/$transactionId',
    );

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

      return _parseResponse(response);
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<List<Map<String, dynamic>>> getMyChatGroups({
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/chats/my');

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
      final rawList = data['groups'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getGroupByActivity({
    required int activityId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/chats/activity/$activityId');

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

      return _parseResponse(response);
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> getChatGroupDetails({
    required int groupId,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/chats/$groupId');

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

      return _parseResponse(response);
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<List<Map<String, dynamic>>> getChatMessages({
    required int groupId,
    required String token,
    int afterId = 0,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/chats/$groupId/messages?afterId=$afterId',
    );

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
      final rawList = data['messages'] as List<dynamic>? ?? [];
      return rawList.map((item) => item as Map<String, dynamic>).toList();
    } on SocketException {
      throw Exception(
        'Unable to connect to server at ${ApiConfig.baseUrl}. Please make sure backend is running.',
      );
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    }
  }

  static Future<Map<String, dynamic>> sendChatMessage({
    required int groupId,
    required String message,
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/chats/$groupId/messages');

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'message': message}),
          )
          .timeout(timeoutDuration);

      final Map<String, dynamic> data = _parseResponse(response);
      return data['chatMessage'] as Map<String, dynamic>? ?? data;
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
