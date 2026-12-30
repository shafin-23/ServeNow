import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/service_model.dart';
import '../../data/repositories/service_repository.dart';

final allActiveServicesProvider =
    FutureProvider<List<ServiceModel>>((ref) async {
  final repository = ref.watch(serviceRepositoryProvider);

  return repository.getAllActiveServices();
});

final servicesByCategoryProvider =
    FutureProvider.family<List<ServiceModel>, String>(
  (ref, categoryId) async {
    final repository = ref.watch(serviceRepositoryProvider);

    return repository.getServicesByCategory(categoryId);
  },
);
