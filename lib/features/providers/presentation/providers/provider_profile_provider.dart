import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/provider_public_profile_model.dart';
import '../../data/repositories/provider_repository.dart';

final providerProfileProvider =
FutureProvider.family<ProviderPublicProfileModel?, String>(
      (ref, providerId) {
    return ref
        .watch(providerRepositoryProvider)
        .getProviderProfile(providerId);
  },
);
