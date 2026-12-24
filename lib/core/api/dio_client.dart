import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../constants/api_constants.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient._();
  static final DioClient instance = DioClient._();

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);

  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final request = await _client.postUrl(url);
      AuthInterceptor.headers.forEach((key, value) {
        request.headers.set(key, value);
      });

      if (body != null) {
        request.add(utf8.encode(jsonEncode(body)));
      }

      final response =
          await request.close().timeout(const Duration(seconds: 10));
      return await _handleResponse('POST', url, response);
    } on ApiException {
      rethrow;
    } on SocketException catch (e) {
      debugPrint('[API] POST $url failed (SocketException): $e');
      throw ApiException(
        message: 'Cannot connect to server (${url.host}:${url.port}). '
            'Make sure your backend is running.',
      );
    } on TimeoutException catch (e) {
      debugPrint('[API] POST $url timed out: $e');
      throw ApiException(
        message: 'Connection to server timed out.',
      );
    }
  }

  Future<Map<String, dynamic>> get(String endpoint) async {
    final url = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    try {
      final request = await _client.getUrl(url);
      AuthInterceptor.headers.forEach((key, value) {
        request.headers.set(key, value);
      });

      final response =
          await request.close().timeout(const Duration(seconds: 10));
      return await _handleResponse('GET', url, response);
    } on ApiException {
      rethrow;
    } on SocketException catch (e) {
      debugPrint('[API] GET $url failed (SocketException): $e');
      throw ApiException(
        message: 'Cannot connect to server (${url.host}:${url.port}). '
            'Make sure your backend is running.',
      );
    } on TimeoutException catch (e) {
      debugPrint('[API] GET $url timed out: $e');
      throw ApiException(
        message: 'Connection to server timed out.',
      );
    }
  }

  Future<Map<String, dynamic>> _handleResponse(
    String method,
    Uri url,
    HttpClientResponse response,
  ) async {
    final responseBody = await response.transform(utf8.decoder).join();
    debugPrint('[API] $method $url -> ${response.statusCode}');

    Map<String, dynamic> jsonResponse;
    if (responseBody.trim().isEmpty) {
      jsonResponse = <String, dynamic>{};
    } else {
      try {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic>) {
          jsonResponse = decoded;
        } else {
          jsonResponse = {'data': decoded};
        }
      } catch (_) {
        throw ApiException(
          message: 'Unexpected server response (${response.statusCode})',
          statusCode: response.statusCode,
          data: responseBody,
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonResponse;
    }

    throw ApiException(
      message: _extractErrorMessage(jsonResponse, response.statusCode),
      statusCode: response.statusCode,
      data: jsonResponse,
    );
  }

  String _extractErrorMessage(Map<String, dynamic> json, int statusCode) {
    final message = json['message']?.toString();
    if (message != null && message.isNotEmpty) {
      return message;
    }
    final errors = json['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstValue = errors.values.first;
      if (firstValue is List && firstValue.isNotEmpty) {
        return firstValue.first.toString();
      }
      return firstValue.toString();
    }
    return 'Request failed ($statusCode)';
  }
}
