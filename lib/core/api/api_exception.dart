import 'package:dio/dio.dart';

/// Unified exception mapped from Dio/Laravel API responses, including
/// Laravel 422 field-level validation errors.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isValidationError => statusCode == 422;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  /// Returns the first error string for a given form field (or `null`).
  String? fieldError(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  /// Convenience factory that parses a [DioException] into an [ApiException].
  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final rawMessage = data['message'];
      final message = rawMessage is String && rawMessage.isNotEmpty
          ? rawMessage
          : _defaultMessageForStatus(statusCode);

      final parsedErrors = <String, List<String>>{};
      final rawErrors = data['errors'];
      if (rawErrors is Map<String, dynamic>) {
        rawErrors.forEach((key, value) {
          if (value is List) {
            parsedErrors[key] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            parsedErrors[key] = [value.toString()];
          }
        });
      }

      return ApiException(
        message: message,
        statusCode: statusCode,
        fieldErrors: parsedErrors,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Connection timed out. Please try again.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Unable to reach the server. Check your connection.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          message: error.message ?? _defaultMessageForStatus(statusCode),
          statusCode: statusCode,
        );
    }
  }

  static String _defaultMessageForStatus(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:

        return 'Session expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'This action conflicts with existing data.';
      case 422:
        return 'Please fix the highlighted validation errors.';
      case 500:
        return 'Server error. Please try again later.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() => message;
}
