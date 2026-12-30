import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/booking_model.dart';
import '../../data/models/booking_status_history_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/booking_status_history_repository.dart';

final bookingDetailsProvider =
FutureProvider.family<BookingModel?, String>(
      (ref, bookingId) {
    return ref
        .watch(bookingRepositoryProvider)
        .getBookingById(bookingId);
  },
);

final bookingStatusHistoryProvider =
FutureProvider.family<List<BookingStatusHistoryModel>, String>(
      (ref, bookingId) {
    return ref
        .watch(bookingStatusHistoryRepositoryProvider)
        .getBookingHistory(bookingId);
  },
);
