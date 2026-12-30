import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'supabase_service.dart';

final supabaseConnectionProvider = FutureProvider<bool>((ref) async {
  return SupabaseService.checkConnection();
});