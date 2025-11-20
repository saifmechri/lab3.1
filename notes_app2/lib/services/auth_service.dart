import 'package:appwrite/appwrite.dart' as aw;
import 'package:flutter/foundation.dart';
import 'appwrite_config.dart';

class AuthService {
  // Reference to Appwrite Account service
  late final aw.Account account;

  AuthService() {
    // Initialize the Account service with our Appwrite client
    account = aw.Account(getClient());
  }

  // Register a new user and return the created session
  Future<dynamic> createAccount(
    String email,
    String password,
    String name,
  ) async {
    try {
      final user = await account.create(
        userId: aw.ID.unique(),
        email: email,
        password: password,
        name: name,
      );

      if (user.$id.isNotEmpty) {
        return await login(email, password);
      } else {
        throw Exception('Failed to create account');
      }
    } catch (error) {
      debugPrint('Error creating account: $error');
      rethrow;
    }
  }

  // Log in an existing user
  Future<dynamic> login(String email, String password) async {
    try {
      final session = await account.createEmailSession(
        email: email,
        password: password,
      );
      try {
        debugPrint('Login successful. Session id: ${session.$id}');
      } catch (_) {}
      return session;
    } catch (error) {
      if (error is aw.AppwriteException) {
        debugPrint(
          'Error logging in (Appwrite): code=${error.code}, message=${error.message}',
        );
      } else {
        debugPrint('Error logging in: $error');
      }
      rethrow;
    }
  }

  // Get current account (user) info
  Future<dynamic> getCurrentUser() async {
    try {
      final user = await account.get();
      try {
        debugPrint('Current user fetched: id=${user.$id}, email=${user.email}');
      } catch (_) {}
      return user;
    } catch (error) {
      if (error is aw.AppwriteException) {
        debugPrint(
          'Error getting current user (Appwrite): code=${error.code}, message=${error.message}',
        );
      } else {
        debugPrint('Error getting current user: $error');
      }
      return null;
    }
  }

  /// Diagnostic helper that attempts to fetch the account and returns a map
  /// with details useful for debugging web session/CORS/endpoint issues.
  Future<Map<String, dynamic>> diagnoseSession() async {
    try {
      final user = await account.get();
      return {'ok': true, 'userId': user.$id, 'email': user.email};
    } catch (error) {
      if (error is aw.AppwriteException) {
        return {'ok': false, 'code': error.code, 'message': error.message};
      }
      return {'ok': false, 'message': error.toString()};
    }
  }

  // Log out the current user
  Future<void> logout() async {
    try {
      await account.deleteSession(sessionId: 'current');
    } catch (error) {
      debugPrint('Error logging out: $error');
      rethrow;
    }
  }
}
