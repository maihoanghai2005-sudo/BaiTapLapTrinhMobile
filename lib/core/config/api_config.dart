import 'dart:io';

/// Cấu hình địa chỉ máy chủ API cho E-Hutech.
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// URL mặc định:
  /// - Android Emulator truy cập máy host qua `10.0.2.2`.
  /// - iOS Simulator / Desktop dùng `localhost`.
  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalize(_envBaseUrl);
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:8080';
      }
    } catch (_) {
      // Fallback khi chạy trên môi trường không hỗ trợ dart:io Platform.
    }
    return 'http://localhost:8080';
  }

  static String normalize(String url) => _normalize(url);

  static String _normalize(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
