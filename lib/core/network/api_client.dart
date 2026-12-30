import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../storage/secure_token_storage.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại',
  ]) : super(statusCode: 401);
}

class NetworkException extends ApiException {
  const NetworkException([
    super.message = 'Không có kết nối mạng hoặc không thể liên lạc máy chủ.',
  ]);
}

/// Lớp ApiClient tập trung:
/// 1. Tự động đính kèm header `Authorization: Bearer <token>` cho mọi request có xác thực.
/// 2. Xử lý mã lỗi HTTP 401 tại một nơi duy nhất (xóa token và thông báo về màn hình đăng nhập).
class ApiClient {
  ApiClient({
    required this._tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
    this.timeout = const Duration(seconds: 8),
  })  : _httpClient = httpClient ?? http.Client(),
        _baseUrl = ApiConfig.normalize(baseUrl ?? ApiConfig.defaultBaseUrl);

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final Duration timeout;

  String _baseUrl;
  void Function(String message)? _onUnauthorized;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = ApiConfig.normalize(newBaseUrl);
  }

  void setUnauthorizedHandler(void Function(String message)? handler) {
    _onUnauthorized = handler;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
    bool requiresAuth = true,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    return _sendRequest(
      () => _httpClient.get(uri, headers: headers).timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final uri = _buildUri(path);
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    return _sendRequest(
      () => _httpClient
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath').replace(
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, String>> _buildHeaders({required bool requiresAuth}) async {
    final headers = <String, String>{
      HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
      HttpHeaders.acceptHeader: 'application/json',
    };

    if (requiresAuth) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> _sendRequest(
    Future<http.Response> Function() requestFn, {
    required bool requiresAuth,
  }) async {
    http.Response response;
    try {
      response = await requestFn();
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Hết thời gian chờ phản hồi từ máy chủ.');
    } on http.ClientException {
      throw const NetworkException();
    }

    final decoded = _tryDecodeJson(response.body);
    final serverMessage = decoded['message']?.toString();

    if (response.statusCode == HttpStatus.unauthorized) {
      if (requiresAuth) {
        const expiredMsg = 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại';
        await _tokenStorage.clearSession();
        _onUnauthorized?.call(expiredMsg);
        throw const UnauthorizedException(expiredMsg);
      }
      throw ApiException(
        serverMessage ?? 'Mã số sinh viên hoặc mật khẩu không chính xác.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      serverMessage ?? 'Yêu cầu thất bại (mã lỗi ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _tryDecodeJson(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final parsed = jsonDecode(body);
      if (parsed is Map<String, dynamic>) {
        return parsed;
      }
      return {'data': parsed};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
