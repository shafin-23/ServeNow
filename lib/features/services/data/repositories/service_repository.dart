
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/service_model.dart';

class ServiceRepository {
  ServiceRepository(this._client);

  final SupabaseClient _client;

  static const String _bucketName = 'service-images';

  // Get all active services
  Future<List<ServiceModel>> getAllActiveServices() async {
    final response = await _client
        .from('services')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ServiceModel.fromJson(json))
        .toList();
  }

  // Get services by category
  Future<List<ServiceModel>> getServicesByCategory(
      String categoryId,
      ) async {
    final response = await _client
        .from('services')
        .select()
        .eq('category_id', categoryId)
        .eq('is_active', true)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ServiceModel.fromJson(json))
        .toList();
  }

  // Get provider's services
  Future<List<ServiceModel>> getMyServices(
      String providerId,
      ) async {
    final response = await _client
        .from('services')
        .select()
        .eq('provider_id', providerId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ServiceModel.fromJson(json))
        .toList();
  }

  // Get a single service by ID
  Future<ServiceModel?> getServiceById(String serviceId) async {
    final response = await _client
        .from('services')
        .select()
        .eq('id', serviceId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return ServiceModel.fromJson(response);
  }

  // Upload service image
  Future<String> uploadServiceImage({
    required String providerId,
    required String serviceId,
    required XFile image,
  }) async {
    final bytes = await image.readAsBytes();

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Image size must not exceed 5 MB.');
    }

    final extension = image.name.split('.').last.toLowerCase();

    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

    if (!allowedExtensions.contains(extension)) {
      throw Exception('Only JPG, PNG and WebP images are allowed.');
    }

    final contentType = switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw Exception('Unsupported image format.'),
    };

    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}.$extension';

    final filePath = '$providerId/$serviceId/$fileName';

    await _client.storage.from(_bucketName).uploadBinary(
      filePath,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: false,
      ),
    );

    return _client.storage
        .from(_bucketName)
        .getPublicUrl(filePath);
  }

  // Create service and return its ID
  Future<String> createService({
    required String providerId,
    required String categoryId,
    required String title,
    required String description,
    required double price,
    required String priceType,
    int durationMinutes = 60,
    String? imageUrl,
  }) async {
    if (durationMinutes < 15 || durationMinutes > 1440) {
      throw Exception(
        'Service duration must be between 15 and 1440 minutes.',
      );
    }

    final response = await _client
        .from('services')
        .insert({
      'provider_id': providerId,
      'category_id': categoryId,
      'title': title,
      'description': description,
      'price': price,
      'price_type': priceType,
      'duration_minutes': durationMinutes,
      'image_url': imageUrl,
      'is_active': true,
    })
        .select('id')
        .single();

    return response['id'] as String;
  }

  // Update service details
  Future<void> updateService({
    required String serviceId,
    required String providerId,
    required String categoryId,
    required String title,
    required String description,
    required double price,
    required String priceType,
    int durationMinutes = 60,
    String? imageUrl,
  }) async {
    if (durationMinutes < 15 || durationMinutes > 1440) {
      throw Exception(
        'Service duration must be between 15 and 1440 minutes.',
      );
    }

    final updates = <String, dynamic>{
      'category_id': categoryId,
      'title': title,
      'description': description,
      'price': price,
      'price_type': priceType,
      'duration_minutes': durationMinutes,
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Only update image_url when a new URL is supplied.
    if (imageUrl != null) {
      updates['image_url'] = imageUrl;
    }

    await _client
        .from('services')
        .update(updates)
        .eq('id', serviceId)
        .eq('provider_id', providerId);
  }

  // Update service active/inactive status
  Future<void> updateServiceStatus({
    required String serviceId,
    required String providerId,
    required bool isActive,
  }) async {
    final user = _client.auth.currentUser;

    debugPrint('========== SERVICE STATUS DEBUG ==========');
    debugPrint('Current User ID: ${user?.id}');
    debugPrint('Provider ID: $providerId');
    debugPrint('Service ID: $serviceId');
    debugPrint('New Active Status: $isActive');
    debugPrint('User Matches Provider: ${user?.id == providerId}');

    try {
      await _client
          .from('services')
          .update({
        'is_active': isActive,
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', serviceId)
          .eq('provider_id', providerId);

      debugPrint('SERVICE STATUS UPDATED SUCCESSFULLY');
      debugPrint('==========================================');
    } catch (e) {
      debugPrint('SERVICE STATUS UPDATE FAILED: $e');
      rethrow;
    }
  }

  // Delete service
  Future<void> deleteService({
    required String serviceId,
    required String providerId,
  }) async {
    await _client
        .from('services')
        .delete()
        .eq('id', serviceId)
        .eq('provider_id', providerId);
  }
}

// Repository Provider
final serviceRepositoryProvider = Provider<ServiceRepository>((ref) {
  return ServiceRepository(Supabase.instance.client);
});
