import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/user.dart';

class AuthState extends ChangeNotifier {
  AuthState(this.api) {
    api.onSessionExpired = () {
      user = null;
      notifyListeners();
    };
  }

  final ApiClient api;
  AppUser? user;
  bool initializing = true;

  /// Restores a saved session on app start.
  Future<void> init() async {
    // Keep the brand splash up briefly even when there is no saved session.
    final splash = Future<void>.delayed(const Duration(milliseconds: 900));
    if (await api.tokens.refreshToken != null) {
      try {
        user = AppUser.fromJson(await api.get('/api/me'));
      } on ApiException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 403) {
          await api.tokens.clear();
        }
      }
    }
    await splash;
    initializing = false;
    notifyListeners();
  }

  /// Returns true if this phone has no account yet for [role].
  Future<bool> requestOtp(String phone, String role) async {
    final data = await api.postPublic('/api/auth/otp/request', {
      'phone': phone,
      'role': role,
    });
    return data['is_new_user'] as bool;
  }

  Future<void> verifyOtp(
    String phone,
    String role,
    String code, {
    String? fullName,
  }) async {
    final data = await api.postPublic('/api/auth/otp/verify', {
      'phone': phone,
      'role': role,
      'code': code,
      if (fullName != null && fullName.trim().isNotEmpty)
        'full_name': fullName.trim(),
    });
    await _signedIn(data);
  }

  /// [identifier] is a work email or a 10-digit mobile number.
  Future<void> staffLogin(String identifier, String password) async {
    final data = await api.postPublic('/api/auth/staff/login', {
      'identifier': identifier,
      'password': password,
    });
    await _signedIn(data);
  }

  Future<void> reloadUser() async {
    user = AppUser.fromJson(await api.get('/api/me'));
    notifyListeners();
  }

  Future<void> logout() async {
    final refresh = await api.tokens.refreshToken;
    if (refresh != null) {
      try {
        await api.postPublic('/api/auth/logout', {'refresh_token': refresh});
      } on ApiException {
        // Signing out locally still works if the server can't be reached.
      }
    }
    await api.tokens.clear();
    user = null;
    notifyListeners();
  }

  Future<void> _signedIn(dynamic data) async {
    await api.tokens.save(data['access_token'], data['refresh_token']);
    user = AppUser.fromJson(data['user']);
    notifyListeners();
  }
}
