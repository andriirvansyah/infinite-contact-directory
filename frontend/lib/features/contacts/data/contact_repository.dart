import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'contact_model.dart';

class ContactRepository {
  final ApiClient _apiClient;
  final bool _demoMode;
  late final List<ContactModel> _demoContacts =
      _demoMode ? _createDemoContacts() : [];

  ContactRepository(this._apiClient, {bool? demoMode})
      : _demoMode = demoMode ?? AppConfig.isDemoMode;

  Future<PaginatedContacts> fetchContacts({
    int page = 1,
    int limit = AppConfig.defaultPageSize,
  }) async {
    if (_demoMode) {
      return _paginate(_demoContacts, page: page, limit: limit);
    }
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
    if (_demoMode) {
      final normalized = query.trim().toLowerCase();
      final matches = _demoContacts.where((contact) {
        return [
          contact.fullName,
          contact.phoneNumber,
          contact.whatsappNumber,
          contact.email,
        ].any((value) => value.toLowerCase().contains(normalized));
      }).toList();
      return _paginate(matches, page: page, limit: limit);
    }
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
    if (_demoMode) {
      return _demoContacts.firstWhere(
        (contact) => contact.id == id,
        orElse: () => throw const ApiException(
          message: 'Kontak tidak ditemukan di data demo.',
        ),
      );
    }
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
    if (_demoMode) {
      final now = DateTime.now();
      final contact = _fromForm(
        id: 'demo-${now.microsecondsSinceEpoch}',
        input: input,
        createdAt: now,
      );
      _demoContacts.insert(0, contact);
      return contact;
    }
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
    if (_demoMode) {
      final index = _demoContacts.indexWhere((contact) => contact.id == id);
      if (index < 0) {
        throw const ApiException(message: 'Kontak tidak ditemukan di data demo.');
      }
      final updated = _fromForm(
        id: id,
        input: input,
        createdAt: _demoContacts[index].createdAt,
        photoUrl: input.removePhoto
            ? ''
            : (input.photoFilePath ?? _demoContacts[index].photoUrl),
      );
      _demoContacts[index] = updated;
      return updated;
    }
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
    if (_demoMode) {
      _demoContacts.removeWhere((contact) => contact.id == id);
      return;
    }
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

  ContactModel _fromForm({
    required String id,
    required ContactFormData input,
    DateTime? createdAt,
    String photoUrl = '',
  }) {
    final now = DateTime.now();
    return ContactModel(
      id: id,
      userId: 'offline-demo-user',
      fullName: input.fullName.trim(),
      phoneNumber: input.phoneNumber.trim(),
      whatsappNumber: input.whatsappNumber.trim(),
      instagram: input.instagram.trim(),
      facebook: input.facebook.trim(),
      tiktok: input.tiktok.trim(),
      telegram: input.telegram.trim(),
      email: input.email.trim(),
      photoUrl: input.removePhoto ? '' : (input.photoFilePath ?? photoUrl),
      address: input.address.trim(),
      notes: input.notes.trim(),
      createdAt: createdAt ?? now,
      updatedAt: now,
    );
  }

  PaginatedContacts _paginate(
    List<ContactModel> contacts, {
    required int page,
    required int limit,
  }) {
    final safePage = page < 1 ? 1 : page;
    final safeLimit = limit < 1 ? 1 : limit;
    final start = (safePage - 1) * safeLimit;
    final items = start >= contacts.length
        ? <ContactModel>[]
        : contacts.skip(start).take(safeLimit).toList();
    final totalPages = contacts.isEmpty ? 1 : (contacts.length / safeLimit).ceil();
    return PaginatedContacts(
      items: items,
      meta: PaginationMeta(
        page: safePage,
        limit: safeLimit,
        total: contacts.length,
        totalPages: totalPages,
        hasNextPage: safePage < totalPages,
        hasPrevPage: safePage > 1,
      ),
    );
  }

  List<ContactModel> _createDemoContacts() {
    const records = [
      ('Alya Putri', '08000000001', 'alya@contoh.test', 'Jl. Melati No. 12'),
      ('Bima Saputra', '08000000002', 'bima@contoh.test', 'Jl. Kenanga No. 8'),
      ('Citra Lestari', '08000000003', 'citra@contoh.test', 'Jl. Mawar No. 21'),
      ('Dimas Pratama', '08000000004', 'dimas@contoh.test', 'Jl. Anggrek No. 4'),
      ('Eka Maharani', '08000000005', 'eka@contoh.test', 'Jl. Cendana No. 17'),
      ('Farhan Akbar', '08000000006', 'farhan@contoh.test', 'Jl. Flamboyan No. 6'),
      ('Gita Permata', '08000000007', 'gita@contoh.test', 'Jl. Dahlia No. 2'),
      ('Hendra Wijaya', '08000000008', 'hendra@contoh.test', 'Jl. Kamboja No. 15'),
      ('Intan Sari', '08000000009', 'intan@contoh.test', 'Jl. Teratai No. 9'),
      ('Joko Santoso', '08000000010', 'joko@contoh.test', 'Jl. Merpati No. 23'),
      ('Kirana Dewi', '08000000011', 'kirana@contoh.test', 'Jl. Cemara No. 10'),
      ('Lukman Hakim', '08000000012', 'lukman@contoh.test', 'Jl. Pinus No. 5'),
      ('Maya Anggraini', '08000000013', 'maya@contoh.test', 'Jl. Akasia No. 14'),
      ('Nanda Ramadhan', '08000000014', 'nanda@contoh.test', 'Jl. Pahlawan No. 3'),
      ('Oki Firmansyah', '08000000015', 'oki@contoh.test', 'Jl. Merdeka No. 19'),
    ];
    return [
      for (var index = 0; index < records.length; index++)
        ContactModel(
          id: 'demo-${index + 1}',
          userId: 'offline-demo-user',
          fullName: records[index].$1,
          phoneNumber: records[index].$2,
          whatsappNumber: records[index].$2,
          email: records[index].$3,
          address: records[index].$4,
          notes: 'Kontak contoh untuk menjelajahi aplikasi secara offline.',
        ),
    ];
  }
}

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepository(ref.watch(apiClientProvider));
});
