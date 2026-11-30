import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sandbox/data-layer/services/local_storage_service.dart';

class NetworkService {
  /// Called when the server answers 401 to an authenticated request (saved
  /// credentials are wrong or no longer valid). The app uses it to sign the
  /// user out and return to the login screen.
  static FutureOr<void> Function()? onUnauthorized;

  static Future<Map<String, String>> _headers() async {
    final Map<String, String>? credentials =
        await LocalStorageService.getAccountCredentials();

    final String auth = base64Encode(
      utf8.encode(
        '${credentials?['username']}:${credentials?['password']}',
      ),
    );

    return {
      'Authorization': 'Basic $auth',

      // Prevent browser/proxy caching of API responses.
      'Cache-Control': 'no-cache, no-store, must-revalidate',
      'Pragma': 'no-cache',
      'Expires': '0',
    };
  }

  static http.Response _checkAuthorized(http.Response response) {
    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }
    return response;
  }

  static Future<http.Response> get(String url) async {
    return _checkAuthorized(
      await http.get(
        Uri.parse(url),
        headers: await _headers(),
      ),
    );
  }

  static Future<http.Response> delete(String url) async {
    return _checkAuthorized(
      await http.delete(
        Uri.parse(url),
        headers: await _headers(),
      ),
    );
  }
}
