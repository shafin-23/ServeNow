import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking_model.dart';

class BookingTimeInterval {
  final DateTime startAt;
  final DateTime endAt;

  const BookingTimeInterval({
    required this.startAt,
    required this.endAt,
  });

  factory BookingTimeInterval.fromJson(Map<String, dynamic> json) {
    return BookingTimeInterval(
      startAt: DateTime.parse(json['start_at'].toString()).toLocal(),
      endAt: DateTime.parse(json['end_at'].toString()).toLocal(),
    );
  }
}

class BookingRepository {
  final SupabaseClient _client;

  BookingRepository(this._client);

  Future<BookingModel> createBooking({
    required String serviceId,
    required String providerId,
    required DateTime scheduledAt,
    required String serviceAddress,
    required double priceSnapshot,
    required String priceTypeSnapshot,
    int? durationMinutes,
    String? customerNote,
  }) async {
    final customerId = _client.auth.currentUser?.id;
    if (customerId == null) {
      throw Exception('Please login to create a booking.');
    }

    final response = await _client
        .from('bookings')
        .insert({
      'service_id': serviceId,
      'customer_id': customerId,
      'provider_id': providerId,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'service_address': serviceAddress,
      'customer_note': customerNote,
      'price_snapshot': priceSnapshot,
      'price_type_snapshot': priceTypeSnapshot,
      'duration_minutes_snapshot': ?durationMinutes,
    })
        .select()
        .single();

    return BookingModel.fromJson(response);
  }

  Future<List<BookingTimeInterval>> getBookedIntervals({
    required String serviceId,
    required DateTime date,
  }) async {
    final response = await _client.rpc(
      'get_service_booked_intervals',
      params: {
        'p_service_id': serviceId,
        'p_date':
        '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
      },
    );

    return (response as List)
        .map(
          (item) => BookingTimeInterval.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  Future<List<BookingModel>> getCustomerBookings() async {
    final customerId = _client.auth.currentUser?.id;
    if (customerId == null) {
      throw Exception('User not authenticated.');
    }

    final response = await _client
        .from('bookings')
        .select()
        .eq('customer_id', customerId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => BookingModel.fromJson(json))
        .toList();
  }

  Future<List<BookingModel>> getProviderBookings() async {
    final providerId = _client.auth.currentUser?.id;
    if (providerId == null) {
      throw Exception('User not authenticated.');
    }

    final response = await _client.rpc('get_provider_bookings');

    return (response as List)
        .map(
          (json) => BookingModel.fromJson(
        Map<String, dynamic>.from(json as Map),
      ),
    )
        .toList();
  }

  Future<BookingModel?> getBookingById(String bookingId) async {
    // The RPC returns the customer name only when the signed-in user is
    // the provider assigned to this booking. Customers receive no row here.
    final providerResponse = await _client.rpc(
      'get_provider_booking_details',
      params: {'p_booking_id': bookingId},
    );

    if (providerResponse is List && providerResponse.isNotEmpty) {
      return BookingModel.fromJson(
        Map<String, dynamic>.from(providerResponse.first as Map),
      );
    }

    // Customer-side details continue to use the participant-scoped table
    // SELECT policy and do not receive another user's profile fields.
    final response = await _client
        .from('bookings')
        .select()
        .eq('id', bookingId)
        .maybeSingle();

    if (response == null) return null;
    return BookingModel.fromJson(response);
  }

  Future<void> respondToBooking({
    required String bookingId,
    required String newStatus,
    String? note,
  }) async {
    if (newStatus != 'confirmed' && newStatus != 'rejected') {
      throw ArgumentError('Invalid booking status.');
    }

    await _client.rpc(
      'respond_to_booking',
      params: {
        'p_booking_id': bookingId,
        'p_new_status': newStatus,
        'p_note': note,
      },
    );
  }

  Future<void> cancelBooking({
    required String bookingId,
    String? note,
  }) async {
    await _client.rpc(
      'cancel_booking',
      params: {
        'p_booking_id': bookingId,
        'p_note': note,
      },
    );
  }

  Future<void> completeBooking({
    required String bookingId,
    String? note,
  }) async {
    await _client.rpc(
      'complete_booking',
      params: {
        'p_booking_id': bookingId,
        'p_note': note,
      },
    );
  }
}

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(Supabase.instance.client);
});
