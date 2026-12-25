import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'contact_model.dart';

class ContactRepository {
  final ApiClient _apiClient;

  ContactRepository(this._apiClient);

  Future<PaginatedContacts> fetchContacts({
    int page = 1,
    int limit = AppConfig.defaultPageSize,
  }) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/contacts',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _parsePaginated(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<PaginatedContacts> searchContacts({
    required String query,
    int page = 1,
    int limit = AppConfig.defaultPageSize,
  }) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/contacts/search',
        queryParameters: {'q': query.trim(), 'page': page, 'limit': limit},
      );
      return _parsePaginated(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ContactModel> getContactById(String id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/contacts/$id',
      );
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};
      return ContactModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ContactModel> createContact(ContactFormData input) async {
    try {
      final dynamic body = await _buildRequestBody(input);
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/contacts',
        data: body,
      );
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};
      return ContactModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ContactModel> updateContact({
    required String id,
    required ContactFormData input,
  }) async {
    try {
      final dynamic body = await _buildRequestBody(input);
      final response = await _apiClient.dio.put<Map<String, dynamic>>(
        '/contacts/$id',
        data: body,
      );
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};
      return ContactModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteContact(String id) async {
    try {
      await _apiClient.dio.delete<Map<String, dynamic>>('/contacts/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<dynamic> _buildRequestBody(ContactFormData input) async {
    final fields = input.toMap();
    final photoPath = input.photoFilePath;
    if (photoPath != null && photoPath.isNotEmpty) {
      final filename = photoPath.split('/').last.split('\\').last;
      final formMap = <String, dynamic>{
        ...fields.map((k, v) => MapEntry(k, v.toString())),
        'photo': await MultipartFile.fromFile(photoPath, filename: filename),
      };
      return FormData.fromMap(formMap);
    }
    return fields;
  }

  PaginatedContacts _parsePaginated(Map<String, dynamic>? body) {
    final rawList = body?['data'] as List<dynamic>? ?? [];
    final items = rawList
        .whereType<Map<String, dynamic>>()
        .map(ContactModel.fromJson)
        .toList();
    final metaJson = body?['meta'] as Map<String, dynamic>? ?? {};
    return PaginatedContacts(
      items: items,
      meta: PaginationMeta.fromJson(metaJson),
    );
  }
}

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepository(ref.watch(apiClientProvider));
});
