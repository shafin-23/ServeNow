import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../data/models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../providers/booking_controller.dart';
import '../providers/booking_related_provider.dart';
import '../widgets/booking_action_dialogs.dart';
import 'booking_details_screen.dart';

class ProviderBookingsScreen extends ConsumerStatefulWidget {
  final String initialStatus;

  const ProviderBookingsScreen({
    super.key,
    this.initialStatus = 'all',
  });

  @override
  ConsumerState<ProviderBookingsScreen> createState() =>
      _ProviderBookingsScreenState();
}

class _ProviderBookingsScreenState
    extends ConsumerState<ProviderBookingsScreen> {
  late String _selectedStatus;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
  }

  static const List<({String value, String label})> _statusFilters = [
    (value: 'all', label: 'All'),
    (value: 'pending', label: 'Pending'),
    (value: 'confirmed', label: 'Confirmed'),
    (value: 'completed', label: 'Completed'),
    (value: 'rejected', label: 'Rejected'),
    (value: 'cancelled', label: 'Cancelled'),
  ];

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(providerBookingsProvider);
    final controllerState = ref.watch(bookingControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Management'),
        centerTitle: true,
      ),
      body: bookingsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Colors.red,
                ),
                const SizedBox(height: 12),
                const Text('Failed to load bookings'),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(providerBookingsProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (bookings) {
          if (bookings.isEmpty) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(providerBookingsProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 150),
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'No Bookings Yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Customer bookings will appear here.',
                    ),
                  ),
                ],
              ),
            );
          }

          final filteredBookings = _selectedStatus == 'all'
              ? bookings
              : bookings
                  .where(
                    (b) => b.status.toLowerCase() == _selectedStatus,
                  )
                  .toList();

          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: _statusFilters.map((filter) {
                    final count = filter.value == 'all'
                        ? bookings.length
                        : bookings
                            .where(
                              (b) => b.status.toLowerCase() == filter.value,
                            )
                            .length;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${filter.label} ($count)'),
                        selected: _selectedStatus == filter.value,
                        onSelected: (_) {
                          setState(() => _selectedStatus = filter.value);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: filteredBookings.isEmpty
                    ? Center(
                        child: Text(
                          'No $_selectedStatus bookings.',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 15,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            ref.refresh(providerBookingsProvider.future),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: filteredBookings.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final booking = filteredBookings[index];

                            return _BookingCard(
                              booking: booking,
                              isLoading: controllerState.isLoading,
                              onConfirm: () => _respond(
                                context,
                                ref,
                                booking,
                                'confirmed',
                              ),
                              onReject: () => _respond(
                                context,
                                ref,
                                booking,
                                'rejected',
                              ),
                              onComplete: () => _respond(
                                context,
                                ref,
                                booking,
                                'completed',
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _respond(
      BuildContext context,
      WidgetRef ref,
      BookingModel booking,
      String status,
      ) async {
    final isConfirm = status == 'confirmed';
    final isReject = status == 'rejected';
    final isComplete = status == 'completed';

    final controller = ref.read(
      bookingControllerProvider.notifier,
    );

    if (isConfirm) {
      final confirmed = await BookingActionDialogs.showConfirmDialog(context);
      if (!confirmed || !context.mounted) return;
      await controller.respondToBooking(
        bookingId: booking.id,
        newStatus: 'confirmed',
        note: 'Confirmed by provider',
      );
    } else if (isReject) {
      final reason = await BookingActionDialogs.showRejectDialog(context);
      if (reason == null || !context.mounted) return;
      await controller.respondToBooking(
        bookingId: booking.id,
        newStatus: 'rejected',
        note: reason,
      );
    } else if (isComplete) {
      final note = await BookingActionDialogs.showCompleteDialog(
        context,
        amount: booking.priceSnapshot,
      );
      if (note == null || !context.mounted) return;
      await controller.completeBooking(
        bookingId: booking.id,
        note: note,
      );
    }

    if (!context.mounted) return;

    final state = ref.read(bookingControllerProvider);

    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to update booking: ${state.error}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isConfirm
                ? 'Booking confirmed successfully!'
                : isReject
                ? 'Booking rejected.'
                : 'Booking completed & payment marked paid!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _BookingCard extends ConsumerWidget {
  final BookingModel booking;
  final bool isLoading;
  final VoidCallback onConfirm;
  final VoidCallback onReject;
  final VoidCallback onComplete;

  const _BookingCard({
    required this.booking,
    required this.isLoading,
    required this.onConfirm,
    required this.onReject,
    required this.onComplete,
  });

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return const Color(0xFF0D9488);
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _statusColor(booking.status);
    final scheduledDate = booking.scheduledAtDhaka;
    final serviceAsync = ref.watch(bookingServiceProvider(booking.serviceId));
    final serviceTitle = serviceAsync.asData?.value?.title ?? 'Service Booking';

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookingDetailsScreen(
                bookingId: booking.id,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      serviceTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      booking.status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              _InfoRow(
                icon: Icons.person_outline,
                text: booking.customerName?.trim().isNotEmpty == true
                    ? booking.customerName!.trim()
                    : 'Customer name unavailable',
              ),

              const SizedBox(height: 10),

              _InfoRow(
                icon: Icons.calendar_today_outlined,
                text: DateFormat('dd MMM yyyy').format(scheduledDate),
              ),

              const SizedBox(height: 10),

              _InfoRow(
                icon: Icons.access_time,
                text: DateFormat('hh:mm a').format(scheduledDate),
              ),

              const SizedBox(height: 10),

              _InfoRow(
                icon: Icons.location_on_outlined,
                text: booking.serviceAddress,
              ),

              const SizedBox(height: 10),

              _InfoRow(
                icon: Icons.payments_outlined,
                text:
                    '৳${booking.priceSnapshot.toStringAsFixed(2)} • ${booking.paymentStatus.toUpperCase()}',
              ),

              if (booking.customerNote != null &&
                  booking.customerNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Customer Note',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(booking.customerNote!),
              ],

              const SizedBox(height: 12),

              Text(
                'Booking ID: ${booking.id.substring(0, 8)}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 8),

              const Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Details',
                      style: TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: Color(0xFF059669),
                    ),
                  ],
                ),
              ),

              // Pending: Confirm / Reject
              if (booking.status.toLowerCase() == 'pending') ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isLoading ? null : onReject,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isLoading ? null : onConfirm,
                        child: const Text('Confirm'),
                      ),
                    ),
                  ],
                ),
              ],

              // Confirmed: Mark as Completed
              if (booking.status.toLowerCase() == 'confirmed') ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : onComplete,
                    icon: const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                    ),
                    label: const Text('Mark as Completed'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: Colors.grey,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text),
        ),
      ],
    );
  }
}
