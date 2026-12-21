import 'package:flutter/material.dart';

class ProfileController extends ChangeNotifier {
  String name = 'Maya Lin';
  String email = 'maya@libraryhub.org';
  String role = 'LibraryHub member';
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
}
