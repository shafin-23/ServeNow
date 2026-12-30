import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/service_model.dart';
import '../widgets/service_image.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../../providers/presentation/providers/provider_profile_provider.dart';
import '../../../providers/data/models/provider_public_profile_model.dart';
import '../../../bookings/presentation/screens/create_booking_screen.dart';
import '../../../reviews/data/models/review_model.dart';
import '../../../reviews/presentation/providers/review_provider.dart';

class ServiceDetailsScreen extends ConsumerStatefulWidget {
  const ServiceDetailsScreen({
    super.key,
    required this.service,
  });

  final ServiceModel service;

  @override
  ConsumerState<ServiceDetailsScreen> createState() =>
      _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends ConsumerState<ServiceDetailsScreen> {
  bool _isOpeningChat = false;

  ServiceModel get service => widget.service;

  Future<void> _openServiceChat(ProviderPublicProfileModel? provider) async {
    if (_isOpeningChat) return;

    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to message the provider.')),
      );
      return;
    }

    if (currentUserId == service.providerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This is your own service listing.'),
        ),
      );
      return;
    }

    setState(() => _isOpeningChat = true);

    try {
      final conversation = await ref.read(
        getOrCreateServiceConversationProvider((
          serviceId: service.id,
          providerId: service.providerId,
        )).future,
      );

      if (!mounted) return;

      final providerName = provider?.fullName?.trim().isNotEmpty == true
          ? provider!.fullName!.trim()
          : 'Service Provider';

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            conversation: conversation,
            service: service,
            otherUserName: providerName,
            otherUserAvatarUrl: provider?.avatarUrl,
            otherUserRole: 'provider',
          ),
        ),
      );

      ref.invalidate(chatInboxProvider);
      ref.invalidate(conversationsProvider);
      ref.invalidate(unreadMessageCountProvider);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to start chat: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningChat = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final providerAsync =
    ref.watch(providerProfileProvider(service.providerId));

    final reviewsAsync =
    ref.watch(serviceReviewsProvider(service.id));

    final averageRatingAsync =
    ref.watch(serviceAverageRatingProvider(service.id));

    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final isOwnService =
        currentUserId != null && currentUserId == service.providerId;
    final providerProfile = providerAsync.asData?.value;

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF0F172A),
            title: const Text('Service Details'),
            flexibleSpace: FlexibleSpaceBar(
              background: ServiceImage(
                imageUrl: service.imageUrl,
                placeholderIconSize: 70,
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '৳${service.price.toStringAsFixed(0)}'
                          '${service.priceType == 'hourly' ? ' / hour' : ''}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'About this service',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    service.description?.isNotEmpty == true
                        ? service.description!
                        : 'No description available.',
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: Color(0xFF64748B),
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Divider(),

                  const SizedBox(height: 16),

                  // Provider Information
                  const Text(
                    'Provider Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _buildProviderSection(providerAsync),

                  const SizedBox(height: 24),

                  const Divider(),

                  const SizedBox(height: 16),

                  // Ratings and Reviews
                  const Text(
                    'Ratings & Reviews',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),

                  const SizedBox(height: 14),

                  _buildReviewsSection(
                    averageRatingAsync,
                    reviewsAsync,
                  ),

                  const SizedBox(height: 24),

                  const Divider(),

                  const SizedBox(height: 16),

                  // Service Information
                  const Text(
                    'Service Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _infoRow(
                    Icons.verified_outlined,
                    'Service Status',
                    service.isActive ? 'Available' : 'Unavailable',
                  ),

                  const SizedBox(height: 12),

                  _infoRow(
                    Icons.payments_outlined,
                    'Pricing Type',
                    _formatPriceType(service.priceType),
                  ),

                  const SizedBox(height: 12),

                  _infoRow(
                    Icons.calendar_today_outlined,
                    'Listed On',
                    '${service.createdAt.day}/'
                        '${service.createdAt.month}/'
                        '${service.createdAt.year}',
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                onPressed: service.isActive && !isOwnService && !_isOpeningChat
                    ? () => _openServiceChat(providerProfile)
                    : null,
                icon: _isOpeningChat
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                label: const Text(
                  'Chat',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF059669),
                  side: const BorderSide(
                    color: Color(0xFF059669),
                    width: 1.4,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: service.isActive && !isOwnService
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CreateBookingScreen(
                                service: service,
                              ),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Book Now',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reviews Section
  Widget _buildReviewsSection(
      AsyncValue<double> averageRatingAsync,
      AsyncValue<List<ReviewModel>> reviewsAsync,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2EBE7),
        ),
      ),
      child: reviewsAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Reviews Error: $error');

          return const Center(
            child: Text(
              'Unable to load reviews.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
          );
        },
        data: (reviews) {
          if (reviews.isEmpty) {
            return Column(
              children: [
                const Icon(
                  Icons.rate_review_outlined,
                  size: 42,
                  color: Color(0xFF94A3B8),
                ),

                const SizedBox(height: 10),

                const Text(
                  'No reviews yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Be the first customer to review this service.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Average Rating
              averageRatingAsync.when(
                loading: () => const SizedBox(
                  height: 55,
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (averageRating) {
                  return Row(
                    children: [
                      Text(
                        averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStars(averageRating),

                          const SizedBox(height: 4),

                          Text(
                            '${reviews.length} ${reviews.length == 1 ? 'Review' : 'Reviews'}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),

              const Divider(),

              const SizedBox(height: 8),

              // Individual Reviews
              ...reviews.map(
                    (review) => _buildReviewItem(review),
              ),
            ],
          );
        },
      ),
    );
  }

  // Individual Review Card
  Widget _buildReviewItem(ReviewModel review) {
    final comment = review.comment?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 19,
                backgroundColor: Color(0xFFECFDF5),
                child: Icon(
                  Icons.person_outline,
                  color: Color(0xFF059669),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verified Customer',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      '${review.createdAt.day}/'
                          '${review.createdAt.month}/'
                          '${review.createdAt.year}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),

              _buildStars(review.rating.toDouble()),
            ],
          ),

          if (comment.isNotEmpty) ...[
            const SizedBox(height: 12),

            Text(
              comment,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Star Rating Widget
  Widget _buildStars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starNumber = index + 1;

        return Icon(
          rating >= starNumber
              ? Icons.star
              : rating >= starNumber - 0.5
              ? Icons.star_half
              : Icons.star_border,
          size: 18,
          color: const Color(0xFFF59E0B),
        );
      }),
    );
  }

  // Provider Information
  Widget _buildProviderSection(
      AsyncValue<ProviderPublicProfileModel?> providerAsync,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2EBE7),
        ),
      ),
      child: providerAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stackTrace) {
          debugPrint('Provider Profile Error: $error');

          return const Text(
            'Unable to load provider information.',
            style: TextStyle(
              color: Color(0xFF64748B),
            ),
          );
        },
        data: (provider) {
          if (provider == null) {
            return const Text(
              'Provider information unavailable.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            );
          }

          final name = provider.fullName?.trim().isNotEmpty == true
              ? provider.fullName!.trim()
              : 'Service Provider';

          final avatarUrl = provider.avatarUrl?.trim();

          return Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: avatarUrl != null && avatarUrl.isNotEmpty
                      ? CachedNetworkImage(
                    imageUrl: avatarUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _providerPlaceholder(),
                    errorWidget: (context, url, error) {
                      debugPrint('Provider Avatar URL: $url');
                      debugPrint('Provider Avatar Error: $error');

                      return const ColoredBox(
                        color: Color(0xFFECFDF5),
                        child: Icon(
                          Icons.broken_image,
                          size: 32,
                          color: Colors.red,
                        ),
                      );
                    },
                  )
                      : _providerPlaceholder(),
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Service Provider',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.person_outline,
                color: Color(0xFF059669),
                size: 22,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _providerPlaceholder() {
    return Container(
      color: const Color(0xFFECFDF5),
      child: const Icon(
        Icons.person,
        size: 32,
        color: Color(0xFF059669),
      ),
    );
  }

  Widget _infoRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF059669),
          size: 22,
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFF64748B),
            ),
          ),
        ),

        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  String _formatPriceType(String value) {
    switch (value) {
      case 'hourly':
        return 'Hourly';
      case 'starting_from':
        return 'Starting From';
      default:
        return 'Fixed Price';
    }
  }
}
