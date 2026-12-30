class BookingStatusHistoryModel {
  final String id;
  final String bookingId;
  final String? oldStatus;
  final String newStatus;
  final String changedBy;
  final String? note;
  final DateTime createdAt;

  const BookingStatusHistoryModel({
    required this.id,
    required this.bookingId,
    this.oldStatus,
    required this.newStatus,
    required this.changedBy,
    this.note,
    required this.createdAt,
  });

  factory BookingStatusHistoryModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return BookingStatusHistoryModel(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String,
      oldStatus: json['old_status'] as String?,
      newStatus: json['new_status'] as String,
      changedBy: json['changed_by'] as String,
      note: json['note'] as String?,
      createdAt: DateTime.parse(
        json['created_at'] as String,
      ),
    );
  }
}
