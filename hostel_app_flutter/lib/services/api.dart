import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  // Android emulator: PC localhost = 10.0.2.2
  static const String baseUrl = 'http://10.0.2.2:8000';

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Map<String, String> _jsonHeaders() => const {
        'Content-Type': 'application/json',
      };

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    if (token == null) {
      throw Exception('Not authenticated (token missing). Please login.');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  static Future<String> register({
    required String fullName,
    required String login, // email or phone
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/register');

    final body = {
      'full_name': fullName,
      'email': login.contains('@') ? login : null,
      'phone': login.contains('@') ? null : login,
      'password': password,
    };

    final resp = await http.post(uri, headers: _jsonHeaders(), body: jsonEncode(body));

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final token = data['access_token'] as String;
      await saveToken(token);
      return token;
    }
    throw Exception('Register failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<String> login({
    required String login, // email or phone
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/auth/login');

    final body = {
      'email': login.contains('@') ? login : null,
      'phone': login.contains('@') ? null : login,
      'password': password,
    };

    final resp = await http.post(uri, headers: _jsonHeaders(), body: jsonEncode(body));

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final token = data['access_token'] as String;
      await saveToken(token);
      return token;
    }
    throw Exception('Login failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<List<dynamic>> getRooms() async {
    final uri = Uri.parse('$baseUrl/rooms');
    final resp = await http.get(uri);

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as List<dynamic>;
    }
    throw Exception('Rooms failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<List<dynamic>> myBookings() async {
    final uri = Uri.parse('$baseUrl/bookings');
    final resp = await http.get(uri, headers: await _authHeaders());

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as List<dynamic>;
    }
    throw Exception('My bookings failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<Map<String, dynamic>> createBooking({
    required int roomId,
    required String dateFrom, // YYYY-MM-DD
    required String dateTo, // YYYY-MM-DD
    required int guestsCount,
  }) async {
    final uri = Uri.parse('$baseUrl/bookings');
    final resp = await http.post(
      uri,
      headers: await _authHeaders(),
      body: jsonEncode({
        'room_id': roomId,
        'date_from': dateFrom,
        'date_to': dateTo,
        'guests_count': guestsCount,
      }),
    );

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw Exception('Create booking failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<Map<String, dynamic>> cancelBooking(int bookingId) async {
    // Swagger shows: /bookings/{booking_id}/cancel
    final uri = Uri.parse('$baseUrl/bookings/$bookingId/cancel');
    final resp = await http.post(uri, headers: await _authHeaders());

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw Exception('Cancel failed: ${resp.statusCode} ${resp.body}');
  }

  static Future<List<dynamic>> myNotifications() async {
    final uri = Uri.parse('$baseUrl/notifications');
    final resp = await http.get(uri, headers: await _authHeaders());

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as List<dynamic>;
    }
    throw Exception('Notifications failed: ${resp.statusCode} ${resp.body}');
  }
}