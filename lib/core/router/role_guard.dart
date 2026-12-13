import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple role representation used for gating staff-only UI controls.
enum UserRole {
  admin,
  librarian,
  member;

  bool get isStaff => this == UserRole.admin || this == UserRole.librarian;

  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'librarian':
        return UserRole.librarian;
      default:
        return UserRole.member;
    }
  }
}

/// Defaults to [UserRole.librarian] so catalog management features are usable
/// during standalone development; wire this to the real auth state once merged.
final currentUserRoleProvider =
    NotifierProvider<CurrentUserRoleNotifier, UserRole>(
  CurrentUserRoleNotifier.new,
);

class CurrentUserRoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() => UserRole.librarian;

  void setRole(UserRole role) {
    state = role;
  }
}

class RoleGuard {
  RoleGuard._();

  static bool canManageCatalog(UserRole role) => role.isStaff;
  static bool canImportGoogleBooks(UserRole role) => role.isStaff;
}
