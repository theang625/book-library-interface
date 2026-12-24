import 'package:flutter/material.dart';

import '../../core/api/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../core/storage/token_storage.dart';

class ProfileController extends ChangeNotifier {
  String get name => TokenStorage.instance.currentUser?.name ?? 'Maya Lin';
  String get email =>
      TokenStorage.instance.currentUser?.email ?? 'maya@libraryhub.org';
  String get role =>
      TokenStorage.instance.currentUser?.role.label ?? 'LibraryHub Member';

  int activeLoansCount = 2;
  bool dueDateReminders = true;
  String themeName = 'Light';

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
    TokenStorage.instance.clear();
    notifyListeners();
  }
}
