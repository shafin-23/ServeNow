
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/notification_provider.dart';
import '../../data/models/notification_model.dart';

import '../../../bookings/presentation/providers/booking_details_provider.dart';
import '../../../bookings/presentation/providers/booking_related_provider.dart';
import '../../../bookings/presentation/screens/booking_details_screen.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep realtime notifications active on this screen.
    ref.watch(notificationRealtimeProvider);

    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadAsync = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          unreadAsync.when(
            data: (count) {
              if (count == 0) return const SizedBox.shrink();

              return TextButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(notificationControllerProvider.notifier)
                        .markAllAsRead();
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                },
                child: const Text(
                  'Mark all read',
                  style: TextStyle(
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF059669),
          ),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Unable to load notifications',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(unreadNotificationCountProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (notifications) {
          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            color: const Color(0xFF059669),
            onRefresh: () async {
              ref.invalidate(notificationsProvider);
              ref.invalidate(unreadNotificationCountProvider);

              await ref.read(notificationsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                unreadAsync.when(
                  data: (count) => count > 0
                      ? Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      '$count unread notification${count == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  )
                      : const SizedBox.shrink(),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                ...notifications.map(
                      (notification) => _buildNotificationCard(
                    context,
                    ref,
                    notification,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(
      BuildContext context,
      WidgetRef ref,
      NotificationModel notification,
      ) {
    final color = _getNotificationColor(notification.type);
    final icon = _getNotificationIcon(notification.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: notification.isRead
            ? Colors.white
            : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification.isRead
              ? const Color(0xFFE2EBE7)
              : const Color(0xFFA7F3D0),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _handleNotificationTap(
          context,
          ref,
          notification,
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF059669),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xFF64748B),
                      ),
                    ),

                    // Related service information
                    if (notification.bookingId != null) ...[
                      const SizedBox(height: 10),
                      _buildServiceInfo(
                        ref,
                        notification.bookingId!,
                      ),
                    ],

                    const SizedBox(height: 10),

                    // Exact notification time + relative time
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _formatTime(notification.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          TextButton(
                            onPressed: () => _markAsRead(
                              context,
                              ref,
                              notification.id,
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Mark as read',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF059669),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),

                    if (notification.bookingId != null) ...[
                      const SizedBox(height: 5),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'View booking',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF059669),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 11,
                            color: Color(0xFF059669),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Fetch related service title using bookingId.
  Widget _buildServiceInfo(
      WidgetRef ref,
      String bookingId,
      ) {
    final bookingAsync = ref.watch(
      bookingDetailsProvider(bookingId),
    );

    return bookingAsync.when(
      loading: () => const Text(
        'Loading service information...',
        style: TextStyle(
          fontSize: 12,
          color: Color(0xFF94A3B8),
        ),
      ),
      error: (_, _) => const Text(
        'Service information unavailable',
        style: TextStyle(
          fontSize: 12,
          color: Color(0xFF94A3B8),
        ),
      ),
      data: (booking) {
        if (booking == null) {
          return const Text(
            'Booking information unavailable',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF94A3B8),
            ),
          );
        }

        final serviceAsync = ref.watch(
          bookingServiceProvider(booking.serviceId),
        );

        return serviceAsync.when(
          loading: () => const Text(
            'Loading service name...',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF94A3B8),
            ),
          ),
          error: (_, _) => const Text(
            'Service name unavailable',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF94A3B8),
            ),
          ),
          data: (service) {
            if (service == null) {
              return const Text(
                'Service not available',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                ),
              );
            }

            return Row(
              children: [
                const Icon(
                  Icons.home_repair_service_outlined,
                  size: 16,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    service.title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF059669),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Handle notification tap.
  Future<void> _handleNotificationTap(
      BuildContext context,
      WidgetRef ref,
      NotificationModel notification,
      ) async {
    if (!notification.isRead) {
      try {
        await ref
            .read(notificationControllerProvider.notifier)
            .markAsRead(notification.id);
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to update notification: $e'),
          ),
        );
      }
    }

    if (!context.mounted) return;

    final bookingId = notification.bookingId;

    if (bookingId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingDetailsScreen(
          bookingId: bookingId,
        ),
      ),
    );
  }

  Future<void> _markAsRead(
      BuildContext context,
      WidgetRef ref,
      String notificationId,
      ) async {
    try {
      await ref
          .read(notificationControllerProvider.notifier)
          .markAsRead(notificationId);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update notification: $e'),
        ),
      );
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 48,
                color: Color(0xFF059669),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Notifications Yet',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'We will notify you when there is an update about your bookings.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'new_booking':
        return Icons.event_available_rounded;
      case 'booking_confirmed':
        return Icons.check_circle_outline_rounded;
      case 'booking_rejected':
        return Icons.cancel_outlined;
      case 'booking_cancelled':
        return Icons.event_busy_rounded;
      case 'booking_completed':
        return Icons.task_alt_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'new_booking':
        return const Color(0xFF059669);
      case 'booking_confirmed':
        return const Color(0xFF16A34A);
      case 'booking_rejected':
      case 'booking_cancelled':
        return const Color(0xFFDC2626);
      case 'booking_completed':
        return const Color(0xFF14B8A6);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _formatTime(DateTime dateTime) {
    final localTime = dateTime.toLocal();
    final now = DateTime.now();
    final difference = now.difference(localTime);

    final exactTime = DateFormat('hh:mm a').format(localTime);

    if (difference.isNegative || difference.inSeconds < 60) {
      return '$exactTime · Just now';
    }

    if (difference.inMinutes < 60) {
      return '$exactTime · ${difference.inMinutes} min ago';
    }

    if (difference.inHours < 24) {
      return '$exactTime · ${difference.inHours} hr ago';
    }

    if (difference.inDays == 1) {
      return 'Yesterday · $exactTime';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} days ago · $exactTime';
    }

    return DateFormat('dd MMM yyyy, hh:mm a').format(localTime);
  }
}
