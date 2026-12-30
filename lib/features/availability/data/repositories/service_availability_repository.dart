import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/service_availability_model.dart';

class ServiceAvailabilityRepository {
  final SupabaseClient _client;

  ServiceAvailabilityRepository(this._client);

  // Get availability for a specific service.
  Future<List<ServiceAvailabilityModel>> getServiceAvailability(
      String serviceId,
      ) async {
    final response = await _client
        .from('service_availability')
        .select()
        .eq('service_id', serviceId)
        .order('day_of_week')
        .order('start_time');

    return (response as List)
        .map(
          (json) => ServiceAvailabilityModel.fromJson(
        json as Map<String, dynamic>,
      ),
    )
        .toList();
  }

  // Add a new availability slot.
  Future<void> addAvailability({
    required String serviceId,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    await _client.from('service_availability').insert({
      'service_id': serviceId,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
    });
  }

  // Update an existing availability slot.
  Future<void> updateAvailability({
    required String id,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    await _client
        .from('service_availability')
        .update({
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    })
        .eq('id', id);
  }

  // Activate or deactivate a slot.
  Future<void> toggleAvailability({
    required String id,
    required bool isActive,
  }) async {
    await _client
        .from('service_availability')
        .update({
      'is_active': isActive,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    })
        .eq('id', id);
  }

  // Delete a slot.
  Future<void> deleteAvailability(String id) async {
    await _client
        .from('service_availability')
        .delete()
        .eq('id', id);
  }
}
