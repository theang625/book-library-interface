class ApiConstants {
  ApiConstants._();

  /// Override at build/run time with:
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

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

  // Google Books
  static const String googleBooksSearch = '/google-books/search';
  static String googleBookById(String id) => '/google-books/$id';
  static const String googleBooksImport = '/google-books/import';

  // AI Assistant
  static const String aiRecommendations = '/ai/recommendations';
  static String aiSummarize(int id) => '/ai/summarize/$id';
  static const String aiChat = '/ai/chat';

  // Storage keys
  static const String tokenKey = 'auth_access_token';
  static const String roleKey = 'auth_user_role';
}
