import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/profile_repository.dart';
import 'profile_provider.dart';

class ProfileController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    required String? phone,
    String? avatarUrl,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final repository = ref.read(profileRepositoryProvider);

      await repository.updateProfile(
        userId: userId,
        fullName: fullName,
        phone: phone,
        avatarUrl: avatarUrl,
      );

      ref.invalidate(profileProvider);
    });
  }
}

final profileControllerProvider =
AsyncNotifierProvider<ProfileController, void>(
  ProfileController.new,
);
