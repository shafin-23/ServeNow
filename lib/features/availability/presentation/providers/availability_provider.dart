import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/availability_model.dart';
import '../../data/repositories/availability_repository.dart';

final availabilityRepositoryProvider =
Provider<AvailabilityRepository>((ref) {
  return AvailabilityRepository(Supabase.instance.client);
});

// Provider's own availability
final myAvailabilityProvider =
FutureProvider<List<AvailabilityModel>>((ref) {
  return ref
      .watch(availabilityRepositoryProvider)
      .getMyAvailability();
});

// Public active availability of a provider
final providerAvailabilityProvider = FutureProvider.family<
    List<AvailabilityModel>, String>((ref, providerId) {
  return ref
      .watch(availabilityRepositoryProvider)
      .getProviderAvailability(providerId);
});
