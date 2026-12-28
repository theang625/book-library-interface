import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../storage/token_storage.dart';

export '../models/user_model.dart' show UserRole;

final currentUserRoleProvider =
    NotifierProvider<CurrentUserRoleNotifier, UserRole>(
  CurrentUserRoleNotifier.new,
);

class CurrentUserRoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() => TokenStorage.instance.role;

  void setRole(UserRole role) {
    state = role;
  }
}

class RoleGuard {
  RoleGuard._();

  static UserRole effectiveRole(UserRole providerRole) =>
      TokenStorage.instance.currentUser?.role ?? providerRole;

  static bool isAuthenticated() =>
      TokenStorage.instance.isAuthenticated;

  static bool hasRole(UserRole requiredRole) =>
      TokenStorage.instance.hasRole(requiredRole);

  static bool hasPermission(String permission) =>
      TokenStorage.instance.hasPermission(permission);

  static bool isAdmin() =>
      TokenStorage.instance.role == UserRole.admin;

  static bool isLibrarianOrAdmin() {
    final role = TokenStorage.instance.role;
    return role == UserRole.librarian || role == UserRole.admin;
  }

  static bool canManageBooks() =>
      hasPermission('books:write') || isLibrarianOrAdmin();

  static bool canManageCatalog(UserRole role) =>
      role == UserRole.admin || role == UserRole.librarian;

  static bool canImportGoogleBooks(UserRole role) =>
      canManageCatalog(role);

  static bool canManageMembers() =>
      hasPermission('members:manage') || isAdmin();
}
