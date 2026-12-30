import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Giao diện lưu trữ an toàn cho token và dữ liệu phiên đăng nhập.
abstract class TokenStorage {
  Future<void> saveToken(String token);
  Future<String?> readToken();
  Future<void> deleteToken();

  Future<void> saveRememberMe(bool remember);
  Future<bool> readRememberMe();

  Future<void> saveStudentProfileJson(String json);
  Future<String?> readStudentProfileJson();

  Future<void> saveBaseUrl(String baseUrl);
  Future<String?> readBaseUrl();

  Future<void> clearSession();
}

/// Triển khai lưu trữ an toàn bằng `flutter_secure_storage` (không dùng SharedPreferences).
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'ehutech_auth_token';
  static const _rememberMeKey = 'ehutech_remember_me';
  static const _studentProfileKey = 'ehutech_student_profile';
  static const _baseUrlKey = 'ehutech_api_base_url';

  @override
  Future<void> saveToken(String token) {
    return _storage.write(key: _tokenKey, value: token);
  }

  @override
  Future<String?> readToken() {
    return _storage.read(key: _tokenKey);
  }

  @override
  Future<void> deleteToken() {
    return _storage.delete(key: _tokenKey);
  }

  @override
  Future<void> saveRememberMe(bool remember) {
    return _storage.write(key: _rememberMeKey, value: remember ? 'true' : 'false');
  }

  @override
  Future<bool> readRememberMe() async {
    final value = await _storage.read(key: _rememberMeKey);
    return value != 'false';
  }

  @override
  Future<void> saveStudentProfileJson(String json) {
    return _storage.write(key: _studentProfileKey, value: json);
  }

  @override
  Future<String?> readStudentProfileJson() {
    return _storage.read(key: _studentProfileKey);
  }

  @override
  Future<void> saveBaseUrl(String baseUrl) {
    return _storage.write(key: _baseUrlKey, value: baseUrl);
  }

  @override
  Future<String?> readBaseUrl() {
    return _storage.read(key: _baseUrlKey);
  }

  @override
  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _studentProfileKey);
  }
}
