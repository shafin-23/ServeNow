
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';

final notificationRepositoryProvider =
Provider<NotificationRepository>((ref) {
  return NotificationRepository(Supabase.instance.client);
});

final notificationsProvider =
FutureProvider<List<NotificationModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repository = ref.watch(notificationRepositoryProvider);
  return repository.getNotifications();
});

final unreadNotificationCountProvider =
FutureProvider<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return 0;
  final repository = ref.watch(notificationRepositoryProvider);
  return repository.getUnreadCount();
});

final notificationRealtimeProvider = Provider<void>((ref) {
  final user = ref.watch(currentUserProvider);
  final userId = user?.id;
  final supabase = Supabase.instance.client;

  if (userId == null) {
    debugPrint('[Realtime] No authenticated user found.');
    return;
  }

  final session = supabase.auth.currentSession;
  if (session != null) {
    supabase.realtime.setAuth(session.accessToken);
  }

  debugPrint('[Realtime] Initializing for user: $userId');

  final channel = supabase
      .channel('notifications_$userId')
      .onPostgresChanges(
    event: PostgresChangeEvent.all,
    schema: 'public',
    table: 'notifications',
    filter: PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'recipient_id',
      value: userId,
    ),
    callback: (payload) {
      debugPrint('[Realtime] Notification event received!');
      debugPrint('[Realtime] Event type: ${payload.eventType}');
      debugPrint('[Realtime] Payload: $payload');

      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    },
  )
      .subscribe((status, error) {
    debugPrint('[Realtime] Subscription status: $status');

    if (error != null) {
      debugPrint('[Realtime] Subscription error: $error');
    }
  });

  ref.onDispose(() {
    debugPrint('[Realtime] Removing notification channel.');
    supabase.removeChannel(channel);
  });
});

final notificationControllerProvider =
AsyncNotifierProvider<NotificationController, void>(
  NotificationController.new,
);

class NotificationController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    ref.watch(notificationRealtimeProvider);
  }

  Future<void> markAsRead(String notificationId) async {
    final repository = ref.read(notificationRepositoryProvider);

    await repository.markAsRead(notificationId);

    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadNotificationCountProvider);
  }

  Future<void> markAllAsRead() async {
    final repository = ref.read(notificationRepositoryProvider);

    await repository.markAllAsRead();

    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadNotificationCountProvider);
  }
}
