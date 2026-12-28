import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/user_model.dart';

class RoleItem {
  const RoleItem({required this.id, required this.name});

  final String id;
  final String name;

  factory RoleItem.fromJson(Map<String, dynamic> json) {
    return RoleItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

class UsersRolesRepository {
  UsersRolesRepository({required this.dio});

  final Dio dio;

  Future<List<UserModel>> fetchUsers({String? search, int page = 1}) async {
    final res = await dio.get<dynamic>(
      ApiConstants.users,
      queryParameters: {
        'page': page,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(UserModel.fromJson)
          .toList();
    }
    return const [];
  }

  Future<UserModel> fetchUserById(String id) async {
    final res = await dio.get<dynamic>(ApiConstants.userById(id));
    final raw = res.data is Map<String, dynamic>
        ? (res.data['user'] is Map<String, dynamic>
            ? res.data['user'] as Map<String, dynamic>
            : (res.data['data'] is Map<String, dynamic>
                ? res.data['data'] as Map<String, dynamic>
                : res.data as Map<String, dynamic>))
        : <String, dynamic>{};
    return UserModel.fromJson(raw);
  }

  Future<UserModel> updateUser(
    String id, {
    String? name,
    String? email,
    bool? isActive,
    String? password,
  }) async {
    final statusValue = isActive != null
        ? (isActive ? 'active' : 'inactive')
        : null;
    final res = await dio.put<dynamic>(
      ApiConstants.userById(id),
      data: {
        'name': ?name,
        'email': ?email,
        'status': ?statusValue,
        'password': ?password,
      },
    );
    final raw = res.data is Map<String, dynamic>
        ? (res.data['user'] is Map<String, dynamic>
            ? res.data['user'] as Map<String, dynamic>
            : (res.data['data'] is Map<String, dynamic>
                ? res.data['data'] as Map<String, dynamic>
                : res.data as Map<String, dynamic>))
        : <String, dynamic>{};
    return UserModel.fromJson(raw);
  }

  Future<void> deleteUser(String id) async {
    await dio.delete<dynamic>(ApiConstants.userById(id));
  }

  Future<List<RoleItem>> fetchRoles() async {
    final res = await dio.get<dynamic>(ApiConstants.roles);
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(RoleItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<RoleItem> createRole(String name) async {
    final res = await dio.post<dynamic>(
      ApiConstants.roles,
      data: {'name': name.trim()},
    );
    final raw = res.data is Map<String, dynamic>
        ? (res.data['role'] is Map<String, dynamic>
            ? res.data['role'] as Map<String, dynamic>
            : (res.data['data'] is Map<String, dynamic>
                ? res.data['data'] as Map<String, dynamic>
                : res.data as Map<String, dynamic>))
        : <String, dynamic>{};
    return RoleItem.fromJson(raw);
  }

  Future<List<String>> fetchPermissions() async {
    final res = await dio.get<dynamic>(ApiConstants.permissions);
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw
          .map((e) => e is Map ? (e['name'] ?? '').toString() : e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  Future<void> assignRoles(String userId, List<String> roles) async {
    await dio.post<dynamic>(
      ApiConstants.userRoles(userId),
      data: {'roles': roles},
    );
  }

  Future<void> assignPermissions(
    String userId,
    List<String> permissions,
  ) async {
    await dio.post<dynamic>(
      ApiConstants.userPermissions(userId),
      data: {'permissions': permissions},
    );
  }
}
