import 'package:material_ui/material_ui.dart';

import '../../core/api/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../core/models/user_model.dart';
import '../../core/storage/token_storage.dart';

class ProfileController extends ChangeNotifier {
  String get name => TokenStorage.instance.currentUser?.name ?? 'Guest';
  String get email =>
      TokenStorage.instance.currentUser?.email ?? '';
  String get role =>
      TokenStorage.instance.currentUser?.role.label ?? 'LibraryHub Member';

  int activeLoansCount = 0;
  bool dueDateReminders = true;
  String themeName = 'Light';

  void setActiveLoansCount(int count) {
    if (activeLoansCount == count) return;
    activeLoansCount = count;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      final response = await DioClient.instance.get(ApiConstants.me);
      final userJson = response['user'] as Map<String, dynamic>? ?? response;
      if (userJson.isNotEmpty) {
        final user = UserModel.fromJson(userJson);
        final token = TokenStorage.instance.token ?? '';
        TokenStorage.instance.saveAuthData(token: token, user: user);
        notifyListeners();
      }
    } catch (_) {}
  }

  void toggleDueDateReminders(bool value) {
    dueDateReminders = value;
    notifyListeners();
  }

  void toggleTheme() {
    themeName = themeName == 'Light' ? 'Dark' : 'Light';
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await DioClient.instance.post(ApiConstants.logout);
    } catch (_) {}
    await TokenStorage.instance.clear();
    notifyListeners();
  }
}
