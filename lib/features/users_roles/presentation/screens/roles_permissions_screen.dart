import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/users_roles_repository.dart';

/// Admin-only Roles & Permissions screen (Screen #16).
class RolesPermissionsScreen extends StatefulWidget {
  const RolesPermissionsScreen({super.key});

  @override
  State<RolesPermissionsScreen> createState() => _RolesPermissionsScreenState();
}

class _RolesPermissionsScreenState extends State<RolesPermissionsScreen> {
  late final UsersRolesRepository _repo;
  List<RoleItem> _roles = const [];
  List<String> _permissions = const [];
  List<UserModel> _users = const [];
  UserModel? _selectedUser;
  Set<String> _selectedRoles = {};
  Set<String> _selectedPermissions = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = UsersRolesRepository(dio: DioClient.instance.dio);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.fetchRoles(),
        _repo.fetchPermissions(),
        _repo.fetchUsers(),
      ]);
      if (!mounted) return;
      final users = results[2] as List<UserModel>;
      setState(() {
        _roles = results[0] as List<RoleItem>;
        _permissions = results[1] as List<String>;
        _users = users;
        if (users.isNotEmpty && _selectedUser == null) {
          _selectUser(users.first);
        }
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiException.fromDioException(e).message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load roles and permissions.';
        _loading = false;
      });
    }
  }

  void _selectUser(UserModel user) {
    _selectedUser = user;
    _selectedRoles = user.roles.isNotEmpty
        ? user.roles.toSet()
        : {user.role.name};
    _selectedPermissions = user.permissions.toSet();
  }

  Future<void> _createRoleDialog() async {
    final controller = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Role'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Role name',
            hintText: 'e.g. catalog_editor',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (created == true && controller.text.trim().isNotEmpty) {
      try {
        await _repo.createRole(controller.text.trim());
        if (mounted) _load();
      } on DioException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ApiException.fromDioException(e).message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _saveAssignments() async {
    final user = _selectedUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await Future.wait([
        _repo.assignRoles(user.id, _selectedRoles.toList()),
        _repo.assignPermissions(user.id, _selectedPermissions.toList()),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated roles & permissions for ${user.name}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiException.fromDioException(e).message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roles & Permissions'),
        actions: [
          IconButton(
            tooltip: 'Create Role',
            onPressed: _createRoleDialog,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Select User',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedUser?.id,
                      items: _users
                          .map(
                            (u) => DropdownMenuItem(
                              value: u.id,
                              child: Text('${u.name} (${u.email})'),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        final match =
                            _users.where((u) => u.id == id).firstOrNull;
                        if (match != null) {
                          setState(() => _selectUser(match));
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Assigned Roles',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _roles.map((r) {
                        final selected = _selectedRoles.contains(r.name);
                        return FilterChip(
                          label: Text(r.name),
                          selected: selected,
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedRoles.add(r.name);
                              } else {
                                _selectedRoles.remove(r.name);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Granular Permissions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_permissions.isEmpty)
                      const Text(
                        'No permissions returned by server.',
                        style: TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _permissions.map((perm) {
                          final selected = _selectedPermissions.contains(perm);
                          return FilterChip(
                            label: Text(perm),
                            selected: selected,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedPermissions.add(perm);
                                } else {
                                  _selectedPermissions.remove(perm);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _saveAssignments,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Assignments'),
                    ),
                  ],
                ),
    );
  }
}
