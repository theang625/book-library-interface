enum UserRole {
  member,
  librarian,
  admin;

  bool get isStaff => this == admin || this == librarian;

  static UserRole fromString(String? roleStr) {
    switch (roleStr?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'librarian':
      case 'staff':
        return UserRole.librarian;
      case 'member':
      default:
        return UserRole.member;
    }
  }

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Administrator';
      case UserRole.librarian:
        return 'Library Staff';
      case UserRole.member:
        return 'LibraryHub Member';
    }
  }
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final List<String> permissions;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.permissions,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final roleValue = json['role'] as String?;
    final rawPermissions = json['permissions'] as List<dynamic>?;

    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromString(roleValue),
      permissions:
          rawPermissions?.map((e) => e.toString()).toList() ?? <String>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.name,
      'permissions': permissions,
    };
  }

  bool hasPermission(String permission) {
    if (role == UserRole.admin) return true;
    return permissions.contains(permission);
  }
}
