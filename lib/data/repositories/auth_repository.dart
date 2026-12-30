import 'dart:convert';

import '../../core/database/news_cache_database.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_token_storage.dart';
import '../models/student.dart';

class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._tokenStorage,
    required this._newsCacheDatabase,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final NewsCacheStore _newsCacheDatabase;

  /// Gọi API đăng nhập, lưu token an toàn bằng flutter_secure_storage.
  Future<Student> login({
    required String studentId,
    required String password,
    required bool rememberMe,
  }) async {
    final response = await _apiClient.post(
      '/api/auth/login',
      body: {
        'studentId': studentId.trim(),
        'password': password,
      },
      requiresAuth: false,
    );

    final token = (response['token'] ?? '').toString();
    if (token.isEmpty) {
      throw const ApiException('Máy chủ không trả về token hợp lệ.');
    }

    final studentJson = response['student'];
    if (studentJson is! Map<String, dynamic>) {
      throw const ApiException('Dữ liệu sinh viên trả về không hợp lệ.');
    }

    final student = Student.fromJson(studentJson);
    await _tokenStorage.saveRememberMe(rememberMe);
    await _tokenStorage.saveToken(token);
    await _tokenStorage.saveStudentProfileJson(jsonEncode(student.toJson()));
    return student;
  }

  /// Khôi phục phiên đăng nhập khi mở lại ứng dụng.
  Future<Student?> restoreSession() async {
    final savedBaseUrl = await _tokenStorage.readBaseUrl();
    if (savedBaseUrl != null && savedBaseUrl.isNotEmpty) {
      _apiClient.updateBaseUrl(savedBaseUrl);
    }

    final rememberMe = await _tokenStorage.readRememberMe();
    if (!rememberMe) {
      await _tokenStorage.clearSession();
      return null;
    }

    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final response = await _apiClient.get('/api/student/profile');
      final studentJson = response['student'];
      if (studentJson is Map<String, dynamic>) {
        final student = Student.fromJson(studentJson);
        await _tokenStorage.saveStudentProfileJson(jsonEncode(student.toJson()));
        return student;
      }
    } on UnauthorizedException {
      // ApiClient đã tự xóa token và kích hoạt callback 401.
      return null;
    } on NetworkException {
      // Cho phép vào ứng dụng khi ngoại tuyến nếu đã có hồ sơ sinh viên lưu sẵn.
      return _readCachedStudent();
    } on ApiException {
      return _readCachedStudent();
    }

    return _readCachedStudent();
  }

  Future<Student?> _readCachedStudent() async {
    final raw = await _tokenStorage.readStudentProfileJson();
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return Student.fromJson(map);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Đăng xuất: hủy token trên server (nếu có mạng), xóa token & toàn bộ cache SQLite.
  Future<void> logout() async {
    try {
      await _apiClient.post('/api/auth/logout');
    } catch (_) {
      // Vẫn xóa sạch dữ liệu cục bộ kể cả khi không có mạng hoặc token đã hết hạn.
    } finally {
      await _tokenStorage.clearSession();
      await _newsCacheDatabase.clearAll();
    }
  }

  /// Hỗ trợ kiểm thử tình huống hết hạn token (401) khi trình bày bài tập.
  Future<void> expireCurrentTokenOnServer() async {
    await _apiClient.post('/api/auth/expire-token');
  }

  Future<void> updateServerBaseUrl(String baseUrl) async {
    _apiClient.updateBaseUrl(baseUrl);
    await _tokenStorage.saveBaseUrl(_apiClient.baseUrl);
  }

  String get currentBaseUrl => _apiClient.baseUrl;
}
