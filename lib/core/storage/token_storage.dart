import '../models/user_model.dart';

class TokenStorage {
  TokenStorage._();
  static final TokenStorage instance = TokenStorage._();

  String? _token;
  UserModel? _currentUser;

  String? get token => _token;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  UserRole get role => _currentUser?.role ?? UserRole.member;
  List<String> get permissions => _currentUser?.permissions ?? [];

  void saveAuthData({
    required String token,
    required UserModel user,
  }) {
    _token = token;
    _currentUser = user;
  }

  void clear() {
    _token = null;
    _currentUser = null;
  }

  bool hasPermission(String permission) {
    if (_currentUser == null) return false;
    return _currentUser!.hasPermission(permission);
  }

  bool hasRole(UserRole requiredRole) {
    if (_currentUser == null) return false;
    return _currentUser!.role == requiredRole ||
        _currentUser!.role == UserRole.admin;
  }
}
