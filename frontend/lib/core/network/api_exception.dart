import 'package:dio/dio.dart';

class FieldValidationError {
  final String field;
  final String message;

  const FieldValidationError({required this.field, required this.message});

  factory FieldValidationError.fromJson(Map<String, dynamic> json) {
    return FieldValidationError(
      field: (json['field'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
    );
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final List<FieldValidationError> errors;
  final bool isNetworkError;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errors = const [],
    this.isNetworkError = false,
  });

  factory ApiException.fromDioException(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return const ApiException(
        message: 'Koneksi ke server timeout. Periksa jaringan dan alamat API.',
        isNetworkError: true,
      );
    }

    if (err.type == DioExceptionType.connectionError) {
      return const ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan backend berjalan dan URL API sudah benar.',
        isNetworkError: true,
      );
    }

    final response = err.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final rawErrors = data['errors'];
      final parsedErrors = <FieldValidationError>[];
      if (rawErrors is List) {
        for (final item in rawErrors) {
          if (item is Map<String, dynamic>) {
            parsedErrors.add(FieldValidationError.fromJson(item));
          }
        }
      }
      final msg = data['message']?.toString().trim();
      final detailMsg = (parsedErrors.isNotEmpty && (msg == null || msg == 'Validasi input gagal'))
          ? parsedErrors.first.message
          : (msg?.isNotEmpty == true ? msg! : 'Terjadi kesalahan pada server.');
      return ApiException(
        message: detailMsg,
        statusCode: statusCode,
        errors: parsedErrors,
      );
    }

    return ApiException(
      message: err.message ?? 'Terjadi kesalahan jaringan yang tidak diketahui.',
      statusCode: statusCode,
      isNetworkError: response == null,
    );
  }

  @override
  String toString() => message;
}
