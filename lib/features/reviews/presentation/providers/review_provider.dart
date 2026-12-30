import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/review_model.dart';
import '../../data/repositories/review_repository.dart';

final serviceReviewsProvider =
FutureProvider.family<List<ReviewModel>, String>(
      (ref, serviceId) {
    return ref
        .watch(reviewRepositoryProvider)
        .getServiceReviews(serviceId);
  },
);

final providerReviewsProvider =
FutureProvider.family<List<ReviewModel>, String>(
      (ref, providerId) {
    return ref
        .watch(reviewRepositoryProvider)
        .getProviderReviews(providerId);
  },
);

final bookingReviewProvider =
FutureProvider.family<ReviewModel?, String>(
      (ref, bookingId) {
    return ref
        .watch(reviewRepositoryProvider)
        .getReviewByBooking(bookingId);
  },
);

final serviceAverageRatingProvider =
FutureProvider.family<double, String>(
      (ref, serviceId) {
    return ref
        .watch(reviewRepositoryProvider)
        .getServiceAverageRating(serviceId);
  },
);

final providerAverageRatingProvider =
FutureProvider.family<double, String>(
      (ref, providerId) {
    return ref
        .watch(reviewRepositoryProvider)
        .getProviderAverageRating(providerId);
  },
);
