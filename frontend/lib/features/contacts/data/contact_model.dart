import '../../../core/config/app_config.dart';

class ContactModel {
  final String id;
  final String userId;
  final String fullName;
  final String phoneNumber;
  final String whatsappNumber;
  final String instagram;
  final String facebook;
  final String tiktok;
  final String telegram;
  final String email;
  final String photoUrl;
  final String address;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ContactModel({
    required this.id,
    required this.userId,
    required this.fullName,
    this.phoneNumber = '',
    this.whatsappNumber = '',
    this.instagram = '',
    this.facebook = '',
    this.tiktok = '',
    this.telegram = '',
    this.email = '',
    this.photoUrl = '',
    this.address = '',
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  String get resolvedPhotoUrl =>
      AppConfig.isDemoMode ? photoUrl : AppConfig.resolveMediaUrl(photoUrl);

  bool get hasPhoto => resolvedPhotoUrl.isNotEmpty;

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    return ContactModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      phoneNumber: (json['phoneNumber'] ?? '').toString(),
      whatsappNumber: (json['whatsappNumber'] ?? '').toString(),
      instagram: (json['instagram'] ?? '').toString(),
      facebook: (json['facebook'] ?? '').toString(),
      tiktok: (json['tiktok'] ?? '').toString(),
      telegram: (json['telegram'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      photoUrl: (json['photoUrl'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class ContactFormData {
  final String fullName;
  final String phoneNumber;
  final String whatsappNumber;
  final String instagram;
  final String facebook;
  final String tiktok;
  final String telegram;
  final String email;
  final String address;
  final String notes;
  final String? photoFilePath;
  final bool removePhoto;

  const ContactFormData({
    required this.fullName,
    this.phoneNumber = '',
    this.whatsappNumber = '',
    this.instagram = '',
    this.facebook = '',
    this.tiktok = '',
    this.telegram = '',
    this.email = '',
    this.address = '',
    this.notes = '',
    this.photoFilePath,
    this.removePhoto = false,
  });

  Map<String, dynamic> toMap() => {
        'fullName': fullName.trim(),
        'phoneNumber': phoneNumber.trim(),
        'whatsappNumber': whatsappNumber.trim(),
        'instagram': instagram.trim(),
        'facebook': facebook.trim(),
        'tiktok': tiktok.trim(),
        'telegram': telegram.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'notes': notes.trim(),
        if (removePhoto) 'removePhoto': true,
      };
}

class PaginationMeta {
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPrevPage;

  const PaginationMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPrevPage,
  });

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 50,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      hasNextPage: json['hasNextPage'] == true,
      hasPrevPage: json['hasPrevPage'] == true,
    );
  }
}

class PaginatedContacts {
  final List<ContactModel> items;
  final PaginationMeta meta;

  const PaginatedContacts({
    required this.items,
    required this.meta,
  });
}
