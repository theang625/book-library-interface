import '../models/user_model.dart';
import '../storage/token_storage.dart';

class RoleGuard {
  RoleGuard._();

  static bool isAuthenticated() {
    return TokenStorage.instance.isAuthenticated;
  }

  static bool hasRole(UserRole requiredRole) {
    return TokenStorage.instance.hasRole(requiredRole);
  }

  static bool hasPermission(String permission) {
    return TokenStorage.instance.hasPermission(permission);
  }

  static bool isAdmin() {
    return TokenStorage.instance.role == UserRole.admin;
  }

  static bool isLibrarianOrAdmin() {
    final role = TokenStorage.instance.role;
    return role == UserRole.librarian || role == UserRole.admin;
  }

  static bool canManageBooks() {
    return hasPermission('books:write') || isLibrarianOrAdmin();
  }

  static bool canManageMembers() {
    return hasPermission('members:manage') || isAdmin();
  }
}
