
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/data/models/service_model.dart';
import '../../../services/data/repositories/service_repository.dart';
import '../../../providers/data/models/provider_public_profile_model.dart';
import '../../../providers/presentation/providers/provider_profile_provider.dart';

// Booking service information
final bookingServiceProvider =
FutureProvider.family<ServiceModel?, String>(
      (ref, serviceId) {
    return ref
        .watch(serviceRepositoryProvider)
        .getServiceById(serviceId);
  },
);

// Booking provider information
final bookingProviderProfileProvider =
FutureProvider.family<ProviderPublicProfileModel?, String>(
      (ref, providerId) {
    return ref.watch(providerProfileProvider(providerId).future);
  },
);
