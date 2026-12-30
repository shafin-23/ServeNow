import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository.dart';

class AuthController extends AsyncNotifier<void> {
  late final AuthRepository _authRepository;

  @override
  Future<void> build() async {
    _authRepository = ref.read(authRepositoryProvider);
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    String role = 'customer',
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final response = await _authRepository.signUp(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
      );

      if (response.user == null) {
        throw Exception('Account creation failed.');
      }
    });
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final response = await _authRepository.signIn(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Login failed.');
      }
    });
  }

  Future<void> signOut() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _authRepository.signOut();
    });
  }
}

final authControllerProvider =
AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);