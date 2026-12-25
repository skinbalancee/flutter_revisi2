import 'dart:convert';
import 'package:camera/camera.dart' show XFile;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Penghubung ke backend NestJS SkinBalance.
class Api {
  static const baseUrl =
      String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');
  static String? token;

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static Future<void> saveToken(String? value) async {
    token = value;
    final prefs = await SharedPreferences.getInstance();
    value == null
        ? await prefs.remove('token')
        : await prefs.setString('token', value);
  }

  static Future<bool> restoreToken() async {
    token = (await SharedPreferences.getInstance()).getString('token');
    return token != null;
  }

  static Future<Map<String, dynamic>> get(String path) async => _data(await http
      .get(Uri.parse('$baseUrl$path'), headers: _headers)
      .timeout(const Duration(seconds: 15)));

  /// Untuk menyimpan/menghapus catatan. Mengembalikan "data" dari server.
  static Future<Map<String, dynamic>> send(String method, String path,
      [Map<String, dynamic>? payload]) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers.addAll(_headers);
    if (payload != null) req.body = jsonEncode(payload);
    final res = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 15)));
    return res.statusCode == 204 ? {} : _data(res);
  }

  static Future<void> updateProfile(Map<String, dynamic> payload) async =>
      _data(await http
          .patch(Uri.parse('$baseUrl/users/me'),
              headers: _headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 15)));

  static Map<String, dynamic> _data(http.Response res) {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (body['success'] != true) {
      final e = body['error'];
      throw ApiException(e is List ? e.join('\n') : '$e');
    }
    return body['data'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> _auth(
      String path, Map<String, String> payload) async {
    final res = await http
        .post(Uri.parse('$baseUrl/auth/$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload))
        .timeout(const Duration(seconds: 15));
    final data = _data(res);
    await saveToken(data['accessToken'] as String);
    return data['user'] as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> login(String email, String password) =>
      _auth('login', {'email': email, 'password': password});

  static Future<Map<String, dynamic>> googleLogin(String idToken) =>
      _auth('google', {'idToken': idToken});

  static Future<Map<String, dynamic>> register(
          String name, String email, String password) =>
      _auth('register', {'name': name, 'email': email, 'password': password});

  static Future<Map<String, dynamic>> scan(String path, int? age) async {
    // Dibaca sebagai bytes supaya jalan di web (path berupa blob:) maupun HP
    final bytes = await XFile(path).readAsBytes();
    final type = bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50
        ? 'png'
        : 'jpeg';
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/scans'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(http.MultipartFile.fromBytes('image', bytes,
          filename: 'scan.$type', contentType: MediaType('image', type)));
    if (age != null && age >= 10 && age <= 90) req.fields['age'] = '$age';
    final res = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 30)));
    return _data(res);
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
