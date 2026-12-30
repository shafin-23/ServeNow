import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'availability_provider.dart';

final availabilityControllerProvider =
AsyncNotifierProvider<AvailabilityController, void>(
  AvailabilityController.new,
);

class AvailabilityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> addAvailability({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(availabilityRepositoryProvider).addAvailability(
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
      );

      ref.invalidate(myAvailabilityProvider);
    });
  }

  Future<void> updateAvailability({
    required String id,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    required bool isActive,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(availabilityRepositoryProvider).updateAvailability(
        id: id,
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
        isActive: isActive,
      );

      ref.invalidate(myAvailabilityProvider);
    });
  }

  Future<void> toggleAvailability({
    required String id,
    required bool isActive,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(availabilityRepositoryProvider).toggleAvailability(
        id: id,
        isActive: isActive,
      );

      ref.invalidate(myAvailabilityProvider);
    });
  }

  Future<void> deleteAvailability(String id) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(availabilityRepositoryProvider).deleteAvailability(id);

      ref.invalidate(myAvailabilityProvider);
    });
  }
}
