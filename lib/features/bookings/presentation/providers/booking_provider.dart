import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/booking_model.dart';
import '../../data/repositories/booking_repository.dart';

// Customer bookings (scoped to currentUserProvider so account switches refresh cleanly)
final customerBookingsProvider =
    FutureProvider<List<BookingModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(bookingRepositoryProvider).getCustomerBookings();
});

// Provider received bookings
final providerBookingsProvider =
    FutureProvider<List<BookingModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(bookingRepositoryProvider).getProviderBookings();
});
