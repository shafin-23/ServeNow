import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../availability/data/models/service_availability_model.dart';
import '../../../availability/presentation/providers/service_availability_provider.dart';
import '../../../home/presentation/providers/location_provider.dart';
import '../../../services/data/models/service_model.dart';
import '../../../services/presentation/widgets/service_image.dart';
import '../../data/models/booking_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../providers/booking_provider.dart';
import 'booking_details_screen.dart';

class CreateBookingScreen extends ConsumerStatefulWidget {
  final ServiceModel service;

  const CreateBookingScreen({
    super.key,
    required this.service,
  });

  @override
  ConsumerState<CreateBookingScreen> createState() =>
      _CreateBookingScreenState();
}

class _CreateBookingScreenState extends ConsumerState<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _isSubmitting = false;
  bool _isLoadingBookedTimes = false;
  bool _didAutoSelectDate = false;
  List<BookingTimeInterval> _bookedIntervals = const [];
  String? _bookedTimesError;

  static const int _timeIntervalMinutes = 30;
  static const int _quickDaysCount = 14;

  @override
  void initState() {
    super.initState();
    final savedLocation = ref.read(selectedLocationProvider);
    if (savedLocation != null && savedLocation.isNotEmpty) {
      _addressController.text = savedLocation;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  String _formatEndTime(DateTime date, TimeOfDay start) {
    final startDt = DateTime(
      date.year,
      date.month,
      date.day,
      start.hour,
      start.minute,
    );
    final endDt = startDt.add(
      Duration(minutes: widget.service.durationMinutes),
    );
    return DateFormat('hh:mm a').format(endDt);
  }

  List<ServiceAvailabilityModel> _getSlotsForDate(
    List<ServiceAvailabilityModel> availability,
    DateTime date,
  ) {
    final dayOfWeek = date.weekday % 7;
    return availability
        .where((slot) => slot.dayOfWeek == dayOfWeek && slot.isActive)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  List<TimeOfDay> _getAvailableTimeOptions(
    List<ServiceAvailabilityModel> availability,
    DateTime date,
  ) {
    final daySlots = _getSlotsForDate(availability, date);
    final now = DateTime.now();

    final options = <TimeOfDay>[];
    final seenMinutes = <int>{};
    final duration = widget.service.durationMinutes;

    for (final slot in daySlots) {
      final start = _parseTime(slot.startTime);
      final end = _parseTime(slot.endTime);

      final startMinutes = start.hour * 60 + start.minute;
      final endMinutes = end.hour * 60 + end.minute;

      for (int minutes = startMinutes;
          minutes + duration <= endMinutes;
          minutes += _timeIntervalMinutes) {
        if (!seenMinutes.add(minutes)) continue;

        final scheduledAt = DateTime(
          date.year,
          date.month,
          date.day,
          minutes ~/ 60,
          minutes % 60,
        );

        if (scheduledAt.isAfter(now)) {
          options.add(
            TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
          );
        }
      }
    }

    options.sort((a, b) {
      final aMinutes = a.hour * 60 + a.minute;
      final bMinutes = b.hour * 60 + b.minute;
      return aMinutes.compareTo(bMinutes);
    });

    return options;
  }

  bool _hasBookingConflict(
    DateTime candidateStart,
    List<BookingTimeInterval> bookedIntervals,
  ) {
    final candidateEnd = candidateStart.add(
      Duration(minutes: widget.service.durationMinutes),
    );

    return bookedIntervals.any((booking) {
      return candidateStart.isBefore(booking.endAt) &&
          candidateEnd.isAfter(booking.startAt);
    });
  }

  Future<void> _onDateSelected(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);

    setState(() {
      _selectedDate = normalized;
      _selectedTime = null;
      _bookedIntervals = const [];
      _bookedTimesError = null;
      _isLoadingBookedTimes = true;
    });

    try {
      final intervals = await ref
          .read(bookingRepositoryProvider)
          .getBookedIntervals(
            serviceId: widget.service.id,
            date: normalized,
          );

      if (!mounted) return;
      if (_selectedDate == null ||
          _selectedDate!.year != normalized.year ||
          _selectedDate!.month != normalized.month ||
          _selectedDate!.day != normalized.day) {
        return;
      }

      setState(() {
        _bookedIntervals = intervals;
        _isLoadingBookedTimes = false;
      });
    } catch (e) {
      debugPrint('BOOKED TIMES RPC ERROR: $e');
      if (!mounted) return;
      setState(() {
        _bookedTimesError = 'Could not check booked slots.';
        _isLoadingBookedTimes = false;
      });
    }
  }

  void _maybeAutoSelectFirstDate(List<ServiceAvailabilityModel> availability) {
    if (_didAutoSelectDate || _selectedDate != null) return;
    if (availability.where((s) => s.isActive).isEmpty) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? firstAvailable;

    for (int i = 0; i <= 90; i++) {
      final candidate = today.add(Duration(days: i));
      if (_getAvailableTimeOptions(availability, candidate).isNotEmpty) {
        firstAvailable = candidate;
        break;
      }
    }

    if (firstAvailable != null) {
      _didAutoSelectDate = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _selectedDate == null) {
          _onDateSelected(firstAvailable!);
        }
      });
    }
  }

  Future<void> _openFullCalendar(
    List<ServiceAvailabilityModel> availability,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    bool isAvailableDay(DateTime date) {
      return _getAvailableTimeOptions(availability, date).isNotEmpty;
    }

    DateTime? firstAvailable;
    for (int i = 0; i <= 90; i++) {
      final date = today.add(Duration(days: i));
      if (isAvailableDay(date)) {
        firstAvailable = date;
        break;
      }
    }

    if (firstAvailable == null) {
      _showMessage('No available booking dates found.');
      return;
    }

    final initialDate =
        _selectedDate != null && isAvailableDay(_selectedDate!)
            ? _selectedDate!
            : firstAvailable;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      selectableDayPredicate: isAvailableDay,
    );

    if (picked != null && mounted) {
      await _onDateSelected(picked);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFDC2626) : null,
      ),
    );
  }

  Future<void> _showBookingSuccessDialog(BookingModel created) async {
    final scheduledDhaka = created.scheduledAtDhaka;
    final formattedDate = DateFormat('EEE, dd MMM yyyy').format(scheduledDhaka);
    final formattedTime = DateFormat('hh:mm a').format(scheduledDhaka);

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1.0),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: Color(0xFFECFDF5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF059669),
                      size: 46,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Booking Request Sent!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'The provider has been notified and will confirm your booking shortly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6FAF8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2EBE7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.service.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: Color(0xFF059669),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$formattedDate · $formattedTime',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Booking ID: ${created.id.substring(0, 8)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext, 'details'),
                    child: const Text('View Booking Details'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext, 'done'),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;

    if (action == 'details') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BookingDetailsScreen(bookingId: created.id),
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null || _selectedTime == null) {
      _showMessage('Please select a booking date and time slot.');
      return;
    }

    final scheduledAt = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    if (!scheduledAt.isAfter(DateTime.now())) {
      _showMessage('Please select a future date and time.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final created = await ref.read(bookingRepositoryProvider).createBooking(
            serviceId: widget.service.id,
            providerId: widget.service.providerId,
            scheduledAt: scheduledAt,
            serviceAddress: _addressController.text.trim(),
            customerNote: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            priceSnapshot: widget.service.price,
            priceTypeSnapshot: widget.service.priceType,
            durationMinutes: widget.service.durationMinutes,
          );

      ref.invalidate(customerBookingsProvider);

      if (!mounted) return;

      await _showBookingSuccessDialog(created);
    } catch (e, stackTrace) {
      debugPrint('CREATE BOOKING ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      _showMessage('Booking failed: $errorMsg', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildServiceHeaderCard() {
    final service = widget.service;
    final formattedPrice = NumberFormat('#,##0.##').format(service.price);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE7)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ServiceImage(
              imageUrl: service.imageUrl,
              width: 70,
              height: 70,
              placeholderIconSize: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '৳$formattedPrice'
                      '${service.priceType == 'hourly' ? '/hr' : ''}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: Color(0xFF059669),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${service.durationMinutes} min',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF047857),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateAndSlotsSection(
    List<ServiceAvailabilityModel> availability,
  ) {
    final activeDays = availability.where((slot) => slot.isActive).toList();
    if (activeDays.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.25)),
        ),
        child: const Text(
          'This service currently has no available working hours.',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      );
    }

    _maybeAutoSelectFirstDate(availability);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final quickDates = List.generate(
      _quickDaysCount,
      (i) => today.add(Duration(days: i)),
    );

    final allTimeOptions = _selectedDate == null
        ? <TimeOfDay>[]
        : _getAvailableTimeOptions(availability, _selectedDate!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step 1: Select Date
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '1. Select Date',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            TextButton.icon(
              onPressed: () => _openFullCalendar(availability),
              icon: const Icon(Icons.calendar_month_outlined, size: 17),
              label: const Text(
                'More dates',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Horizontal 14-day Quick Date Strip
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: quickDates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final date = quickDates[index];
              final isWorking =
                  _getAvailableTimeOptions(availability, date).isNotEmpty;
              final isSelected = _selectedDate != null &&
                  DateUtils.isSameDay(_selectedDate, date);

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: isWorking ? () => _onDateSelected(date) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF059669)
                        : isWorking
                            ? Colors.white
                            : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF059669)
                          : const Color(0xFFE2EBE7),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('EEE').format(date),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white70
                              : isWorking
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFFCBD5E1),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : isWorking
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF94A3B8),
                        ),
                      ),
                      Text(
                        DateFormat('MMM').format(date),
                        style: TextStyle(
                          fontSize: 10,
                          color: isSelected
                              ? Colors.white70
                              : isWorking
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFFCBD5E1),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        if (_selectedDate != null &&
            !quickDates.any((d) => DateUtils.isSameDay(d, _selectedDate))) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  size: 16,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 6),
                Text(
                  'Selected: ${DateFormat('EEE, dd MMM yyyy').format(_selectedDate!)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),

        // Step 2: Inline Time Slots
        const Text(
          '2. Select Time Slot',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Booked provider slots are automatically disabled.',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),

        if (_selectedDate == null)
          const Text(
            'Choose a date above to view available times.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
          )
        else if (_isLoadingBookedTimes)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF059669)),
            ),
          )
        else if (_bookedTimesError != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  _bookedTimesError!,
                  style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13),
                ),
              ),
              TextButton(
                onPressed: () => _onDateSelected(_selectedDate!),
                child: const Text('Retry'),
              ),
            ],
          )
        else if (allTimeOptions.isEmpty)
          const Text(
            'No available time slots left for this date.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allTimeOptions.map((time) {
              final candidateStart = DateTime(
                _selectedDate!.year,
                _selectedDate!.month,
                _selectedDate!.day,
                time.hour,
                time.minute,
              );
              final isBooked = _hasBookingConflict(
                candidateStart,
                _bookedIntervals,
              );
              final isSelected = _selectedTime != null &&
                  _selectedTime!.hour == time.hour &&
                  _selectedTime!.minute == time.minute;

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: isBooked
                    ? null
                    : () {
                        setState(() => _selectedTime = time);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF059669)
                        : isBooked
                            ? const Color(0xFFF1F5F9)
                            : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF059669)
                          : const Color(0xFFE2EBE7),
                    ),
                  ),
                  child: Text(
                    time.format(context),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : isBooked
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF0F172A),
                      decoration: isBooked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

        if (_selectedDate != null && _selectedTime != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_filled_rounded,
                  size: 16,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Slot: ${_selectedTime!.format(context)} – '
                    '${_formatEndTime(_selectedDate!, _selectedTime!)} '
                    '(${widget.service.durationMinutes} min)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCard() {
    final formattedPrice = NumberFormat('#,##0.##').format(widget.service.price);
    final dateLabel = _selectedDate != null
        ? DateFormat('EEE, dd MMM yyyy').format(_selectedDate!)
        : 'Not selected';
    final timeLabel = _selectedDate != null && _selectedTime != null
        ? '${_selectedTime!.format(context)} – ${_formatEndTime(_selectedDate!, _selectedTime!)}'
        : 'Not selected';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Booking Summary',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          _summaryRow('Date', dateLabel),
          const SizedBox(height: 8),
          _summaryRow('Time Window', timeLabel),
          const SizedBox(height: 8),
          _summaryRow('Payment', 'Cash on Service'),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Estimate',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                '৳$formattedPrice'
                '${widget.service.priceType == 'hourly' ? '/hr' : ''}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF059669),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final availabilityAsync = ref.watch(
      serviceAvailabilityProvider(widget.service.id),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      appBar: AppBar(
        title: const Text(
          'Book Service',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _buildServiceHeaderCard(),
              const SizedBox(height: 22),

              availabilityAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: Color(0xFF059669)),
                  ),
                ),
                error: (error, stack) => Column(
                  children: [
                    const Text('Could not load service availability.'),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(
                          serviceAvailabilityProvider(widget.service.id),
                        );
                      },
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
                data: _buildDateAndSlotsSection,
              ),

              const SizedBox(height: 26),
              const Text(
                '3. Service Address',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'House, road, area, and floor/apartment details...',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your service address.';
                  }
                  if (value.trim().length < 10) {
                    return 'Please enter a more complete address.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),
              const Text(
                'Additional Instructions (Optional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Landmark, entry instructions, or special request...',
                ),
              ),

              const SizedBox(height: 22),
              _buildSummaryCard(),
              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirm Booking Request',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
