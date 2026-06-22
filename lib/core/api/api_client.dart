import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  ApiClient({Dio? dio, FlutterSecureStorage? storage})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const {'Content-Type': 'application/json'},
            ),
          ),
      _storage = storage ?? const FlutterSecureStorage() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = _token ?? await _storage.read(key: _tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static const String baseUrl = 'https://parklink-platform.vercel.app';
  static const String _tokenKey = 'parklink_mobile_token';

  final Dio _dio;
  final FlutterSecureStorage _storage;
  String? _token;

  void setToken(String? token) {
    _token = token;
    if (token == null || token.isEmpty) {
      _dio.options.headers.remove('Authorization');
      return;
    }
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  Future<void> persistToken(String token) async {
    setToken(token);
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> restoreToken() async {
    final token = await _storage.read(key: _tokenKey);
    setToken(token);
    return token;
  }

  Future<void> clearToken() async {
    setToken(null);
    await _storage.delete(key: _tokenKey);
  }

  Future<T> get<T>(
    String path,
    T Function(dynamic value) parser, {
    Map<String, dynamic>? query,
  }) async {
    final response = await _dio.get<dynamic>(path, queryParameters: query);
    return parser(_unwrap(response.data));
  }

  Future<T> post<T>(
    String path,
    Object? body,
    T Function(dynamic value) parser,
  ) async {
    final response = await _dio.post<dynamic>(path, data: body);
    return parser(_unwrap(response.data));
  }

  Future<T> patch<T>(
    String path,
    Object? body,
    T Function(dynamic value) parser,
  ) async {
    final response = await _dio.patch<dynamic>(path, data: body);
    return parser(_unwrap(response.data));
  }

  Future<T> delete<T>(String path, T Function(dynamic value) parser) async {
    final response = await _dio.delete<dynamic>(path);
    return parser(_unwrap(response.data));
  }

  String errorMessage(
    Object error, [
    String fallback = 'No pudimos completar la operación',
  ]) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final message = data['message'];
        if (message is List) return message.join(', ');
        if (message is String && message.isNotEmpty) return message;
      }
      return error.message ?? fallback;
    }
    return fallback;
  }

  dynamic _unwrap(dynamic value) {
    if (value is Map<String, dynamic> && value.containsKey('data')) {
      return value['data'];
    }
    return value;
  }
}
