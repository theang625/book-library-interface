import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Override at build/run time with:
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  // Auth
  static const String login = '/login';
  static const String register = '/register';
  static const String logout = '/logout';
  static const String me = '/me';

  // Books
  static const String books = '/books';
  static String bookById(int id) => '/books/$id';
  static String bookInventory(int id) => '/books/$id/inventory';

  // Categories
  static const String categories = '/categories';
  static String categoryById(int id) => '/categories/$id';

  // Book Copies & Inventory
  static const String bookCopies = '/book-copies';
  static const String bookCopiesBulk = '/book-copies/bulk';
  static String bookCopyById(int id) => '/book-copies/$id';
  static String bookCopyByBarcode(String barcode) =>
      '/book-copies/barcode/$barcode';
  static String bookCopiesForBook(int bookId) => '/books/$bookId/copies';
  static const String inventory = '/inventory';
  static const String inventorySummary = '/inventory/summary';

  // Loans & Circulation
  static const String loans = '/loans';
  static const String overdueLoans = '/loans/overdue';
  static const String myLoans = '/loans/my-loans';
  static const String borrow = '/borrow';
  static String returnLoan(int id) => '/loans/$id/return';

  // Google Books
  static const String googleBooksSearch = '/google-books/search';
  static String googleBookById(String id) => '/google-books/$id';
  static const String googleBooksImport = '/google-books/import';

  // AI Assistant
  static const String aiRecommendations = '/ai/recommendations';
  static String aiSummarize(int id) => '/ai/summarize/$id';
  static const String aiChat = '/ai/chat';

  // Dashboard
  static const String dashboardStats = '/dashboard/stats';
  static const String dashboardPopularBooks = '/dashboard/popular-books';
  static const String dashboardRecentActivities = '/dashboard/recent-activities';
  static const String dashboardCharts = '/dashboard/charts';

  // Users & Roles
  static const String users = '/users';
  static String userById(dynamic id) => '/users/$id';
  static const String roles = '/roles';
  static const String permissions = '/permissions';
  static String userRoles(dynamic id) => '/users/$id/roles';
  static String userPermissions(dynamic id) => '/users/$id/permissions';

  // Storage keys
  static const String tokenKey = 'auth_access_token';
  static const String roleKey = 'auth_user_role';
  static const String baseUrlKey = 'api_base_url';
  static const String themeModeKey = 'app_theme_mode';
}
