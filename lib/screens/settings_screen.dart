import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/dio_client.dart';
import '../core/constants/api_constants.dart';
import '../core/router/role_guard.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/theme_provider.dart';
import '../features/controllers/profile_controller.dart';
import '../shared/widgets/server_url_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.controller});

  final ProfileController? controller;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? ProfileController();
  }

  Future<void> _performSignOut() async {
    try {
      await DioClient.instance.post(ApiConstants.logout);
    } catch (_) {}
    await TokenStorage.instance.clear();
    if (!mounted) return;
    ref.read(currentUserRoleProvider.notifier).setRole(UserRole.member);
    context.go('/login');
  }

  void _onSignOut() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text(
          'Are you sure you want to sign out of your LibraryHub account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _performSignOut();
            },
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final user = TokenStorage.instance.currentUser;
    if (user == null || user.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to change your password.')),
      );
      return;
    }

    final newPassCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submit() async {
              final nextPass = newPassCtrl.text;
              final confirm = confirmCtrl.text;
              if (nextPass.length < 8) {
                setDialogState(() {
                  errorMsg = 'Password must be at least 8 characters.';
                });
                return;
              }
              if (nextPass != confirm) {
                setDialogState(() {
                  errorMsg = 'Passwords do not match.';
                });
                return;
              }

              setDialogState(() {
                saving = true;
                errorMsg = null;
              });
              try {
                await DioClient.instance.put(
                  ApiConstants.userById(user.id),
                  body: {'password': nextPass},
                );
                if (!dialogCtx.mounted) return;
                Navigator.of(dialogCtx).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Password updated successfully.'),
                  ),
                );
              } on DioException catch (e) {
                final apiEx = ApiException.fromDioException(e);
                setDialogState(() {
                  errorMsg = apiEx.fieldError('password') ?? apiEx.message;
                  saving = false;
                });
              } catch (_) {
                setDialogState(() {
                  errorMsg = 'Unable to update password right now.';
                  saving = false;
                });
              }
            }

            return AlertDialog(
              title: const Text('Change Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: newPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password (min 8 chars)',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: true,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'Confirm new password',
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      errorText: errorMsg,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: saving ? null : submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, 42),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );

    newPassCtrl.dispose();
    confirmCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final user = TokenStorage.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (user != null) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isDark
                            ? AppColors.darkPrimaryContainer
                            : AppColors.primarySoft,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${user.email} · ${user.role.label}'),
                      trailing: TextButton(
                        onPressed: () => context.push('/edit-profile'),
                        child: const Text('Edit'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],

                Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: SwitchListTile(
                    secondary: const Icon(Icons.notifications_none_rounded),
                    title: const Text(
                      'Due date reminders',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Alerts for borrowed books due soon or overdue',
                      style: TextStyle(fontSize: 12.5, color: textSecondary),
                    ),
                    value: _controller.dueDateReminders,
                    onChanged: _controller.toggleDueDateReminders,
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  'Appearance & Connectivity',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: Icon(
                          isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_outlined,
                        ),
                        title: const Text(
                          'Dark Mode',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          isDark
                              ? 'Dark slate theme active'
                              : 'Clean light theme active',
                          style: TextStyle(fontSize: 12.5, color: textSecondary),
                        ),
                        value: ref.watch(themeModeProvider) == ThemeMode.dark,
                        onChanged: (_) {
                          _controller.toggleTheme();
                          ref.read(themeModeProvider.notifier).toggle();
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.dns_outlined),
                        title: const Text(
                          'API Server URL',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          DioClient.instance.baseUrl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await showServerUrlDialog(context);
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  'Security & Session',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.lock_outline_rounded),
                        title: const Text(
                          'Change password',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _showChangePasswordDialog,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.logout_rounded,
                          color: AppColors.error,
                        ),
                        title: const Text(
                          'Sign out',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                        onTap: _onSignOut,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
