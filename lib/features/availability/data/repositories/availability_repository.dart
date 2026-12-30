import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/availability_model.dart';

class AvailabilityRepository {
  final SupabaseClient _client;

  AvailabilityRepository(this._client);

  // Get provider's own availability
  Future<List<AvailabilityModel>> getMyAvailability() async {
    final userId = _client.auth.currentUser!.id;

    final response = await _client
        .from('provider_availability')
        .select()
        .eq('provider_id', userId)
        .order('day_of_week')
        .order('start_time');

    return (response as List)
        .map((item) => AvailabilityModel.fromJson(item))
        .toList();
  }

  // Get active availability of a provider (for customers)
  Future<List<AvailabilityModel>> getProviderAvailability(
      String providerId,
      ) async {
    final response = await _client
        .from('provider_availability')
        .select()
        .eq('provider_id', providerId)
        .eq('is_active', true)
        .order('day_of_week')
        .order('start_time');

    return (response as List)
        .map((item) => AvailabilityModel.fromJson(item))
        .toList();
  }

  // Add availability
  Future<void> addAvailability({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
  }) async {
    final userId = _client.auth.currentUser!.id;

    await _client.from('provider_availability').insert({
      'provider_id': userId,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
    });
  }

  // Update availability
  Future<void> updateAvailability({
    required String id,
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    required bool isActive,
  }) async {
    await _client.from('provider_availability').update({
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // Toggle availability status
  Future<void> toggleAvailability({
    required String id,
    required bool isActive,
  }) async {
    await _client.from('provider_availability').update({
      'is_active': isActive,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // Delete availability
  Future<void> deleteAvailability(String id) async {
    await _client
        .from('provider_availability')
        .delete()
        .eq('id', id);
  }
}
