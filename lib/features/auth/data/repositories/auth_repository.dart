import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/supabase_service.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  // Current logged-in user
  User? get currentUser => _client.auth.currentUser;

  // Listen to authentication changes
  Stream<AuthState> get authStateChanges {
    return _client.auth.onAuthStateChange;
  }

  // Sign Up
  Future<AuthResponse> signUp({
    required String fullName,
    required String email,
    required String password,
    String role = 'customer',
  }) async {
    final normalizedRole = role == 'provider' ? 'provider' : 'customer';

    return await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'role': normalizedRole,
      },
    );
  }

  // Login
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Logout
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

// Riverpod provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(SupabaseService.client);
});