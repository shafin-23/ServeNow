class ConversationModel {
  final String id;
  final String? bookingId;
  final String? serviceId;
  final String customerId;
  final String providerId;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  const ConversationModel({
    required this.id,
    this.bookingId,
    this.serviceId,
    required this.customerId,
    required this.providerId,
    this.lastMessageAt,
    required this.createdAt,
  });

  bool get isBookingConversation => bookingId != null && bookingId!.isNotEmpty;

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String?,
      serviceId: json['service_id'] as String?,
      customerId: json['customer_id'] as String,
      providerId: json['provider_id'] as String,
      lastMessageAt: json['last_message_at'] == null
          ? null
          : DateTime.parse(json['last_message_at'] as String).toUtc(),
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'booking_id': bookingId,
      'service_id': serviceId,
      'customer_id': customerId,
      'provider_id': providerId,
      'last_message_at': lastMessageAt?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}
