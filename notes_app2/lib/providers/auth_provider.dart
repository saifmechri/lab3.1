import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  dynamic _user;
  dynamic get user => _user;

  /// Stable user id accessor.
  /// Appwrite models may expose the id as `$id` or `id` depending on the SDK/model.
  /// This getter tries common locations and returns null if none found.
  String? get userId {
    if (_user == null) return null;
    try {
      final dynamic u = _user;
      // Try common property names used by Appwrite SDK models
      try {
        final id = u.$id;
        if (id != null) return id.toString();
      } catch (_) {}
      try {
        final id = u.id;
        if (id != null) return id.toString();
      } catch (_) {}
      // If it's a Map-like object
      try {
        if (u is Map && u.containsKey('\$id')) return u['\$id']?.toString();
      } catch (_) {}
    } catch (_) {}
    return null;
  }

  bool _loading = true;
  bool get loading => _loading;

  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _checkUserStatus();
  }

  Future<void> _checkUserStatus() async {
    try {
      _user = await _authService.getCurrentUser();
      if (_user == null) {
        // Gather diagnostic info to help debug web session / CORS issues
        try {
          final diag = await _authService.diagnoseSession();
          debugPrint('Auth diagnostic: $diag');
        } catch (e) {
          debugPrint('Auth diagnostic failed: $e');
        }
      }
    } catch (e) {
      _user = null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register(String email, String password, String name) async {
    try {
      await _authService.createAccount(email, password, name);
      _user = await _authService.getCurrentUser();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Registration error: $e');
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      await _authService.login(email, password);
      _user = await _authService.getCurrentUser();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Login error: $e');
      return false;
    }
  }

  Future<bool> logout() async {
    try {
      await _authService.logout();
      _user = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Logout error: $e');
      return false;
    }
  }
}
