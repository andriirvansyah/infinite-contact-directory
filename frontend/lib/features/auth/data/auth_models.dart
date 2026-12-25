class UserModel {
  final String id;
  final String name;
  final String email;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class AuthSessionResult {
  final UserModel user;
  final String accessToken;
  final String refreshToken;

  const AuthSessionResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}

class ProfileResult {
  final UserModel user;
  final int totalContacts;

  const ProfileResult({
    required this.user,
    required this.totalContacts,
  });
}
