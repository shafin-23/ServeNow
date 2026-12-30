
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../categories/data/models/category_model.dart';
import '../../../categories/presentation/providers/category_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../provider_services/presentation/screens/my_services_screen.dart';
import '../../../provider_services/presentation/screens/add_service_screen.dart';
import '../../../bookings/presentation/providers/booking_provider.dart';
import '../../../bookings/presentation/screens/my_bookings_screen.dart';
import '../../../bookings/presentation/screens/provider_bookings_screen.dart';
import '../../../reviews/presentation/providers/review_provider.dart';
import '../../../reviews/data/models/review_model.dart';
import '../../../availability/presentation/screens/provider_availability.dart';
import '../../../services/data/models/service_model.dart';
import '../../../services/presentation/providers/service_provider.dart';
import '../../../services/presentation/screens/service_details_screen.dart';
import '../../../services/presentation/widgets/service_image.dart';

import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../notifications/presentation/screens/notification_screen.dart';

// Chat
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../chat/presentation/screens/chat_inbox_screen.dart';
import '../providers/location_provider.dart';
import '../widgets/home_animated_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _popularLocations = [
    'Dhaka',
    'Chattogram',
    'Sylhet',
    'Rajshahi',
    'Khulna',
    'Barishal',
    'Rangpur',
    'Mymensingh',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAllServices({String? query, bool openFilter = false}) {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }
    if (openFilter) {
      params['filter'] = 'true';
    }

    context.pushNamed('all-services', queryParameters: params);
  }

  Future<void> _showLocationPicker() async {
    final currentLocation = ref.read(selectedLocationProvider) ?? '';
    final customController = TextEditingController(text: currentLocation);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Your Location',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose a city or enter your area for faster booking.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: customController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'e.g., Dhanmondi, Dhaka',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                onSubmitted: (value) {
                  ref
                      .read(selectedLocationProvider.notifier)
                      .setLocation(value);
                  Navigator.pop(sheetContext);
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Popular Cities',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _popularLocations.map((city) {
                  final isSelected =
                      currentLocation.toLowerCase() == city.toLowerCase();
                  return ActionChip(
                    label: Text(city),
                    backgroundColor: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.12)
                        : theme.scaffoldBackgroundColor,
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : theme.dividerColor,
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onPressed: () {
                      ref
                          .read(selectedLocationProvider.notifier)
                          .setLocation(city);
                      Navigator.pop(sheetContext);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    ref
                        .read(selectedLocationProvider.notifier)
                        .setLocation(customController.text);
                    Navigator.pop(sheetContext);
                  },
                  child: const Text('Save Location'),
                ),
              ),
            ],
          ),
        );
      },
    );

    customController.dispose();
  }

  Future<void> _showAllCategoriesSheet(List<CategoryModel> categories) async {
    if (categories.isEmpty) {
      _openAllServices();
      return;
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Service Categories',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: theme.dividerColor),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _categoryIcon(category.iconName),
                            color: colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          category.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        subtitle: category.description?.isNotEmpty == true
                            ? Text(
                                category.description!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              )
                            : null,
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 15,
                          color: Color(0xFF64748B),
                        ),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          this.context.pushNamed(
                            'category-services',
                            pathParameters: {'categoryId': category.id},
                            queryParameters: {'name': category.name},
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onNavigationTap(int index) {
    if (index == 3) {
      context.push('/profile');
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  // ================= NOTIFICATION BUTTON =================

  Widget _buildNotificationButton() {
    ref.watch(notificationRealtimeProvider);
    final unreadAsync = ref.watch(unreadNotificationCountProvider);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationScreen(),
              ),
            );
          },
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            fixedSize: const Size(48, 48),
          ),
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: Color(0xFF0F172A),
          ),
          tooltip: 'Notifications',
        ),
        Positioned(
          right: 5,
          top: 3,
          child: unreadAsync.when(
            data: (count) {
              if (count == 0) {
                return const SizedBox.shrink();
              }

              return Container(
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  count > 99 ? '99+' : count.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  // ================= CHAT NAVIGATION ICON =================

  Widget _buildChatNavigationIcon(
      AsyncValue<int> unreadAsync, {
        bool active = false,
      }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          active
              ? Icons.chat_bubble_rounded
              : Icons.chat_bubble_outline_rounded,
        ),
        Positioned(
          right: -9,
          top: -7,
          child: unreadAsync.when(
            data: (count) {
              if (count == 0) {
                return const SizedBox.shrink();
              }

              return Container(
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  count > 99 ? '99+' : count.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);

    return profileAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF6FAF8),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        backgroundColor: const Color(0xFFF6FAF8),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unable to load your account.'),
              TextButton(
                onPressed: () => ref.invalidate(profileProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (profile) {
        if (profile?.role == 'provider') {
          return _buildProviderDashboard(profile?.fullName);
        }

        return _buildCustomerHome(profile?.fullName);
      },
    );
  }

  // ================= CUSTOMER HOME =================

  Widget _buildCustomerHome(String? fullName) {
    // Activate Chat Inbox Realtime
    ref.watch(chatInboxRealtimeProvider);

    // Get total unread messages
    final unreadAsync = ref.watch(unreadMessageCountProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildHomePage(fullName),
            const MyBookingsScreen(),
            const ChatInboxScreen(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavigationTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF059669),
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedFontSize: 12,
        unselectedFontSize: 12,
        elevation: 8,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: _buildChatNavigationIcon(unreadAsync),
            activeIcon: _buildChatNavigationIcon(
              unreadAsync,
              active: true,
            ),
            label: 'Chat',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // ================= PROVIDER CHAT BUTTON =================

  Widget _buildProviderChatButton(AsyncValue<int> unreadAsync) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ChatInboxScreen(),
              ),
            );
          },
          icon: const Icon(
            Icons.chat_bubble_outline_rounded,
            color: Color(0xFF0F172A),
          ),
          tooltip: 'Messages',
        ),
        Positioned(
          right: 4,
          top: 4,
          child: unreadAsync.when(
            data: (count) {
              if (count == 0) return const SizedBox.shrink();

              return Container(
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  count > 99 ? '99+' : count.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  // ================= PROVIDER DASHBOARD =================

  Widget _buildProviderDashboard(String? fullName) {
    final providerId = Supabase.instance.client.auth.currentUser!.id;

    // Activate realtime chat updates for provider
    ref.watch(chatInboxRealtimeProvider);
    final unreadChatAsync = ref.watch(unreadMessageCountProvider);

    final displayName = fullName?.trim().isNotEmpty == true
        ? fullName!.trim()
        : 'Provider';

    final servicesAsync = ref.watch(myServicesProvider);
    final bookingsAsync = ref.watch(providerBookingsProvider);

    final reviewsAsync = ref.watch(
      providerReviewsProvider(providerId),
    );

    final averageRatingAsync = ref.watch(
      providerAverageRatingProvider(providerId),
    );

    final serviceNames = servicesAsync.when(
      data: (services) => <String, String>{
        for (final service in services) service.id: service.title,
      },
      loading: () => <String, String>{},
      error: (_, _) => <String, String>{},
    );

    final totalServices = servicesAsync.when(
      data: (services) => services.length.toString(),
      loading: () => '...',
      error: (_, _) => '--',
    );

    final activeServices = servicesAsync.when(
      data: (services) =>
          services.where((service) => service.isActive).length.toString(),
      loading: () => '...',
      error: (_, _) => '--',
    );

    final completedBookings = bookingsAsync.when(
      data: (bookings) => bookings
          .where(
            (booking) => booking.status.toLowerCase() == 'completed',
      )
          .length
          .toString(),
      loading: () => '...',
      error: (_, _) => '--',
    );

    final pendingBookingsCount = bookingsAsync.when(
      data: (bookings) => bookings
          .where((booking) => booking.status.toLowerCase() == 'pending')
          .length,
      loading: () => 0,
      error: (_, _) => 0,
    );

    final confirmedBookingsCount = bookingsAsync.when(
      data: (bookings) => bookings
          .where((booking) => booking.status.toLowerCase() == 'confirmed')
          .length,
      loading: () => 0,
      error: (_, _) => 0,
    );

    final totalEarningsText = bookingsAsync.when(
      data: (bookings) {
        final total = bookings
            .where((b) => b.status.toLowerCase() == 'completed')
            .fold<double>(0, (sum, b) => sum + b.priceSnapshot);
        return '৳${NumberFormat('#,##0').format(total)} earned';
      },
      loading: () => 'Loading...',
      error: (_, _) => '',
    );

    final totalReviews = reviewsAsync.when(
      data: (reviews) => reviews.length.toString(),
      loading: () => '...',
      error: (_, _) => '--',
    );

    final averageRating = averageRatingAsync.when(
      data: (rating) => rating.toStringAsFixed(1),
      loading: () => '...',
      error: (_, _) => '--',
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Provider Dashboard',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          _buildProviderChatButton(unreadChatAsync),
          _buildNotificationButton(),
          IconButton(
            onPressed: () => context.push('/profile'),
            icon: const Icon(
              Icons.person_outline,
              color: Color(0xFF0F172A),
            ),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myServicesProvider);
          ref.invalidate(providerBookingsProvider);
          ref.invalidate(providerReviewsProvider(providerId));
          ref.invalidate(providerAverageRatingProvider(providerId));
          ref.invalidate(notificationsProvider);
          ref.invalidate(unreadNotificationCountProvider);
          ref.invalidate(chatInboxProvider);
          ref.invalidate(unreadMessageCountProvider);

          await Future.wait([
            ref.read(myServicesProvider.future),
            ref.read(providerBookingsProvider.future),
            ref.read(providerReviewsProvider(providerId).future),
            ref.read(providerAverageRatingProvider(providerId).future),
            ref.read(notificationsProvider.future),
            ref.read(unreadNotificationCountProvider.future),
            ref.read(unreadMessageCountProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Welcome back, $displayName!',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Manage your services and grow your business with ServeNow.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            // Dashboard Banner
            FadeSlideIn(
              index: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF059669),
                      Color(0xFF047857),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Business',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Manage your service listings',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.home_repair_service_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ],
                ),
              ),
            ),

            // Action-Needed Pending Requests Banner
            if (pendingBookingsCount > 0) ...[
              const SizedBox(height: 16),
              FadeSlideIn(
                index: 1,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProviderBookingsScreen(
                          initialStatus: 'pending',
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.pending_actions_rounded,
                            color: Color(0xFFD97706),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$pendingBookingsCount Pending Request${pendingBookingsCount == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Tap to review and confirm or reject',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: Color(0xFFD97706),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 28),

            // Overview
            const Text(
              'Overview',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _buildDashboardStat(
                    'Total Services',
                    totalServices,
                    Icons.home_repair_service_rounded,
                    const Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildDashboardStat(
                    'Active Services',
                    activeServices,
                    Icons.check_circle_outline_rounded,
                    const Color(0xFF16A34A),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _buildDashboardStat(
                    'Completed Bookings',
                    completedBookings,
                    Icons.task_alt_rounded,
                    const Color(0xFF16A34A),
                    subtitle: totalEarningsText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildDashboardStat(
                    'Average Rating',
                    averageRating,
                    Icons.star_rounded,
                    const Color(0xFFF59E0B),
                    subtitle: '$totalReviews Reviews',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Quick Actions
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),

            _buildActionCard(
              icon: Icons.list_alt_rounded,
              iconColor: const Color(0xFF059669),
              iconBackground: const Color(0xFFECFDF5),
              title: 'My Services',
              subtitle: 'View and manage your services',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyServicesScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionCard(
              icon: Icons.add_rounded,
              iconColor: const Color(0xFF16A34A),
              iconBackground: const Color(0xFFECFDF5),
              title: 'Add New Service',
              subtitle: 'Create a new service listing',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddServiceScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionCard(
              icon: Icons.calendar_month_outlined,
              iconColor: const Color(0xFF059669),
              iconBackground: const Color(0xFFECFDF5),
              title: 'Booking Management',
              subtitle: pendingBookingsCount > 0 || confirmedBookingsCount > 0
                  ? '$pendingBookingsCount pending · $confirmedBookingsCount confirmed'
                  : 'View and manage customer bookings',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProviderBookingsScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionCard(
              icon: Icons.access_time_rounded,
              iconColor: const Color(0xFF0D9488),
              iconBackground: const Color(0xFFCCFBF1),
              title: 'Manage Availability',
              subtitle: 'Set your weekly working days and hours',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProviderAvailabilityScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionCard(
              icon: Icons.chat_bubble_outline_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBackground: const Color(0xFFF3E8FF),
              title: 'Messages',
              subtitle: unreadChatAsync.when(
                data: (count) => count > 0
                    ? '$count unread message${count == 1 ? '' : 's'}'
                    : 'Chat with your customers',
                loading: () => 'Chat with your customers',
                error: (_, _) => 'Chat with your customers',
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChatInboxScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            // Provider Reviews
            const Text(
              'Customer Reviews',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),

            reviewsAsync.when(
              data: (reviews) => _buildReviewsSection(
                reviews,
                serviceNames,
              ),
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF059669),
                  ),
                ),
              ),
              error: (error, stackTrace) => Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE2EBE7),
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFDC2626),
                      size: 30,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Unable to load reviews.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(
                          providerReviewsProvider(providerId),
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= REVIEWS SECTION =================

  Widget _buildReviewsSection(
      List<ReviewModel> reviews,
      Map<String, String> serviceNames,
      ) {
    if (reviews.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 28,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFE2EBE7),
          ),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.rate_review_outlined,
              size: 38,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 10),
            Text(
              'No reviews yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Customer reviews will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: reviews.map((review) {
        final comment = review.comment?.trim();
        final serviceName =
            serviceNames[review.serviceId] ?? 'Service';

        final reviewDate = review.createdAt.toLocal();

        final formattedDate =
            '${reviewDate.day.toString().padLeft(2, '0')}/'
            '${reviewDate.month.toString().padLeft(2, '0')}/'
            '${reviewDate.year}';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2EBE7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF059669),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Customer',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Reviewed Service
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6FAF8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.home_repair_service_outlined,
                      color: Color(0xFF059669),
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        serviceName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Rating
              Row(
                children: [
                  ...List.generate(5, (index) {
                    return Icon(
                      index < review.rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: const Color(0xFFF59E0B),
                      size: 19,
                    );
                  }),
                  const SizedBox(width: 7),
                  Text(
                    '${review.rating}.0',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Customer Comment
              Text(
                comment?.isNotEmpty == true
                    ? comment!
                    : 'No written feedback provided.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: comment?.isNotEmpty == true
                      ? const Color(0xFF475569)
                      : const Color(0xFF94A3B8),
                  fontStyle: comment?.isNotEmpty == true
                      ? FontStyle.normal
                      : FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ================= DASHBOARD STAT CARD =================

  Widget _buildDashboardStat(
      String title,
      String value,
      IconData icon,
      Color color, {
        String? subtitle,
      }) {
    return Container(
      height: 150,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2EBE7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 26,
          ),
          const SizedBox(height: 11),
          Text(
            value,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ================= QUICK ACTION CARD =================

  Widget _buildActionCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: const Color(0xFFFFFFFF),
      elevation: 1,
      shadowColor: const Color(0x140F172A),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE2EBE7),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 12,
            height: 1.5,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Color(0xFF64748B),
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  // ================= CUSTOMER HOME PAGE =================

  Widget _buildHomePage(String? fullName) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final servicesAsync = ref.watch(allActiveServicesProvider);
    final selectedLocation = ref.watch(selectedLocationProvider);

    final categories = categoriesAsync.asData?.value ?? <CategoryModel>[];
    final categoryNames = <String, String>{
      for (final category in categories) category.id: category.name,
    };

    void openCategoryBySlug(String slug) {
      final match = categories.where((c) => c.slug == slug).firstOrNull;
      if (match != null) {
        context.pushNamed(
          'category-services',
          pathParameters: {'categoryId': match.id},
          queryParameters: {'name': match.name},
        );
      } else {
        _openAllServices();
      }
    }

    final promoSlides = [
      PromoSlideData(
        badge: 'POPULAR CHOICE',
        title: 'Sparkling Clean Home',
        subtitle: 'Deep home & kitchen cleaning by background-checked pros.',
        ctaLabel: 'Book Cleaning',
        icon: Icons.cleaning_services_rounded,
        colors: const [Color(0xFF059669), Color(0xFF047857)],
        onTap: () => openCategoryBySlug('cleaning'),
      ),
      PromoSlideData(
        badge: 'QUICK DISPATCH',
        title: 'AC & Appliance Care',
        subtitle: 'Jet wash, cooling repair & home appliance diagnostics.',
        ctaLabel: 'Explore AC Care',
        icon: Icons.ac_unit_rounded,
        colors: const [Color(0xFF0D9488), Color(0xFF0F766E)],
        onTap: () => openCategoryBySlug('appliance-repair'),
      ),
      PromoSlideData(
        badge: '60+ SERVICES',
        title: 'Need a Helping Hand?',
        subtitle: 'Plumbing, electrical, painting, shifting & beauty at home.',
        ctaLabel: 'Browse All',
        icon: Icons.home_repair_service_rounded,
        colors: const [Color(0xFF065F46), Color(0xFF064E3B)],
        onTap: () => _openAllServices(),
      ),
    ];

    return RefreshIndicator(
      color: const Color(0xFF059669),
      onRefresh: () async {
        ref.invalidate(categoriesProvider);
        ref.invalidate(allActiveServicesProvider);
        ref.invalidate(unreadNotificationCountProvider);

        await Future.wait([
          ref.read(categoriesProvider.future),
          ref.read(allActiveServicesProvider.future),
        ]);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Top Polished Header + Search Bar
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2EBE7)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF059669).withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: _buildHeader(fullName, selectedLocation),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    index: 1,
                    child: _buildSearchBar(),
                  ),
                ],
              ),
            ),
          ),

          // Auto-playing Hero Promo Carousel
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: FadeSlideIn(
                index: 2,
                child: HomePromoCarousel(slides: promoSlides),
              ),
            ),
          ),

          // Trust Highlights Strip
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: FadeSlideIn(
                index: 3,
                child: HomeTrustStrip(),
              ),
            ),
          ),

          // Service Categories
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildSectionTitle(
                'Service Categories',
                'Explore all',
                onActionTap: () => _showAllCategoriesSheet(categories),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            sliver: SliverToBoxAdapter(
              child: categoriesAsync.when(
                data: (categories) {
                  if (categories.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'No categories available.',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    );
                  }

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: categories.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.84,
                    ),
                    itemBuilder: (context, index) {
                      final category = categories[index];

                      return FadeSlideIn(
                        index: index,
                        offsetY: 14,
                        child: _buildCategoryItem(
                          category.name,
                          _categoryIcon(category.iconName),
                          onTap: () {
                            context.pushNamed(
                              'category-services',
                              pathParameters: {
                                'categoryId': category.id,
                              },
                              queryParameters: {
                                'name': category.name,
                              },
                            );
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () {
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 8,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.84,
                    ),
                    itemBuilder: (_, _) => const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        HomeShimmerBox(
                          width: 58,
                          height: 58,
                          borderRadius: 18,
                        ),
                        SizedBox(height: 8),
                        HomeShimmerBox(
                          width: 48,
                          height: 10,
                          borderRadius: 6,
                        ),
                      ],
                    ),
                  );
                },
                error: (error, stackTrace) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFDC2626),
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Unable to load categories.',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              ref.invalidate(categoriesProvider);
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Featured Services Horizontal Showcase
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildSectionTitle(
                'Featured For You',
                'View all',
                onActionTap: () => _openAllServices(),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: servicesAsync.when(
                loading: () => SizedBox(
                  height: 204,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, _) => const HomeShimmerBox(
                      width: 226,
                      height: 200,
                      borderRadius: 18,
                    ),
                  ),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (services) {
                  if (services.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  // Pick up to 1 diverse service per category for visual variety
                  final seenCategories = <String>{};
                  final diverseFeatured = <ServiceModel>[];
                  for (final service in services) {
                    if (seenCategories.add(service.categoryId)) {
                      diverseFeatured.add(service);
                    }
                    if (diverseFeatured.length >= 8) break;
                  }

                  return SizedBox(
                    height: 206,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: diverseFeatured.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        final service = diverseFeatured[index];
                        return FadeSlideIn(
                          index: index,
                          offsetY: 12,
                          child: FeaturedServiceCard(
                            service: service,
                            categoryName:
                                categoryNames[service.categoryId] ?? 'Service',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ServiceDetailsScreen(service: service),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),

          // Popular Services
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
            sliver: SliverToBoxAdapter(
              child: _buildSectionTitle(
                'Popular Services',
                'See all',
                onActionTap: () => _openAllServices(),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            sliver: servicesAsync.when(
              loading: () => SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, _) => const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: HomeShimmerBox(
                      height: 102,
                      borderRadius: 16,
                    ),
                  ),
                  childCount: 4,
                ),
              ),
              error: (_, _) => SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2EBE7)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 30,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Unable to load services.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(allActiveServicesProvider);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (services) {
                if (services.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2EBE7)),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.home_repair_service_outlined,
                            size: 36,
                            color: Color(0xFF94A3B8),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No services available yet.',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final popular = services.take(6).toList();

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final service = popular[index];
                      return FadeSlideIn(
                        index: index,
                        offsetY: 16,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildLiveServiceCard(
                            service,
                            categoryNames[service.categoryId] ?? 'Service',
                          ),
                        ),
                      );
                    },
                    childCount: popular.length,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ================= CATEGORY ICON MAPPING =================

  IconData _categoryIcon(String iconName) {
    switch (iconName) {
      case 'cleaning_services':
        return Icons.cleaning_services_outlined;
      case 'plumbing':
        return Icons.plumbing_outlined;
      case 'electrical_services':
        return Icons.electrical_services_outlined;
      case 'format_paint':
        return Icons.format_paint_outlined;
      case 'local_shipping':
        return Icons.local_shipping_outlined;
      case 'build':
        return Icons.build_outlined;
      case 'face':
        return Icons.face_retouching_natural;
      case 'home_repair_service':
        return Icons.home_repair_service_rounded;
      default:
        return Icons.category_outlined;
    }
  }

  // ================= HEADER =================

  String _greetingText(String? fullName) {
    final hour = DateTime.now().hour;
    final prefix = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    final trimmed = fullName?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final firstName = trimmed.split(RegExp(r'\s+')).first;
      return '$prefix, $firstName!';
    }
    return '$prefix!';
  }

  Widget _buildHeader(String? fullName, String? selectedLocation) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greetingText(fullName),
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Find the right service',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _showLocationPicker,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xFF059669),
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          selectedLocation ?? 'Set your location',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: Color(0xFF475569),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _buildNotificationButton(),
      ],
    );
  }

  // ================= SEARCH BAR =================

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: (value) {
        _openAllServices(query: value);
      },
      decoration: InputDecoration(
        hintText: 'Search for services...',
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 14,
        ),
        prefixIcon: IconButton(
          onPressed: () {
            _openAllServices(query: _searchController.text);
          },
          icon: const Icon(
            Icons.search,
            color: Color(0xFF64748B),
          ),
        ),
        suffixIcon: IconButton(
          onPressed: () {
            _openAllServices(
              query: _searchController.text,
              openFilter: true,
            );
          },
          tooltip: 'Filter services',
          icon: const Icon(
            Icons.tune_rounded,
            color: Color(0xFF059669),
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFFE2EBE7),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF059669),
          ),
        ),
      ),
    );
  }

  // ================= SECTION TITLE =================

  Widget _buildSectionTitle(
    String title,
    String action, {
    required VoidCallback onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        TextButton(
          onPressed: onActionTap,
          child: Text(
            action,
            style: const TextStyle(
              color: Color(0xFF059669),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ================= CATEGORY ITEM =================

  Widget _buildCategoryItem(
      String name,
      IconData icon, {
        required VoidCallback onTap,
      }) {
    return AnimatedPressScale(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFECFDF5),
                  Color(0xFFD1FAE5),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFA7F3D0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF059669).withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 26,
              color: const Color(0xFF059669),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  // ================= POPULAR SERVICE CARD =================

  Widget _buildLiveServiceCard(ServiceModel service, String categoryName) {
    final avgRatingAsync = ref.watch(serviceAverageRatingProvider(service.id));
    final imageUrl = service.imageUrl;
    final formattedPrice = NumberFormat('#,##0.##').format(service.price);

    return AnimatedPressScale(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ServiceDetailsScreen(service: service),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFE2EBE7),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ServiceImage(
                  imageUrl: imageUrl,
                  width: 78,
                  height: 78,
                  placeholderIconSize: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6FAF8),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFFE2EBE7),
                            ),
                          ),
                          child: Text(
                            categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${service.durationMinutes} min',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        avgRatingAsync.when(
                          data: (rating) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rating > 0 ? rating.toStringAsFixed(1) : 'New',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '৳$formattedPrice'
                            '${service.priceType == 'hourly' ? '/hr' : ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
