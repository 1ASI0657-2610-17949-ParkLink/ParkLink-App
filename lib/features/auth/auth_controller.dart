import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/models/models.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._apiClient);

  final ApiClient _apiClient;
  PublicUser? user;
  bool isLoading = false;
  bool isInitialized = false;
  String? errorMessage;

  Future<void> restore() async {
    if (isInitialized) return;
    final token = await _apiClient.restoreToken();
    if (token != null) {
      try {
        user = await _apiClient.get(
          '/auth/me',
          (value) => PublicUser.fromJson(value as Map<String, dynamic>),
        );
      } catch (_) {
        await _apiClient.clearToken();
      }
    }
    isInitialized = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    await _authenticate('/auth/login', {'email': email, 'password': password});
  }

  Future<void> registerDriver({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String plateNumber,
  }) async {
    await _authenticate('/auth/register-driver', {
      'fullName': fullName,
      'email': email,
      'password': password,
      'phone': phone,
      'plateNumber': plateNumber,
    });
  }

  Future<void> registerOwner({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required String ownerType,
    required String bankAccount,
  }) async {
    await _authenticate('/auth/register-owner', {
      'fullName': fullName,
      'email': email,
      'password': password,
      'phone': phone,
      'ownerType': ownerType,
      'bankAccount': bankAccount,
    });
  }

  Future<void> logout() async {
    user = null;
    await _apiClient.clearToken();
    notifyListeners();
  }

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _apiClient.post(
        path,
        body,
        (value) => AuthTokenResponse.fromJson(value as Map<String, dynamic>),
      );
      await _apiClient.persistToken(response.accessToken);
      user = response.user;
    } catch (error) {
      errorMessage = _apiClient.errorMessage(
        error,
        'No pudimos iniciar sesión',
      );
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
