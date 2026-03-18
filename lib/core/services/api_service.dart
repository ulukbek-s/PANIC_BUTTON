import 'dart:convert';

import 'package:http/http.dart' as http;

/// Simple REST client for the Panic Button backend.
class ApiService {
  /// Base URL of your backend. For Android emulator use 10.0.2.2.
  final String baseUrl;

  const ApiService({required this.baseUrl});

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<void> registerDeviceToken({
    required String userId,
    required String token,
  }) async {
    final res = await http.post(
      _uri('/api/devices/register-token'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'token': token}),
    );
    if (res.statusCode >= 400) {
      throw Exception('Failed to register device token: ${res.statusCode} ${res.body}');
    }
  }

  Future<String> sendEmergencyAlert({
    required String userId,
    required double latitude,
    required double longitude,
    required DateTime timestamp,
  }) async {
    final res = await http.post(
      _uri('/api/emergency/alert'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': timestamp.toUtc().toIso8601String(),
      }),
    );
    if (res.statusCode != 201) {
      throw Exception('Failed to send emergency alert: ${res.statusCode} ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['session_id'] as String;
  }
}

