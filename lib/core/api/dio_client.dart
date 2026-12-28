import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient._() {
    _dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: TokenStorage.instance,
        onUnauthorized: () {
          if (!_unauthorizedController.isClosed) {
            _unauthorizedController.add(null);
          }
        },
      ),
    );
    _restoreSavedBaseUrl();
  }

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static final DioClient instance = DioClient._();
  final StreamController<void> _unauthorizedController =
      StreamController<void>.broadcast();

  Stream<void> get onUnauthorized => _unauthorizedController.stream;

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  Dio get dio => _dio;
  String get baseUrl => _dio.options.baseUrl;

  Future<void> _restoreSavedBaseUrl() async {
    try {
      final saved = await _storage.read(key: ApiConstants.baseUrlKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _dio.options.baseUrl = saved.trim();
      }
    } catch (_) {}
  }

  void setBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isNotEmpty) {
      _dio.options.baseUrl = trimmed;
      try {
        _storage.write(key: ApiConstants.baseUrlKey, value: trimmed);
      } catch (_) {}
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<dynamic>(
      path,
      queryParameters: queryParameters,
    );
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
  }) async {
    final response = await _dio.post<dynamic>(path, data: body);
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
  }) async {
    final response = await _dio.put<dynamic>(path, data: body);
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return <String, dynamic>{};
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await _dio.delete<dynamic>(path);
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return <String, dynamic>{};
  }
}

final dioClientProvider = Provider<Dio>((ref) {
  return DioClient.instance.dio;
});
