import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ApiService {
  /// Use `127.0.0.1` for Chrome / Windows. Android emulator → `http://10.0.2.2:8000`.
  /// Physical device → your PC LAN IP (same Wi‑Fi).
  static const String baseUrl = 'http://172.20.10.6:8000';

  late final Dio _dio;
  late final Dio _adminDio;

  ApiService() {
    final opts = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
    );
    _dio = Dio(opts);
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));

    _adminDio = Dio(opts);
    _adminDio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('admin_token');
        if (token != null) {
          options.headers['X-Admin-Token'] = token;
        }
        handler.next(options);
      },
    ));
  }

  Future<void> register(
      String name, String email, String password, String phone) async {
    await _dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'phone': phone,
    });
  }

  Future<void> login(String email, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {
        'grant_type': 'password',
        'username': email,
        'password': password,
        'scope': '',
        'client_id': '',
        'client_secret': '',
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    final token = response.data['access_token'];
    final userId = response.data['user_id'];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('user_id', userId);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user_id');
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') != null;
  }

  Future<List<dynamic>> getItems({String? type}) async {
    final response = await _dio.get(
      '/items/',
      queryParameters: type != null ? {'type': type} : null,
    );
    return response.data;
  }

  Future<List<dynamic>> getNotifications() async {
    final response = await _dio.get('/notifications/');
    return response.data;
  }

  Future<Map<String, dynamic>> postItem(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId != null) data['user_id'] = userId;
    final response = await _dio.post('/items/', data: data);
    return response.data;
  }

  Future<void> resolveItem(String itemId) async {
    await _dio.patch('/items/$itemId/resolve');
  }

  Future<List<dynamic>> getMatchesForItem(String itemId) async {
    final response = await _dio.get(
      '/matches/',
      queryParameters: {'item_id': itemId},
    );
    return response.data;
  }

  Future<String?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }

  Future<String> uploadImage(String filePath, String fileName) async {
    late MultipartFile multipartFile;

    if (kIsWeb) {
      final imagePickerWeb = XFile(filePath);
      final bytes = await imagePickerWeb.readAsBytes();
      multipartFile = MultipartFile.fromBytes(
        bytes,
        filename: fileName,
      );
    } else {
      multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: fileName,
      );
    }

    final formData = FormData.fromMap({'file': multipartFile});
    final response = await _dio.post('/upload/image', data: formData);
    return response.data['image_url'];
  }

  // ─── ADMIN ───

  Future<void> adminLogin(String email, String password) async {
    final response = await _adminDio.post(
      '/admin/login',
      data: {'email': email, 'password': password},
    );
    final token = response.data['access_token'] as String;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('admin_token', token);
  }

  Future<void> adminLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('admin_token');
  }

  Future<bool> isAdminLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('admin_token') != null;
  }

  Future<List<dynamic>> adminGetItems() async {
    final r = await _adminDio.get('/admin/items');
    return r.data as List<dynamic>;
  }

  Future<void> adminDeleteItem(String id) async {
    await _adminDio.delete('/admin/items/$id');
  }

  Future<List<dynamic>> adminGetMatches() async {
    final r = await _adminDio.get('/admin/matches');
    return r.data as List<dynamic>;
  }

  Future<void> adminDeleteMatch(String id) async {
    await _adminDio.delete('/admin/matches/$id');
  }

  Future<List<dynamic>> adminGetUsers() async {
    final r = await _adminDio.get('/admin/users');
    return r.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> adminGetStats() async {
    final r = await _adminDio.get('/admin/stats');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<dynamic>> adminGetNotifications() async {
    final r = await _adminDio.get('/admin/notifications');
    return r.data as List<dynamic>;
  }

  Future<void> adminDeleteNotification(String id) async {
    await _adminDio.delete('/admin/notifications/$id');
  }
}
