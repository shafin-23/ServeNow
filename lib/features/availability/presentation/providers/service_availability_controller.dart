
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'service_availability_provider.dart';

final serviceAvailabilityControllerProvider =
AsyncNotifierProvider<
    ServiceAvailabilityController,
    void
>(ServiceAvailabilityController.new);

class ServiceAvailabilityController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> addAvailability({
    required String serviceId,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref
          .read(serviceAvailabilityRepositoryProvider)
          .addAvailability(
        serviceId: serviceId,
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
      );

      ref.invalidate(serviceAvailabilityProvider(serviceId));
    });
  }

  Future<void> updateAvailability({
    required String serviceId,
    required String id,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref
          .read(serviceAvailabilityRepositoryProvider)
          .updateAvailability(
        id: id,
        dayOfWeek: dayOfWeek,
        startTime: startTime,
        endTime: endTime,
      );

      ref.invalidate(serviceAvailabilityProvider(serviceId));
    });
  }

  Future<void> toggleAvailability({
    required String serviceId,
    required String id,
    required bool isActive,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref
          .read(serviceAvailabilityRepositoryProvider)
          .toggleAvailability(
        id: id,
        isActive: isActive,
      );

      ref.invalidate(serviceAvailabilityProvider(serviceId));
    });
  }

  Future<void> deleteAvailability({
    required String serviceId,
    required String id,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref
          .read(serviceAvailabilityRepositoryProvider)
          .deleteAvailability(id);

      ref.invalidate(serviceAvailabilityProvider(serviceId));
    });
  }
}
