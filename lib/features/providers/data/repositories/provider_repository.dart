import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/provider_public_profile_model.dart';

class ProviderRepository {
  final SupabaseClient _client;

  ProviderRepository(this._client);

  Future<ProviderPublicProfileModel?> getProviderProfile(
      String providerId,
      ) async {
    final response = await _client
        .from('provider_public_profiles')
        .select()
        .eq('id', providerId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return ProviderPublicProfileModel.fromJson(response);
  }
}

final providerRepositoryProvider = Provider<ProviderRepository>((ref) {
  return ProviderRepository(Supabase.instance.client);
});
