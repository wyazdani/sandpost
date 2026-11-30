import 'package:flutter/material.dart';
import 'package:sandbox/data-layer/models/standard_response.dart';
import 'package:sandbox/data-layer/services/account_service.dart';
import 'package:sandbox/data-layer/services/local_storage_service.dart';

class AccountProvider extends ChangeNotifier {
  bool isLoading = false;
  String? username;
  String? password;

  /// Message shown on the login screen (failed login, expired session, ...).
  String? errorMessage;

  void setAccount({
    String? currentUsername,
    String? currentPassword,
  }) {
    username = currentUsername ?? username;
    password = currentPassword ?? password;

    // Typing again dismisses the previous error.
    if (errorMessage != null) {
      errorMessage = null;
      notifyListeners();
    }
  }

  void setError(String? message) {
    errorMessage = message;
    notifyListeners();
  }

  Future<bool> isLoggedIn() async {
    Map<String, String>? savedCredentials = await LocalStorageService.getAccountCredentials();
    return savedCredentials != null;
  }

  Future<bool> login() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    final StandardResponse? standardResponse = await AccountService.login(
      username: username ?? '',
      password: password ?? '',
    );
    final bool success = standardResponse?.success ?? false;
    if (success) {
      await LocalStorageService.setAccountCredentials(
        username: username!,
        password: password!,
      );
    } else if (standardResponse == null) {
      // No usable answer: server down, network error, unexpected response.
      errorMessage = 'Could not sign in. Check your connection and try again.';
    } else {
      errorMessage = 'Invalid username or password.';
    }
    isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> logout() async {
    isLoading = true;
    notifyListeners();
    await LocalStorageService.clear();
    // Forget the typed credentials too, so the empty login form really is empty.
    username = null;
    password = null;
    isLoading = false;
    notifyListeners();
  }

  void clear() {
    isLoading = false;
    username = null;
    password = null;
    errorMessage = null;
  }
}
