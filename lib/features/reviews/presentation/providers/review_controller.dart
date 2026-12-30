import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/review_repository.dart';
import 'review_provider.dart';

final reviewControllerProvider =
AsyncNotifierProvider<ReviewController, void>(
  ReviewController.new,
);

class ReviewController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> submitReview({
    required String bookingId,
    required String serviceId,
    required String providerId,
    required int rating,
    String? comment,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(reviewRepositoryProvider).createReview(
        bookingId: bookingId,
        serviceId: serviceId,
        providerId: providerId,
        rating: rating,
        comment: comment,
      );

      ref.invalidate(serviceReviewsProvider(serviceId));
      ref.invalidate(providerReviewsProvider(providerId));
      ref.invalidate(bookingReviewProvider(bookingId));
      ref.invalidate(serviceAverageRatingProvider(serviceId));
      ref.invalidate(providerAverageRatingProvider(providerId));
    });
  }

  Future<void> updateReview({
    required String reviewId,
    required String bookingId,
    required String serviceId,
    required String providerId,
    required int rating,
    String? comment,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(reviewRepositoryProvider).updateReview(
        reviewId: reviewId,
        rating: rating,
        comment: comment,
      );

      ref.invalidate(serviceReviewsProvider(serviceId));
      ref.invalidate(providerReviewsProvider(providerId));
      ref.invalidate(bookingReviewProvider(bookingId));
      ref.invalidate(serviceAverageRatingProvider(serviceId));
      ref.invalidate(providerAverageRatingProvider(providerId));
    });
  }
}
