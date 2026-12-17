final class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.nama,
    required this.role,
    required this.isActive,
  });

  final String id;
  final String email;
  final String nama;
  final String role;
  final bool isActive;

  bool get isAdmin => role == 'ADMIN';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      role: (json['role'] ?? 'PETUGAS').toString(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'email': email,
        'nama': nama,
        'role': role,
        'is_active': isActive,
      };
}

final class AuthSession {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  final String token;
  final DateTime expiresAt;
  final AuthUser user;

  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now);

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: (json['token'] ?? '').toString(),
      expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()) ??
          DateTime.now().add(const Duration(hours: 24)),
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        'expires_at': expiresAt.toUtc().toIso8601String(),
        'user': user.toJson(),
      };
}
