import '../../../services/data/models/service_model.dart';
import 'conversation_model.dart';
import 'message_model.dart';

class ChatParticipantModel {
  final String id;
  final String? fullName;
  final String? avatarUrl;
  final String? role;

  const ChatParticipantModel({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.role,
  });

  factory ChatParticipantModel.fromJson(Map<String, dynamic> json) {
    return ChatParticipantModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: json['role'] as String?,
    );
  }

  String get displayName {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) {
      return role == 'provider' ? 'Service Provider' : 'Customer';
    }
    return name;
  }

  String get roleLabel {
    if (role == 'provider') return 'Service Provider';
    if (role == 'customer') return 'Customer';
    return 'ServeNow Chat';
  }
}

class ChatInboxModel {
  final ConversationModel conversation;
  final ChatParticipantModel? otherUser;
  final ServiceModel? service;
  final MessageModel? lastMessage;
  final int unreadCount;

  const ChatInboxModel({
    required this.conversation,
    this.otherUser,
    this.service,
    this.lastMessage,
    this.unreadCount = 0,
  });

  String get displayName => otherUser?.displayName ?? 'ServeNow User';

  String? get avatarUrl => otherUser?.avatarUrl;

  String? get otherUserRole => otherUser?.role;

  String? get serviceTitle => service?.title;
}
