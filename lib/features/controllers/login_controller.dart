import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../core/models/user_model.dart';
import '../../core/storage/token_storage.dart';

class LoginController extends ChangeNotifier {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;
  bool isLoading = false;
  String? errorMessage;

  void toggleObscurePassword() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      errorMessage = 'Please enter both email and password';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await DioClient.instance.post(
        ApiConstants.login,
        body: {
          'email': email,
          'password': password,
        },
      );

      final token = response['token']?.toString() ?? '';
      final userJson = response['user'] as Map<String, dynamic>? ?? {};
      final user = UserModel.fromJson(userJson);

      TokenStorage.instance.saveAuthData(token: token, user: user);
      await TokenStorage.instance.saveRole(user.role.name);

      isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      final apiEx = ApiException.fromDioException(e);
      isLoading = false;
      if (apiEx.isForbidden) {
        errorMessage =
            'Your account is inactive. Please contact the library administrator.';
      } else if (apiEx.isUnauthorized) {
        errorMessage = 'Invalid email or password.';
      } else {
        errorMessage = apiEx.message;
      }
      notifyListeners();
      return false;
    } on ApiException catch (e) {
      isLoading = false;
      errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      isLoading = false;
      errorMessage = 'Unable to connect to login server';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
