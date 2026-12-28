import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/dio_client.dart';
import '../../core/constants/api_constants.dart';
import '../../core/models/user_model.dart';
import '../../core/storage/token_storage.dart';

class RegisterController extends ChangeNotifier {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirmPassword = true;
  bool agreeToTerms = true;
  bool isLoading = false;
  String? errorMessage;

  void toggleObscurePassword() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  void toggleObscureConfirmPassword() {
    obscureConfirmPassword = !obscureConfirmPassword;
    notifyListeners();
  }

  void setAgreeToTerms(bool? value) {
    agreeToTerms = value ?? false;
    notifyListeners();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      errorMessage = 'Please fill in all required fields';
      notifyListeners();
      return false;
    }

    if (password.length < 8) {
      errorMessage = 'Password must be at least 8 characters';
      notifyListeners();
      return false;
    }

    if (password != confirmPassword) {
      errorMessage = 'Passwords do not match';
      notifyListeners();
      return false;
    }

    if (!agreeToTerms) {
      errorMessage = 'You must agree to the Terms and Borrowing Policy';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await DioClient.instance.post(
        ApiConstants.register,
        body: {
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': confirmPassword,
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
      if (apiEx.isValidationError && apiEx.fieldErrors.isNotEmpty) {
        final firstFieldErrors = apiEx.fieldErrors.values.first;
        errorMessage = firstFieldErrors.isNotEmpty
            ? firstFieldErrors.first
            : apiEx.message;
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
      errorMessage = 'Unable to connect to registration server';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }
}
