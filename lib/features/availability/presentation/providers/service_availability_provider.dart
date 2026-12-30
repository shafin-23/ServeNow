import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/service_availability_model.dart';
import '../../data/repositories/service_availability_repository.dart';

final serviceAvailabilityRepositoryProvider =
Provider<ServiceAvailabilityRepository>((ref) {
  return ServiceAvailabilityRepository(
    Supabase.instance.client,
  );
});

final serviceAvailabilityProvider =
FutureProvider.family<List<ServiceAvailabilityModel>, String>(
      (ref, serviceId) {
    return ref
        .watch(serviceAvailabilityRepositoryProvider)
        .getServiceAvailability(serviceId);
  },
);
