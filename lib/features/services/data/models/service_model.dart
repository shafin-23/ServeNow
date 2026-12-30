
class ServiceModel {
  final String id;
  final String categoryId;
  final String providerId;
  final String title;
  final String? description;
  final double price;
  final String priceType;
  final String? imageUrl;
  final bool isActive;
  final int durationMinutes;
  final DateTime createdAt;

  const ServiceModel({
    required this.id,
    required this.categoryId,
    required this.providerId,
    required this.title,
    this.description,
    required this.price,
    required this.priceType,
    this.imageUrl,
    required this.isActive,
    this.durationMinutes = 60,
    required this.createdAt,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'] as String,
      categoryId: json['category_id'] as String,
      providerId: json['provider_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      priceType: json['price_type'] as String? ?? 'fixed',
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 60,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
