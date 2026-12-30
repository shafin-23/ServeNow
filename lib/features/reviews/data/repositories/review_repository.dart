import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/review_model.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(Supabase.instance.client);
});

class ReviewRepository {
  final SupabaseClient _client;

  ReviewRepository(this._client);

  // Submit a review
  Future<void> createReview({
    required String bookingId,
    required String serviceId,
    required String providerId,
    required int rating,
    String? comment,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please login to submit a review.');
    }

    await _client.from('reviews').insert({
      'booking_id': bookingId,
      'service_id': serviceId,
      'customer_id': user.id,
      'provider_id': providerId,
      'rating': rating,
      'comment': comment?.trim().isEmpty == true
          ? null
          : comment?.trim(),
    });
  }

  // Update an existing review
  Future<void> updateReview({
    required String reviewId,
    required int rating,
    String? comment,
  }) async {
    await _client.from('reviews').update({
      'rating': rating,
      'comment': comment?.trim().isEmpty == true
          ? null
          : comment?.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', reviewId);
  }

  // Get reviews for a service
  Future<List<ReviewModel>> getServiceReviews(
      String serviceId,
      ) async {
    final response = await _client
        .from('reviews')
        .select()
        .eq('service_id', serviceId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ReviewModel.fromJson(json))
        .toList();
  }

  // Get reviews for a provider
  Future<List<ReviewModel>> getProviderReviews(
      String providerId,
      ) async {
    final response = await _client
        .from('reviews')
        .select()
        .eq('provider_id', providerId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ReviewModel.fromJson(json))
        .toList();
  }

  // Get review by booking
  Future<ReviewModel?> getReviewByBooking(
      String bookingId,
      ) async {
    final response = await _client
        .from('reviews')
        .select()
        .eq('booking_id', bookingId)
        .maybeSingle();

    if (response == null) return null;

    return ReviewModel.fromJson(response);
  }

  // Calculate service average rating
  Future<double> getServiceAverageRating(
      String serviceId,
      ) async {
    final reviews = await getServiceReviews(serviceId);

    if (reviews.isEmpty) return 0;

    final total = reviews.fold<int>(
      0,
          (sum, review) => sum + review.rating,
    );

    return total / reviews.length;
  }

  // Calculate provider average rating
  Future<double> getProviderAverageRating(
      String providerId,
      ) async {
    final reviews = await getProviderReviews(providerId);

    if (reviews.isEmpty) return 0;

    final total = reviews.fold<int>(
      0,
          (sum, review) => sum + review.rating,
    );

    return total / reviews.length;
  }
}
