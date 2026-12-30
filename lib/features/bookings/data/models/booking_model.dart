class BookingModel {
  final String id;
  final String serviceId;
  final String customerId;
  final String providerId;
  final DateTime scheduledAt;
  final String serviceAddress;
  final String? customerNote;
  final double priceSnapshot;
  final String priceTypeSnapshot;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? customerName;

  const BookingModel({
    required this.id,
    required this.serviceId,
    required this.customerId,
    required this.providerId,
    required this.scheduledAt,
    required this.serviceAddress,
    this.customerNote,
    required this.priceSnapshot,
    required this.priceTypeSnapshot,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.createdAt,
    required this.updatedAt,
    this.customerName,
  });

  DateTime get scheduledAtDhaka =>
      scheduledAt.toUtc().add(const Duration(hours: 6));

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as String,
      serviceId: json['service_id'] as String,
      customerId: json['customer_id'] as String,
      providerId: json['provider_id'] as String,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String).toUtc(),
      serviceAddress: json['service_address'] as String,
      customerNote: json['customer_note'] as String?,
      priceSnapshot: (json['price_snapshot'] as num).toDouble(),
      priceTypeSnapshot: json['price_type_snapshot'] as String,
      status: json['status'] as String,
      paymentMethod: json['payment_method'] as String,
      paymentStatus: json['payment_status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toUtc(),
      customerName: json['customer_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'service_id': serviceId,
      'customer_id': customerId,
      'provider_id': providerId,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'service_address': serviceAddress,
      'customer_note': customerNote,
      'price_snapshot': priceSnapshot,
      'price_type_snapshot': priceTypeSnapshot,
      'status': status,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}
