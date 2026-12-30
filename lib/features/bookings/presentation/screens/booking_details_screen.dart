
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/booking_controller.dart';
import '../providers/booking_details_provider.dart';
import '../providers/booking_related_provider.dart';
import '../widgets/booking_action_dialogs.dart';

import '../../../reviews/presentation/screens/submit_review_screen.dart';
import '../../../reviews/presentation/providers/review_provider.dart';

import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../../services/presentation/widgets/service_image.dart';

class BookingDetailsScreen extends ConsumerWidget {
  final String bookingId;

  const BookingDetailsScreen({
    super.key,
    required this.bookingId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingAsync = ref.watch(
      bookingDetailsProvider(bookingId),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      appBar: AppBar(
        title: const Text(
          'Booking Details',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF0F172A),
        iconTheme: const IconThemeData(
          color: Color(0xFF0F172A),
        ),
        elevation: 0,
        centerTitle: false,
      ),
      body: bookingAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => _buildError(context, ref),
        data: (booking) {
          if (booking == null) {
            return const Center(
              child: Text(
                'Booking not found.',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                ),
              ),
            );
          }

          final serviceAsync = ref.watch(
            bookingServiceProvider(booking.serviceId),
          );

          final providerAsync = ref.watch(
            bookingProviderProfileProvider(booking.providerId),
          );

          final historyAsync = ref.watch(
            bookingStatusHistoryProvider(booking.id),
          );

          final currentUserId =
              Supabase.instance.client.auth.currentUser?.id;

          final isCurrentUserProvider =
              currentUserId != null &&
                  currentUserId == booking.providerId;

          final isCurrentUserCustomer =
              currentUserId != null &&
                  currentUserId == booking.customerId;

          final reviewAsync = ref.watch(
            bookingReviewProvider(booking.id),
          );

          final canReview =
              booking.status.toLowerCase() == 'completed' &&
                  isCurrentUserCustomer;

          final controllerState = ref.watch(bookingControllerProvider);
          final isActionLoading = controllerState.isLoading;

          final providerName =
          providerAsync.asData?.value?.fullName?.trim();

          final customerName = booking.customerName?.trim();

          final otherUserName = isCurrentUserProvider
              ? (customerName != null && customerName.isNotEmpty
              ? customerName
              : 'Customer')
              : (providerName != null && providerName.isNotEmpty
              ? providerName
              : 'Service Provider');

          final chatButtonText = isCurrentUserProvider
              ? 'Chat with Customer'
              : 'Chat with Service Provider';

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(bookingDetailsProvider(bookingId));
              ref.invalidate(bookingStatusHistoryProvider(booking.id));
              ref.invalidate(bookingServiceProvider(booking.serviceId));

              ref.invalidate(
                bookingProviderProfileProvider(booking.providerId),
              );

              ref.invalidate(
                bookingReviewProvider(booking.id),
              );

              await ref.read(
                bookingDetailsProvider(bookingId).future,
              );
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusCard(booking.status),

                  const SizedBox(height: 16),

                  _buildBookingActions(
                    context: context,
                    ref: ref,
                    booking: booking,
                    isProvider: isCurrentUserProvider,
                    isCustomer: isCurrentUserCustomer,
                    isLoading: isActionLoading,
                  ),

                  _buildChatButton(
                    context: context,
                    ref: ref,
                    booking: booking,
                    otherUserName: otherUserName,
                    currentUserId: currentUserId,
                    buttonText: chatButtonText,
                  ),

                  if (canReview) ...[
                    const SizedBox(height: 20),
                    _buildSectionTitle('Your Review'),
                    const SizedBox(height: 12),
                    reviewAsync.when(
                      loading: () => _buildLoadingCard(),
                      error: (error, stack) => _buildUnavailableCard(
                        'Review status could not be loaded.',
                      ),
                      data: (review) {
                        if (review != null) {
                          return _buildAlreadyReviewedCard(
                            context,
                            ref,
                            booking,
                            review,
                          );
                        }

                        return _buildReviewButton(
                          context,
                          ref,
                          booking,
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 20),

                  _buildSectionTitle('Service Information'),
                  const SizedBox(height: 12),

                  serviceAsync.when(
                    loading: () => _buildLoadingCard(),
                    error: (error, stack) => _buildUnavailableCard(
                      'Service information unavailable.',
                    ),
                    data: (service) {
                      if (service == null) {
                        return _buildUnavailableCard(
                          'Service information not found.',
                        );
                      }

                      return _buildServiceCard(service);
                    },
                  ),

                  if (isCurrentUserProvider) ...[
                    const SizedBox(height: 24),
                    _buildSectionTitle('Customer Information'),
                    const SizedBox(height: 12),
                    _buildCustomerCard(booking.customerName),
                  ],

                  const SizedBox(height: 24),

                  _buildSectionTitle('Provider Information'),
                  const SizedBox(height: 12),

                  providerAsync.when(
                    loading: () => _buildLoadingCard(),
                    error: (error, stack) => _buildUnavailableCard(
                      'Provider information unavailable.',
                    ),
                    data: (provider) {
                      if (provider == null) {
                        return _buildUnavailableCard(
                          'Provider information not found.',
                        );
                      }

                      return _buildProviderCard(provider);
                    },
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle('Booking Information'),
                  const SizedBox(height: 12),

                  _buildBookingInfoCard(booking),

                  const SizedBox(height: 24),

                  _buildSectionTitle('Payment Information'),
                  const SizedBox(height: 12),

                  _buildPaymentCard(booking),

                  const SizedBox(height: 24),

                  _buildSectionTitle('Status History'),
                  const SizedBox(height: 12),

                  historyAsync.when(
                    loading: () => _buildLoadingCard(),
                    error: (error, stack) => _buildUnavailableCard(
                      'Status history could not be loaded.',
                    ),
                    data: (history) {
                      if (history.isEmpty) {
                        return _buildUnavailableCard(
                          'No status history available yet.',
                        );
                      }

                      return _buildHistoryCard(history);
                    },
                  ),

                  const SizedBox(height: 24),

                  _buildBookingId(booking.id),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Chat Button
  Widget _buildChatButton({
    required BuildContext context,
    required WidgetRef ref,
    required dynamic booking,
    required String otherUserName,
    required String? currentUserId,
    required String buttonText,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: () async {
          debugPrint('CHAT: Button tapped');

          if (currentUserId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please login to use chat.'),
              ),
            );
            return;
          }

          final isCustomer = currentUserId == booking.customerId;
          final isProvider = currentUserId == booking.providerId;

          debugPrint('CHAT: Current user = $currentUserId');
          debugPrint('CHAT: Customer = ${booking.customerId}');
          debugPrint('CHAT: Provider = ${booking.providerId}');

          if (!isCustomer && !isProvider) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'You are not authorized to access this chat.',
                ),
              ),
            );
            return;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Opening chat...'),
              duration: Duration(seconds: 2),
            ),
          );

          try {
            debugPrint('CHAT: Fetching conversation');

            final conversation = await ref.read(
              getOrCreateConversationProvider((
              bookingId: booking.id,
              customerId: booking.customerId,
              providerId: booking.providerId,
              serviceId: booking.serviceId,
              )).future,
            );

            debugPrint(
              'CHAT: Conversation ID = ${conversation.id}',
            );

            if (!context.mounted) return;

            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  conversation: conversation,
                  otherUserName: otherUserName,
                ),
              ),
            );

            ref.invalidate(conversationsProvider);
            ref.invalidate(unreadMessageCountProvider);
          } catch (e, stackTrace) {
            debugPrint('CHAT ERROR: $e');
            debugPrintStack(stackTrace: stackTrace);

            if (!context.mounted) return;

            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Chat error: $e'),
                backgroundColor: const Color(0xFFDC2626),
                duration: const Duration(seconds: 6),
              ),
            );
          }
        },
        icon: const Icon(Icons.chat_bubble_outline),
        label: Text(
          buttonText,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF059669),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // Review Button
  Widget _buildReviewButton(
      BuildContext context,
      WidgetRef ref,
      dynamic booking,
      ) {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How was your experience?',
            style: TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Share your feedback by rating this service.',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SubmitReviewScreen(
                      booking: booking,
                    ),
                  ),
                );

                if (result == true) {
                  ref.invalidate(
                    bookingReviewProvider(booking.id),
                  );

                  ref.invalidate(
                    serviceReviewsProvider(booking.serviceId),
                  );

                  ref.invalidate(
                    providerReviewsProvider(booking.providerId),
                  );

                  ref.invalidate(
                    serviceAverageRatingProvider(booking.serviceId),
                  );

                  ref.invalidate(
                    providerAverageRatingProvider(booking.providerId),
                  );
                }
              },
              icon: const Icon(Icons.star_outline),
              label: const Text('Write a Review'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Already Reviewed Card
  Widget _buildAlreadyReviewedCard(
    BuildContext context,
    WidgetRef ref,
    dynamic booking,
    dynamic review,
  ) {
    final int rating = review.rating as int;
    final String? comment = review.comment as String?;

    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF16A34A),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'You have reviewed this service',
                  style: TextStyle(
                    color: Color(0xFF16A34A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SubmitReviewScreen(
                        booking: booking,
                        existingReview: review,
                      ),
                    ),
                  );

                  if (result == true) {
                    ref.invalidate(bookingReviewProvider(booking.id));
                    ref.invalidate(serviceReviewsProvider(booking.serviceId));
                    ref.invalidate(providerReviewsProvider(booking.providerId));
                    ref.invalidate(
                      serviceAverageRatingProvider(booking.serviceId),
                    );
                    ref.invalidate(
                      providerAverageRatingProvider(booking.providerId),
                    );
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
              5,
                  (index) => Icon(
                index < rating ? Icons.star : Icons.star_border,
                color: const Color(0xFFF59E0B),
                size: 24,
              ),
            ),
          ),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              comment,
              style: const TextStyle(
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Color(0xFFDC2626),
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Failed to load booking details.',
              style: TextStyle(
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                ref.invalidate(bookingDetailsProvider(bookingId));
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingActions({
    required BuildContext context,
    required WidgetRef ref,
    required dynamic booking,
    required bool isProvider,
    required bool isCustomer,
    required bool isLoading,
  }) {
    final status = (booking.status as String).toLowerCase();

    if (isProvider && status == 'pending') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final reason =
                              await BookingActionDialogs.showRejectDialog(
                            context,
                          );
                          if (reason == null || !context.mounted) return;

                          await ref
                              .read(bookingControllerProvider.notifier)
                              .respondToBooking(
                                bookingId: booking.id,
                                newStatus: 'rejected',
                                note: reason,
                              );

                          if (!context.mounted) return;
                          final state = ref.read(bookingControllerProvider);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                state.hasError
                                    ? 'Failed: ${state.error}'
                                    : 'Booking rejected.',
                              ),
                              backgroundColor: state.hasError
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF059669),
                            ),
                          );
                        },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final ok =
                              await BookingActionDialogs.showConfirmDialog(
                            context,
                          );
                          if (!ok || !context.mounted) return;

                          await ref
                              .read(bookingControllerProvider.notifier)
                              .respondToBooking(
                                bookingId: booking.id,
                                newStatus: 'confirmed',
                                note: 'Confirmed by provider',
                              );

                          if (!context.mounted) return;
                          final state = ref.read(bookingControllerProvider);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                state.hasError
                                    ? 'Failed: ${state.error}'
                                    : 'Booking confirmed!',
                              ),
                              backgroundColor: state.hasError
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF059669),
                            ),
                          );
                        },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Confirm'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (isProvider && status == 'confirmed') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: isLoading
                ? null
                : () async {
                    final note = await BookingActionDialogs.showCompleteDialog(
                      context,
                      amount: (booking.priceSnapshot as num).toDouble(),
                    );
                    if (note == null || !context.mounted) return;

                    await ref
                        .read(bookingControllerProvider.notifier)
                        .completeBooking(
                          bookingId: booking.id,
                          note: note,
                        );

                    if (!context.mounted) return;
                    final state = ref.read(bookingControllerProvider);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          state.hasError
                              ? 'Failed: ${state.error}'
                              : 'Booking completed & payment marked paid!',
                        ),
                        backgroundColor: state.hasError
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF059669),
                      ),
                    );
                  },
            icon: const Icon(Icons.task_alt_rounded, size: 20),
            label: const Text(
              'Mark as Completed',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    }

    if (isCustomer && (status == 'pending' || status == 'confirmed')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: isLoading
                ? null
                : () async {
                    final reason =
                        await BookingActionDialogs.showCancelDialog(context);
                    if (reason == null || !context.mounted) return;

                    await ref
                        .read(bookingControllerProvider.notifier)
                        .cancelBooking(
                          bookingId: booking.id,
                          note: reason,
                        );

                    if (!context.mounted) return;
                    final state = ref.read(bookingControllerProvider);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          state.hasError
                              ? 'Cancellation failed: ${state.error}'
                              : 'Booking cancelled successfully.',
                        ),
                        backgroundColor: state.hasError
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF059669),
                      ),
                    );
                  },
            icon: const Icon(Icons.cancel_outlined, size: 18),
            label: const Text(
              'Cancel Booking',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFDC2626)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildStatusCard(String status) {
    final color = _statusColor(status);
    final normalized = status.toLowerCase();
    final isTerminatedEarly =
        normalized == 'cancelled' || normalized == 'rejected';
    final currentStep = normalized == 'completed'
        ? 2
        : normalized == 'confirmed'
            ? 1
            : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                _statusIcon(status),
                color: color,
                size: 32,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Booking Status',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _capitalize(status),
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isTerminatedEarly) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                _buildProgressNode('Requested', 0, currentStep),
                _buildProgressConnector(currentStep >= 1),
                _buildProgressNode('Confirmed', 1, currentStep),
                _buildProgressConnector(currentStep >= 2),
                _buildProgressNode('Completed', 2, currentStep),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressNode(String label, int stepIndex, int currentStep) {
    final isDone = currentStep >= stepIndex;
    return Column(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF059669) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone
                  ? const Color(0xFF059669)
                  : const Color(0xFFCBD5E1),
              width: 2,
            ),
          ),
          child: isDone
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
            color: isDone
                ? const Color(0xFF047857)
                : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressConnector(bool isActive) {
    return Expanded(
      child: Container(
        height: 2.5,
        margin: const EdgeInsets.only(bottom: 20, left: 4, right: 4),
        color: isActive ? const Color(0xFF059669) : const Color(0xFFCBD5E1),
      ),
    );
  }

  Widget _buildServiceCard(dynamic service) {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (service.imageUrl != null &&
              service.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ServiceImage(
                imageUrl: service.imageUrl,
                height: 170,
                width: double.infinity,
              ),
            ),
          if (service.imageUrl != null &&
              service.imageUrl!.isNotEmpty)
            const SizedBox(height: 14),
          Text(
            service.title,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (service.description != null &&
              service.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              service.description!,
              style: const TextStyle(
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            '৳${service.price.toStringAsFixed(2)} / ${_capitalize(service.priceType.replaceAll('_', ' '))}',
            style: const TextStyle(
              color: Color(0xFF059669),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(String? customerName) {
    final name = customerName?.trim();

    return _buildCard(
      child: Row(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFFECFDF5),
            child: Icon(
              Icons.person_outline,
              color: Color(0xFF059669),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name != null && name.isNotEmpty
                      ? name
                      : 'Customer name unavailable',
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Customer',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard(dynamic provider) {
    final providerName = provider.fullName?.trim();

    final hasAvatar = provider.avatarUrl != null &&
        provider.avatarUrl!.isNotEmpty;

    return _buildCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFFECFDF5),
            backgroundImage: hasAvatar
                ? CachedNetworkImageProvider(provider.avatarUrl!)
                : null,
            child: !hasAvatar
                ? const Icon(
              Icons.person,
              color: Color(0xFF059669),
              size: 28,
            )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  providerName != null && providerName.isNotEmpty
                      ? providerName
                      : 'Service Provider',
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Service Provider',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingInfoCard(dynamic booking) {
    final scheduledAtDhaka =
    booking.scheduledAt.toUtc().add(const Duration(hours: 6));

    return _buildCard(
      child: Column(
        children: [
          _infoRow(
            Icons.calendar_today_outlined,
            'Date',
            DateFormat('dd MMM yyyy').format(scheduledAtDhaka),
          ),
          _infoRow(
            Icons.access_time,
            'Time',
            DateFormat('hh:mm a').format(scheduledAtDhaka),
          ),
          _infoRow(
            Icons.location_on_outlined,
            'Service Address',
            booking.serviceAddress,
          ),
          _infoRow(
            Icons.notes_outlined,
            'Customer Note',
            booking.customerNote?.isNotEmpty == true
                ? booking.customerNote!
                : 'No additional note',
          ),
          _infoRow(
            Icons.event_available_outlined,
            'Booking Created',
            DateFormat('dd MMM yyyy').format(booking.createdAt),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(dynamic booking) {
    return _buildCard(
      child: Column(
        children: [
          _infoRow(
            Icons.payments_outlined,
            'Amount',
            '৳${booking.priceSnapshot.toStringAsFixed(2)}',
          ),
          _infoRow(
            Icons.account_balance_wallet_outlined,
            'Payment Method',
            _capitalize(
              booking.paymentMethod.replaceAll('_', ' '),
            ),
          ),
          _infoRow(
            Icons.receipt_long_outlined,
            'Payment Status',
            _capitalize(booking.paymentStatus),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(List history) {
    return _buildCard(
      child: Column(
        children: List.generate(history.length, (index) {
          final item = history[index];
          final isLast = index == history.length - 1;
          final color = _statusColor(item.newStatus);

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: Column(
                    children: [
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: const Color(0xFFE2EBE7),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _capitalize(item.newStatus),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          DateFormat('dd MMM yyyy, hh:mm a')
                              .format(item.createdAt.toLocal()),
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                        if (item.note != null &&
                            item.note!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            item.note!,
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBookingId(String id) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Booking ID: $id',
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2EBE7),
        ),
      ),
      child: child,
    );
  }

  Widget _buildLoadingCard() {
    return _buildCard(
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildUnavailableCard(String message) {
    return _buildCard(
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFF64748B),
        ),
      ),
    );
  }

  Widget _infoRow(
      IconData icon,
      String title,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: const Color(0xFF64748B),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF16A34A);
      case 'rejected':
        return const Color(0xFFDC2626);
      case 'completed':
        return const Color(0xFF059669);
      case 'cancelled':
        return const Color(0xFF64748B);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'rejected':
        return Icons.cancel_outlined;
      case 'completed':
        return Icons.task_alt;
      case 'cancelled':
        return Icons.block_outlined;
      default:
        return Icons.pending_outlined;
    }
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return value[0].toUpperCase() +
        value.substring(1).toLowerCase();
  }
}
