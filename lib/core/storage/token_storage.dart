import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/api_constants.dart';
import '../models/user_model.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage.instance;
});

class TokenStorage {
  TokenStorage._();

  static final TokenStorage instance = TokenStorage._();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _token;
  UserModel? _currentUser;

  String? get token => _token;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  UserRole get role => _currentUser?.role ?? UserRole.member;
  List<String> get permissions => _currentUser?.permissions ?? [];

  void saveAuthData({required String token, required UserModel user}) {
    _token = token;
    _currentUser = user;
    _storage.write(key: ApiConstants.tokenKey, value: token);
  }

  Future<String?> readToken() async {
    return _token ?? await _storage.read(key: ApiConstants.tokenKey);
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: ApiConstants.tokenKey, value: token);
  }

  Future<String?> readRole() async {
    return _currentUser?.role.name ??
        await _storage.read(key: ApiConstants.roleKey);
  }

  Future<void> saveRole(String role) async {
    await _storage.write(key: ApiConstants.roleKey, value: role);
  }

  Future<void> clear() async {
    _token = null;
    _currentUser = null;
    await _storage.delete(key: ApiConstants.tokenKey);
    await _storage.delete(key: ApiConstants.roleKey);
  }

  bool hasPermission(String permission) {
    return _currentUser?.hasPermission(permission) ?? false;
  }

  bool hasRole(UserRole requiredRole) {
    if (_currentUser == null) return false;
    return _currentUser!.role == requiredRole ||
        _currentUser!.role == UserRole.admin;
  }
}
