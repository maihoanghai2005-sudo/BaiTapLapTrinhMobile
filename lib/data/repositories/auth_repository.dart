import 'dart:convert';

import '../../core/database/news_cache_database.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_token_storage.dart';
import '../datasources/firestore_data_source.dart';
import '../models/student.dart';

class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._tokenStorage,
    required this._newsCacheDatabase,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final NewsCacheStore _newsCacheDatabase;
  final FirestoreDataSource? firestoreDataSource;

  bool get isUsingFirebase => firestoreDataSource != null;

  /// Đăng nhập: ưu tiên Firebase Cloud Firestore nếu đã cấu hình, ngược lại gọi REST API.
  Future<Student> login({
    required String studentId,
    required String password,
    required bool rememberMe,
  }) async {
    String token;
    Student student;

    if (firestoreDataSource != null) {
      final result = await firestoreDataSource!.login(
        studentId: studentId,
        password: password,
      );
      token = result.token;
      student = result.student;
    } else {
      final response = await _apiClient.post(
        '/api/auth/login',
        body: {
          'studentId': studentId.trim(),
          'password': password,
        },
        requiresAuth: false,
      );

      token = (response['token'] ?? '').toString();
      if (token.isEmpty) {
        throw const ApiException('Máy chủ không trả về token hợp lệ.');
      }

      final studentJson = response['student'];
      if (studentJson is! Map<String, dynamic>) {
        throw const ApiException('Dữ liệu sinh viên trả về không hợp lệ.');
      }
      student = Student.fromJson(studentJson);
    }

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
      if (firestoreDataSource != null) {
        final student = await firestoreDataSource!.fetchProfile();
        await _tokenStorage.saveStudentProfileJson(jsonEncode(student.toJson()));
        return student;
      }

      final response = await _apiClient.get('/api/student/profile');
      final studentJson = response['student'];
      if (studentJson is Map<String, dynamic>) {
        final student = Student.fromJson(studentJson);
        await _tokenStorage.saveStudentProfileJson(jsonEncode(student.toJson()));
        return student;
      }
    } on UnauthorizedException {
      return null;
    } on NetworkException {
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

  /// Đăng xuất: thu hồi phiên trên Firebase/API, xóa sạch token & SQLite cache.
  Future<void> logout() async {
    try {
      if (firestoreDataSource != null) {
        await firestoreDataSource!.logout();
      } else {
        await _apiClient.post('/api/auth/logout');
      }
    } catch (_) {
      // Vẫn xóa sạch dữ liệu cục bộ kể cả khi ngoại tuyến.
    } finally {
      await _tokenStorage.clearSession();
      await _newsCacheDatabase.clearAll();
    }
  }

  /// Kiểm thử tình huống hết hạn token (401) cho cả Firebase lẫn REST API.
  Future<void> expireCurrentTokenAndVerify() async {
    if (firestoreDataSource != null) {
      await firestoreDataSource!.expireCurrentToken();
      await firestoreDataSource!.fetchProfile();
      return;
    }
    await _apiClient.post('/api/auth/expire-token');
    await _apiClient.get('/api/student/profile');
  }

  /// Nạp lại toàn bộ dữ liệu mẫu lên Firebase Cloud Firestore.
  Future<void> seedFirebaseSampleData() async {
    if (firestoreDataSource == null) {
      throw const ApiException('Ứng dụng chưa được kết nối Firebase.');
    }
    await firestoreDataSource!.ensureSeeded(force: true);
  }

  Future<void> updateServerBaseUrl(String baseUrl) async {
    _apiClient.updateBaseUrl(baseUrl);
    await _tokenStorage.saveBaseUrl(_apiClient.baseUrl);
  }

  String get currentBaseUrl => _apiClient.baseUrl;
}
