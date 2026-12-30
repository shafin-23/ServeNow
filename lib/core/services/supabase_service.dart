import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static SupabaseClient get client => Supabase.instance.client;

  static Future<bool> checkConnection() async {
    try {
      await client.from('profiles').select('id').limit(1);
      return true;
    } on PostgrestException catch (e) {
      // RLS may block unauthenticated access.
      // A server response still confirms connectivity.
      return e.code != null;
    } catch (e) {
      return false;
    }
  }
}