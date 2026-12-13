import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Attaches the Sanctum Bearer token to outgoing requests and clears local
/// secure storage when the server responds with 401 Unauthorized.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.tokenStorage,
    this.onUnauthorized,
  });

  final TokenStorage tokenStorage;
  final void Function()? onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await tokenStorage.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      await tokenStorage.clear();
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}
