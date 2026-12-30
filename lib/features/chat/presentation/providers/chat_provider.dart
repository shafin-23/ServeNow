import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/conversation_model.dart';
import '../../data/models/message_model.dart';
import '../../data/models/chat_inbox_model.dart';
import '../../data/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(Supabase.instance.client);
});

// All conversations (scoped to current user so switching accounts refreshes cleanly)
final conversationsProvider =
    FutureProvider<List<ConversationModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(chatRepositoryProvider).getConversations();
});

// Complete Chat Inbox
final chatInboxProvider = FutureProvider<List<ChatInboxModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(chatRepositoryProvider).getInboxItems();
});

// Other participant details (name, avatar, role) for a conversation
final conversationParticipantProvider =
    FutureProvider.autoDispose.family<ChatParticipantModel?, String>(
  (ref, conversationId) async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return null;
    return ref
        .watch(chatRepositoryProvider)
        .getConversationParticipant(conversationId);
  },
);

// Get or Create Booking Conversation
final getOrCreateConversationProvider = FutureProvider.family<
    ConversationModel,
    ({
      String bookingId,
      String customerId,
      String providerId,
      String? serviceId,
    })>(
  (ref, args) {
    return ref.watch(chatRepositoryProvider).getOrCreateConversation(
          bookingId: args.bookingId,
          customerId: args.customerId,
          providerId: args.providerId,
          serviceId: args.serviceId,
        );
  },
);

// Get or Create Pre-Booking Service Inquiry Conversation
final getOrCreateServiceConversationProvider = FutureProvider.autoDispose
    .family<ConversationModel, ({String serviceId, String providerId})>(
  (ref, args) {
    return ref.watch(chatRepositoryProvider).getOrCreateServiceConversation(
          serviceId: args.serviceId,
          providerId: args.providerId,
        );
  },
);

// One-shot Messages
final messagesProvider =
    FutureProvider.family<List<MessageModel>, String>(
  (ref, conversationId) {
    return ref.watch(chatRepositoryProvider).getMessages(conversationId);
  },
);

// Live Realtime Stream of Messages for a conversation
final messagesStreamProvider =
    StreamProvider.autoDispose.family<List<MessageModel>, String>(
  (ref, conversationId) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return Stream.value(const <MessageModel>[]);
    }
    return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
  },
);

// Total unread messages
final unreadMessageCountProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return 0;
  return ref.watch(chatRepositoryProvider).getUnreadMessageCount();
});

// Inbox Realtime (user-scoped so it re-authenticates & resubscribes on account switch)
final chatInboxRealtimeProvider = Provider<void>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return;

  final supabase = Supabase.instance.client;
  final session = supabase.auth.currentSession;
  if (session != null) {
    supabase.realtime.setAuth(session.accessToken);
  }

  final channel = supabase
      .channel('chat_inbox_realtime_${user.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'messages',
        callback: (payload) {
          ref.invalidate(chatInboxProvider);
          ref.invalidate(conversationsProvider);
          ref.invalidate(unreadMessageCountProvider);
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'conversations',
        callback: (payload) {
          ref.invalidate(chatInboxProvider);
          ref.invalidate(conversationsProvider);
          ref.invalidate(unreadMessageCountProvider);
        },
      )
      .subscribe((status, error) {
        debugPrint('CHAT INBOX REALTIME [$status] error=$error');
      });

  ref.onDispose(() {
    supabase.removeChannel(channel);
  });
});

// Individual Chat Realtime (keeps inbox/unread badges synced while chatting)
final chatRealtimeProvider =
    Provider.autoDispose.family<void, String>((ref, conversationId) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return;

  final supabase = Supabase.instance.client;
  final session = supabase.auth.currentSession;
  if (session != null) {
    supabase.realtime.setAuth(session.accessToken);
  }

  final channel = supabase
      .channel('chat_messages_${conversationId}_${user.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: conversationId,
        ),
        callback: (payload) {
          ref.invalidate(messagesProvider(conversationId));
          ref.invalidate(unreadMessageCountProvider);
          ref.invalidate(conversationsProvider);
          ref.invalidate(chatInboxProvider);
        },
      )
      .subscribe((status, error) {
        debugPrint('CHAT ROOM REALTIME [$status] error=$error');
      });

  ref.onDispose(() {
    supabase.removeChannel(channel);
  });
});

// Chat Controller
final chatControllerProvider =
    AsyncNotifierProvider<ChatController, void>(
  ChatController.new,
);

class ChatController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    await ref.read(chatRepositoryProvider).sendMessage(
          conversationId: conversationId,
          content: content,
        );

    ref.invalidate(messagesProvider(conversationId));
    ref.invalidate(conversationsProvider);
    ref.invalidate(chatInboxProvider);
    ref.invalidate(unreadMessageCountProvider);
  }

  Future<void> markMessagesAsRead(String conversationId) async {
    await ref.read(chatRepositoryProvider).markMessagesAsRead(
          conversationId,
        );

    ref.invalidate(messagesProvider(conversationId));
    ref.invalidate(conversationsProvider);
    ref.invalidate(chatInboxProvider);
    ref.invalidate(unreadMessageCountProvider);
  }
}
