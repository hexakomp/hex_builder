/// User model representing authenticated session data from FastAPI /users/me.
class UserModel {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final bool isSuperuser;
  final String? token;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    this.userId = '',
    required this.name,
    this.email = '',
    this.role = 'staff',
    this.isActive = true,
    this.isSuperuser = false,
    this.token,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin' || isSuperuser;

  UserModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? email,
    String? role,
    bool? isActive,
    bool? isSuperuser,
    String? token,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      isSuperuser: isSuperuser ?? this.isSuperuser,
      token: token ?? this.token,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'full_name': name,
      'name': name,
      'email': email,
      'role': role,
      'is_active': isActive,
      'is_superuser': isSuperuser,
      'token': token,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final uid = map['user_id']?.toString() ?? map['email']?.toString() ?? '';
    final fullName = map['full_name']?.toString() ??
        map['name']?.toString() ??
        uid;
    return UserModel(
      id: map['id']?.toString() ?? '',
      userId: uid,
      name: fullName.isNotEmpty ? fullName : uid,
      email: map['email']?.toString() ?? uid,
      role: map['role']?.toString() ?? 'staff',
      isActive: map['is_active'] is bool ? map['is_active'] as bool : true,
      isSuperuser:
          map['is_superuser'] is bool ? map['is_superuser'] as bool : false,
      token: map['token']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      UserModel.fromMap(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId;

  @override
  int get hashCode => id.hashCode ^ userId.hashCode;
}
