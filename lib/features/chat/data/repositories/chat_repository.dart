import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../services/data/models/service_model.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import '../models/chat_inbox_model.dart';

class ChatRepository {
  final SupabaseClient _supabase;

  ChatRepository(this._supabase);

  String get _currentUserId {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('User is not authenticated');
    }

    return userId;
  }

  // Get or Create Booking Conversation
  Future<ConversationModel> getOrCreateConversation({
    required String bookingId,
    required String customerId,
    required String providerId,
    String? serviceId,
  }) async {
    final userId = _currentUserId;

    if (userId != customerId && userId != providerId) {
      throw Exception(
        'You are not a participant of this booking',
      );
    }

    debugPrint('CHAT REPO: Checking existing booking conversation');

    try {
      final existing = await _supabase
          .from('conversations')
          .select()
          .eq('booking_id', bookingId)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));

      if (existing != null) {
        debugPrint('CHAT REPO: Existing conversation found');
        return ConversationModel.fromJson(existing);
      }

      debugPrint('CHAT REPO: Creating new booking conversation');

      final payload = <String, dynamic>{
        'booking_id': bookingId,
        'customer_id': customerId,
        'provider_id': providerId,
        'service_id': ?serviceId,
      };

      final response = await _supabase
          .from('conversations')
          .insert(payload)
          .select()
          .single()
          .timeout(const Duration(seconds: 15));

      debugPrint('CHAT REPO: Conversation created');

      return ConversationModel.fromJson(response);
    } catch (e, stackTrace) {
      debugPrint('CHAT REPO ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // Get or Create Pre-Booking Service Inquiry Conversation
  Future<ConversationModel> getOrCreateServiceConversation({
    required String serviceId,
    required String providerId,
  }) async {
    final customerId = _currentUserId;

    if (customerId == providerId) {
      throw Exception('You cannot message yourself about your own service.');
    }

    debugPrint('CHAT REPO: Checking existing service inquiry conversation');

    try {
      final existing = await _supabase
          .from('conversations')
          .select()
          .eq('customer_id', customerId)
          .eq('provider_id', providerId)
          .eq('service_id', serviceId)
          .filter('booking_id', 'is', null)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));

      if (existing != null) {
        return ConversationModel.fromJson(existing);
      }

      final response = await _supabase
          .from('conversations')
          .insert({
            'service_id': serviceId,
            'customer_id': customerId,
            'provider_id': providerId,
          })
          .select()
          .single()
          .timeout(const Duration(seconds: 15));

      return ConversationModel.fromJson(response);
    } catch (e, stackTrace) {
      debugPrint('CHAT REPO SERVICE INQUIRY ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // Get All Conversations
  Future<List<ConversationModel>> getConversations() async {
    final userId = _currentUserId;

    final response = await _supabase
        .from('conversations')
        .select()
        .or(
      'customer_id.eq.$userId,provider_id.eq.$userId',
    )
        .order(
      'last_message_at',
      ascending: false,
      nullsFirst: false,
    );

    return (response as List)
        .map(
          (item) => ConversationModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  // Fetch single conversation's other participant via RLS-safe RPC
  Future<ChatParticipantModel?> getConversationParticipant(
    String conversationId,
  ) async {
    _currentUserId;

    final response = await _supabase.rpc(
      'get_conversation_participant',
      params: {'p_conversation_id': conversationId},
    );

    if (response is List && response.isNotEmpty) {
      return ChatParticipantModel.fromJson(
        Map<String, dynamic>.from(response.first as Map),
      );
    }

    return null;
  }

  // Get Complete Inbox Data
  Future<List<ChatInboxModel>> getInboxItems() async {
    final userId = _currentUserId;

    // 1. Get conversations
    final conversations = await getConversations();

    if (conversations.isEmpty) {
      return [];
    }

    // 2. Fetch participant profiles via RLS-safe RPC (returns name, avatar, role)
    final participantsResponse = await _supabase.rpc('get_chat_participants');
    final participants = <String, ChatParticipantModel>{};

    if (participantsResponse is List) {
      for (final item in participantsResponse) {
        final participant = ChatParticipantModel.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        participants[participant.id] = participant;
      }
    }

    // 3. Batch-fetch related services for inbox service tags & context cards
    final serviceIds = conversations
        .map((c) => c.serviceId)
        .whereType<String>()
        .toSet()
        .toList();

    final servicesMap = <String, ServiceModel>{};
    if (serviceIds.isNotEmpty) {
      final servicesResponse = await _supabase
          .from('services')
          .select()
          .inFilter('id', serviceIds);

      for (final item in servicesResponse as List) {
        final svc = ServiceModel.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
        servicesMap[svc.id] = svc;
      }
    }

    // 4. Fetch unread messages for all conversations
    final conversationIds = conversations
        .map((conversation) => conversation.id)
        .toList();

    final unreadResponse = await _supabase
        .from('messages')
        .select('conversation_id')
        .inFilter('conversation_id', conversationIds)
        .neq('sender_id', userId)
        .filter('read_at', 'is', null);

    final unreadCounts = <String, int>{};

    for (final item in unreadResponse as List) {
      final conversationId = item['conversation_id'] as String;

      unreadCounts[conversationId] =
          (unreadCounts[conversationId] ?? 0) + 1;
    }

    // 5. Fetch latest message and build Inbox items
    final inboxItems = <ChatInboxModel>[];

    for (final conversation in conversations) {
      final latestResponse = await _supabase
          .from('messages')
          .select()
          .eq('conversation_id', conversation.id)
          .order('created_at', ascending: false)
          .limit(1);

      MessageModel? lastMessage;

      if ((latestResponse as List).isNotEmpty) {
        lastMessage = MessageModel.fromJson(
          Map<String, dynamic>.from(latestResponse.first),
        );
      }

      final otherUserId = conversation.customerId == userId
          ? conversation.providerId
          : conversation.customerId;

      inboxItems.add(
        ChatInboxModel(
          conversation: conversation,
          otherUser: participants[otherUserId],
          service: conversation.serviceId != null
              ? servicesMap[conversation.serviceId!]
              : null,
          lastMessage: lastMessage,
          unreadCount: unreadCounts[conversation.id] ?? 0,
        ),
      );
    }

    return inboxItems;
  }

  // Get Messages (one-shot)
  Future<List<MessageModel>> getMessages(
    String conversationId,
  ) async {
    _currentUserId;

    final response = await _supabase
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    return (response as List)
        .map(
          (item) => MessageModel.fromJson(
        Map<String, dynamic>.from(item),
      ),
    )
        .toList();
  }

  // Live Realtime Stream of Messages for a conversation
  Stream<List<MessageModel>> watchMessages(String conversationId) {
    _currentUserId;

    final session = _supabase.auth.currentSession;
    if (session != null) {
      _supabase.realtime.setAuth(session.accessToken);
    }

    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (item) => MessageModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(),
        );
  }

  // Send Message
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final userId = _currentUserId;
    final trimmedContent = content.trim();

    if (trimmedContent.isEmpty) {
      throw Exception('Message cannot be empty');
    }

    final response = await _supabase
        .from('messages')
        .insert({
      'conversation_id': conversationId,
      'sender_id': userId,
      'content': trimmedContent,
    })
        .select()
        .single();

    return MessageModel.fromJson(response);
  }

  // Mark Messages As Read
  Future<void> markMessagesAsRead(
    String conversationId,
  ) async {
    final userId = _currentUserId;

    await _supabase
        .from('messages')
        .update({
      'read_at': DateTime.now().toUtc().toIso8601String(),
    })
        .eq('conversation_id', conversationId)
        .neq('sender_id', userId)
        .filter('read_at', 'is', null);
  }

  // Get Total Unread Message Count
  Future<int> getUnreadMessageCount() async {
    final userId = _currentUserId;

    final conversations = await _supabase
        .from('conversations')
        .select('id')
        .or(
      'customer_id.eq.$userId,provider_id.eq.$userId',
    );

    final conversationIds = (conversations as List)
        .map((item) => item['id'] as String)
        .toList();

    if (conversationIds.isEmpty) {
      return 0;
    }

    final response = await _supabase
        .from('messages')
        .select('id')
        .inFilter('conversation_id', conversationIds)
        .neq('sender_id', userId)
        .filter('read_at', 'is', null);

    return (response as List).length;
  }
}
