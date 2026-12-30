import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/booking_repository.dart';
import 'booking_provider.dart';
import 'booking_details_provider.dart';

final bookingControllerProvider =
AsyncNotifierProvider<BookingController, void>(
  BookingController.new,
);

class BookingController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> respondToBooking({
    required String bookingId,
    required String newStatus,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(bookingRepositoryProvider).respondToBooking(
        bookingId: bookingId,
        newStatus: newStatus,
        note: note,
      );

      ref.invalidate(providerBookingsProvider);
      ref.invalidate(customerBookingsProvider);
      ref.invalidate(bookingDetailsProvider(bookingId));
    });
  }

  // Customer cancels a booking
  Future<void> cancelBooking({
    required String bookingId,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(bookingRepositoryProvider).cancelBooking(
        bookingId: bookingId,
        note: note,
      );

      ref.invalidate(customerBookingsProvider);
      ref.invalidate(providerBookingsProvider);
      ref.invalidate(bookingDetailsProvider(bookingId));
      ref.invalidate(bookingStatusHistoryProvider(bookingId));
    });
  }

  // Provider completes a booking
  Future<void> completeBooking({
    required String bookingId,
    String? note,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(bookingRepositoryProvider).completeBooking(
        bookingId: bookingId,
        note: note,
      );

      ref.invalidate(customerBookingsProvider);
      ref.invalidate(providerBookingsProvider);
      ref.invalidate(bookingDetailsProvider(bookingId));
      ref.invalidate(bookingStatusHistoryProvider(bookingId));
    });
  }

}
