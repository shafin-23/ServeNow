class ProviderPublicProfileModel {
  final String id;
  final String? fullName;
  final String? avatarUrl;

  const ProviderPublicProfileModel({
    required this.id,
    this.fullName,
    this.avatarUrl,
  });

  factory ProviderPublicProfileModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return ProviderPublicProfileModel(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
