import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking_status_history_model.dart';

class BookingStatusHistoryRepository {
  final SupabaseClient _client;

  BookingStatusHistoryRepository(this._client);

  Future<List<BookingStatusHistoryModel>> getBookingHistory(
      String bookingId,
      ) async {
    final response = await _client
        .from('booking_status_history')
        .select()
        .eq('booking_id', bookingId)
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (json) => BookingStatusHistoryModel.fromJson(
        json as Map<String, dynamic>,
      ),
    )
        .toList();
  }
}

final bookingStatusHistoryRepositoryProvider =
Provider<BookingStatusHistoryRepository>((ref) {
  return BookingStatusHistoryRepository(
    Supabase.instance.client,
  );
});
