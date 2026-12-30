import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/supabase_service.dart';
import '../models/profile_model.dart';

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  // Get current user's profile.
  Future<ProfileModel?> getProfile(String userId) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return ProfileModel.fromJson(response);
  }

  // Upload profile avatar.
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    debugPrint('========== AVATAR DEBUG ==========');

    // Verify authentication.
    final session = _client.auth.currentSession;
    final currentUser = _client.auth.currentUser;

    debugPrint('Session exists: ${session != null}');
    debugPrint('Authenticated user ID: ${currentUser?.id}');
    debugPrint('Passed user ID: $userId');

    if (session == null || currentUser == null) {
      throw Exception(
        'No authenticated session. Please login again.',
      );
    }

    if (currentUser.id != userId) {
      throw Exception(
        'User ID mismatch. Please login again.',
      );
    }

    // Validate file extension.
    final extension = fileName.split('.').last.toLowerCase();

    const contentTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final contentType = contentTypes[extension];

    if (contentType == null) {
      throw Exception(
        'Only JPG, PNG and WebP images are supported.',
      );
    }

    // Validate image size.
    if (imageBytes.isEmpty) {
      throw Exception('Selected image is empty.');
    }

    if (imageBytes.length > 2 * 1024 * 1024) {
      throw Exception('Image size must be 2 MB or less.');
    }

    // Create unique file path.
    final filePath =
        '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';

    debugPrint('Upload bucket: avatars');
    debugPrint('Upload path: $filePath');
    debugPrint('Image size: ${imageBytes.length} bytes');

    try {
      // Upload image to Supabase Storage.
      await _client.storage.from('avatars').uploadBinary(
        filePath,
        imageBytes,
        fileOptions: FileOptions(
          contentType: contentType,
          upsert: false,
        ),
      );

      debugPrint('AVATAR UPLOAD SUCCESS');

      // Return public image URL.
      final publicUrl = _client.storage
          .from('avatars')
          .getPublicUrl(filePath);

      debugPrint('Avatar URL generated successfully.');

      return publicUrl;
    } on StorageException catch (error, stackTrace) {
      debugPrint('STORAGE ERROR: ${error.message}');
      debugPrint('STORAGE STATUS: ${error.statusCode}');
      debugPrint('STORAGE ERROR DETAILS: ${error.error}');

      debugPrintStack(stackTrace: stackTrace);

      rethrow;
    }
  }

  // Update user profile.
  Future<ProfileModel> updateProfile({
    required String userId,
    required String fullName,
    required String? phone,
    String? avatarUrl,
  }) async {
    debugPrint('========== PROFILE UPDATE ==========');
    debugPrint('Updating user: $userId');

    final updateData = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone': phone?.trim().isEmpty == true
          ? null
          : phone?.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (avatarUrl != null) {
      updateData['avatar_url'] = avatarUrl;
    }

    try {
      final response = await _client
          .from('profiles')
          .update(updateData)
          .eq('id', userId)
          .select()
          .single();

      debugPrint('PROFILE UPDATE SUCCESS');

      return ProfileModel.fromJson(response);
    } on PostgrestException catch (error, stackTrace) {
      debugPrint('PROFILE DATABASE ERROR: ${error.message}');
      debugPrint('DATABASE ERROR CODE: ${error.code}');
      debugPrint('DATABASE DETAILS: ${error.details}');

      debugPrintStack(stackTrace: stackTrace);

      rethrow;
    }
  }
}

// Repository Provider.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(SupabaseService.client);
});
