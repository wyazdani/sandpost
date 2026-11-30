import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum LocalStorageKey {
  accountCredentials,
}

class LocalStorageService {
  static setAccountCredentials({
    required String username,
    required String password,
  }) async {
    SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      'accountCredentials',
      jsonEncode(
        {
          'username': username,
          'password': password,
        },
      ),
    );
  }

  static Future<Map<String, String>?> getAccountCredentials() async {
    try {
      SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
      final String? accountCredentials = sharedPreferences.getString('accountCredentials');
      if (accountCredentials == null) {
        return null;
      }
      final decoded = jsonDecode(accountCredentials);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((key, value) => MapEntry(key, value.toString()));
      }
    } catch (e, s) {
      print(e);
      print(s);
    }
    return null;
  }

  /// Forgets the saved login. Removes the one key we store instead of calling
  /// `SharedPreferences.clear()`: on web (shared_preferences_web 2.4.x) `clear()`
  /// deletes keys while iterating the live localStorage key list and throws
  /// "Concurrent modification during iteration". Awaited so callers can rely on
  /// the credentials being gone.
  static Future<void> clear() async {
    SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.remove(LocalStorageKey.accountCredentials.name);
  }
}
