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
  final List<String> roles;
  final List<String> permissions;
  final bool isActive;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.roles = const [],
    required this.permissions,
    this.isActive = true,
  });

  bool get isAdmin => role == UserRole.admin || roles.contains('admin');
  bool get isLibrarian =>
      role == UserRole.librarian || roles.contains('librarian');
  bool get isMember => role == UserRole.member && !isAdmin && !isLibrarian;

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    List<String>? roles,
    List<String>? permissions,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final parsedRoles = <String>[];
    String? roleValue = json['role'] as String?;
    if (json['roles'] is List) {
      final rolesList = json['roles'] as List<dynamic>;
      for (final item in rolesList) {
        final name = item is Map ? item['name']?.toString() : item?.toString();
        if (name != null && name.isNotEmpty) {
          parsedRoles.add(name);
        }
      }
      if (roleValue == null && parsedRoles.isNotEmpty) {
        roleValue = parsedRoles.first;
      }
    }
    if (roleValue != null &&
        roleValue.isNotEmpty &&
        !parsedRoles.contains(roleValue)) {
      parsedRoles.add(roleValue);
    }

    final lowerRoles = parsedRoles.map((r) => r.toLowerCase()).toSet();
    final UserRole resolvedRole;
    if (lowerRoles.contains('admin')) {
      resolvedRole = UserRole.admin;
    } else if (lowerRoles.contains('librarian') ||
        lowerRoles.contains('staff')) {
      resolvedRole = UserRole.librarian;
    } else {
      resolvedRole = UserRole.fromString(roleValue);
    }

    final rawPermissions = json['permissions'] as List<dynamic>?;
    final parsedPermissions = rawPermissions
            ?.map((e) => e is Map ? (e['name'] ?? '').toString() : e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        <String>[];

    final activeRaw = json['is_active'];
    final statusRaw = json['status']?.toString().toLowerCase();
    final isActive = activeRaw != null
        ? (activeRaw == true || activeRaw == 1 || activeRaw == '1')
        : (statusRaw == null || statusRaw == 'active');

    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: resolvedRole,
      roles: parsedRoles,
      permissions: parsedPermissions,
      isActive: isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.name,
      'roles': roles,
      'permissions': permissions,
      'is_active': isActive,
    };
  }

  bool hasPermission(String permission) {
    if (role == UserRole.admin) return true;
    return permissions.contains(permission);
  }
}
