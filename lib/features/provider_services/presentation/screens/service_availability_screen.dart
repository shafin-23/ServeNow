
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/data/models/service_model.dart';
import '../../../availability/data/models/availability_model.dart';
import '../../../availability/data/models/service_availability_model.dart';
import '../../../availability/presentation/providers/availability_provider.dart';
import '../../../availability/presentation/providers/service_availability_provider.dart';
import '../../../availability/presentation/providers/service_availability_controller.dart';

class ServiceAvailabilityScreen extends ConsumerWidget {
  final ServiceModel service;

  const ServiceAvailabilityScreen({
    super.key,
    required this.service,
  });

  static const List<String> _days = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  String _formatTime(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;

    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');

    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  String _toDatabaseTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:00';
  }

  int _minutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  Future<void> _showSlotDialog(
      BuildContext context,
      WidgetRef ref,
      List<ServiceAvailabilityModel> existingSlots, {
        ServiceAvailabilityModel? existingSlot,
      }) async {
    final isEditing = existingSlot != null;

    List<AvailabilityModel> generalSlots;

    try {
      generalSlots = await ref.read(myAvailabilityProvider.future);

      generalSlots = generalSlots
          .where((slot) => slot.isActive)
          .toList();
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load general availability: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!context.mounted) return;

    final selectedDays = <int>{
      if (isEditing) existingSlot.dayOfWeek,
    };

    TimeOfDay startTime = isEditing
        ? _parseTime(existingSlot.startTime)
        : const TimeOfDay(hour: 9, minute: 0);

    TimeOfDay endTime = isEditing
        ? _parseTime(existingSlot.endTime)
        : const TimeOfDay(hour: 17, minute: 0);

    bool isSaving = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final sortedSelectedDays = selectedDays.toList()..sort();

            void showDialogError(String message) {
              setDialogState(() {
                dialogError = message;
              });
            }

            Future<void> pickStartTime() async {
              final picked = await showTimePicker(
                context: context,
                initialTime: startTime,
              );

              if (picked != null) {
                setDialogState(() {
                  startTime = picked;
                  dialogError = null;
                });
              }
            }

            Future<void> pickEndTime() async {
              final picked = await showTimePicker(
                context: context,
                initialTime: endTime,
              );

              if (picked != null) {
                setDialogState(() {
                  endTime = picked;
                  dialogError = null;
                });
              }
            }

            Future<void> saveSlot() async {
              if (selectedDays.isEmpty) {
                showDialogError(
                  'Please select at least one day.',
                );
                return;
              }

              if (_minutes(endTime) <= _minutes(startTime)) {
                showDialogError(
                  'End time must be after start time.',
                );
                return;
              }

              // Validate against provider general working hours.
              for (final day in selectedDays) {
                final allowedSlots = generalSlots
                    .where((slot) => slot.dayOfWeek == day)
                    .toList();

                if (allowedSlots.isEmpty) {
                  showDialogError(
                    'No general working hours configured for '
                        '${_days[day]}.',
                  );
                  return;
                }

                final isWithinGeneralHours = allowedSlots.any((slot) {
                  final generalStart = _parseTime(slot.startTime);
                  final generalEnd = _parseTime(slot.endTime);

                  return _minutes(startTime) >= _minutes(generalStart) &&
                      _minutes(endTime) <= _minutes(generalEnd);
                });

                if (!isWithinGeneralHours) {
                  showDialogError(
                    'Selected time must be within your '
                        '${_days[day]} general working hours.',
                  );
                  return;
                }
              }

              // Validate overlapping slots for this service.
              for (final day in selectedDays) {
                for (final slot in existingSlots) {
                  if (slot.dayOfWeek != day) continue;

                  if (isEditing && slot.id == existingSlot.id) {
                    continue;
                  }

                  final existingStart = _parseTime(slot.startTime);
                  final existingEnd = _parseTime(slot.endTime);

                  final overlaps =
                      _minutes(startTime) < _minutes(existingEnd) &&
                          _minutes(endTime) > _minutes(existingStart);

                  if (overlaps) {
                    showDialogError(
                      'This time overlaps with an existing '
                          '${_days[day]} slot.',
                    );
                    return;
                  }
                }
              }

              setDialogState(() {
                isSaving = true;
                dialogError = null;
              });

              try {
                final controller = ref.read(
                  serviceAvailabilityControllerProvider.notifier,
                );

                if (isEditing) {
                  await controller.updateAvailability(
                    serviceId: service.id,
                    id: existingSlot.id,
                    dayOfWeek: existingSlot.dayOfWeek,
                    startTime: _toDatabaseTime(startTime),
                    endTime: _toDatabaseTime(endTime),
                  );

                  final result = ref.read(
                    serviceAvailabilityControllerProvider,
                  );

                  if (result.hasError) {
                    throw result.error!;
                  }
                } else {
                  for (final day in sortedSelectedDays) {
                    await controller.addAvailability(
                      serviceId: service.id,
                      dayOfWeek: day,
                      startTime: _toDatabaseTime(startTime),
                      endTime: _toDatabaseTime(endTime),
                    );

                    final result = ref.read(
                      serviceAvailabilityControllerProvider,
                    );

                    if (result.hasError) {
                      throw result.error!;
                    }
                  }
                }

                if (!context.mounted) return;

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isEditing
                          ? 'Availability updated successfully!'
                          : 'Availability added successfully!',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;

                setDialogState(() {
                  isSaving = false;
                  dialogError = 'Failed to save availability: $e';
                });
              }
            }

            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Availability' : 'Add Availability',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select Days',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (isEditing)
                      Chip(
                        label: Text(_days[existingSlot.dayOfWeek]),
                        avatar: const Icon(
                          Icons.calendar_today,
                          size: 16,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: List.generate(7, (index) {
                          return FilterChip(
                            label: Text(_days[index].substring(0, 3)),
                            selected: selectedDays.contains(index),
                            onSelected: isSaving
                                ? null
                                : (selected) {
                              setDialogState(() {
                                if (selected) {
                                  selectedDays.add(index);
                                } else {
                                  selectedDays.remove(index);
                                }

                                dialogError = null;
                              });
                            },
                          );
                        }),
                      ),

                    const SizedBox(height: 20),

                    // General working hours reference.
                    const Text(
                      'Your General Working Hours',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (selectedDays.isEmpty)
                      Text(
                        'Select a day to view your working hours.',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      )
                    else
                      ...sortedSelectedDays.map((day) {
                        final daySlots = generalSlots
                            .where((slot) => slot.dayOfWeek == day)
                            .toList()
                          ..sort(
                                (a, b) => a.startTime.compareTo(b.startTime),
                          );

                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFBBF7D0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _days[day],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF166534),
                                ),
                              ),
                              const SizedBox(height: 5),
                              if (daySlots.isEmpty)
                                const Text(
                                  'No general working hours configured',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red,
                                  ),
                                )
                              else
                                ...daySlots.map(
                                      (slot) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 3,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time,
                                          size: 14,
                                          color: Color(0xFF16A34A),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${_formatTime(slot.startTime)} - '
                                              '${_formatTime(slot.endTime)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),

                    const SizedBox(height: 16),

                    const Text(
                      'Start Time',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: isSaving ? null : pickStartTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(startTime.format(context)),
                    ),

                    const SizedBox(height: 14),

                    const Text(
                      'End Time',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: isSaving ? null : pickEndTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(endTime.format(context)),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Service duration: ${service.durationMinutes} minutes',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Service hours must stay within general working hours.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    // Inline validation / backend error.
                    if (dialogError != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFECACA),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFDC2626),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dialogError!,
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : saveSlot,
                  child: isSaving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _toggleSlot(
      BuildContext context,
      WidgetRef ref,
      ServiceAvailabilityModel slot,
      bool isActive,
      ) async {
    try {
      await ref
          .read(serviceAvailabilityControllerProvider.notifier)
          .toggleAvailability(
        serviceId: service.id,
        id: slot.id,
        isActive: isActive,
      );

      final result = ref.read(
        serviceAvailabilityControllerProvider,
      );

      if (result.hasError) {
        throw result.error!;
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive ? 'Slot activated!' : 'Slot deactivated!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update slot: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteSlot(
      BuildContext context,
      WidgetRef ref,
      ServiceAvailabilityModel slot,
      ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Availability?'),
          content: const Text(
            'Are you sure you want to delete this time slot?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    try {
      await ref
          .read(serviceAvailabilityControllerProvider.notifier)
          .deleteAvailability(
        serviceId: service.id,
        id: slot.id,
      );

      final result = ref.read(
        serviceAvailabilityControllerProvider,
      );

      if (result.hasError) {
        throw result.error!;
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Availability deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete availability: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availabilityAsync = ref.watch(
      serviceAvailabilityProvider(service.id),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Availability'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          availabilityAsync.whenData((slots) {
            _showSlotDialog(
              context,
              ref,
              slots,
            );
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Slot'),
      ),
      body: availabilityAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unable to load service availability.'),
              TextButton(
                onPressed: () {
                  ref.invalidate(
                    serviceAvailabilityProvider(service.id),
                  );
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (slots) {
          if (slots.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(
                  serviceAvailabilityProvider(service.id),
                );

                await ref.read(
                  serviceAvailabilityProvider(service.id).future,
                );
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 100),
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 65,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'No availability added yet.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Add days and time slots for ${service.title}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final groupedSlots = <int, List<ServiceAvailabilityModel>>{};

          for (final slot in slots) {
            groupedSlots.putIfAbsent(
              slot.dayOfWeek,
                  () => [],
            ).add(slot);
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(
                serviceAvailabilityProvider(service.id),
              );

              await ref.read(
                serviceAvailabilityProvider(service.id).future,
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Duration: ${service.durationMinutes} minutes',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'These hours apply only to this service.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                for (int day = 0; day < 7; day++)
                  if (groupedSlots.containsKey(day)) ...[
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 10,
                        bottom: 8,
                      ),
                      child: Text(
                        _days[day],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ...groupedSlots[day]!.map((slot) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.access_time,
                                  color: Color(0xFF059669),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_formatTime(slot.startTime)} - '
                                          '${_formatTime(slot.endTime)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      slot.isActive ? 'Active' : 'Inactive',
                                      style: TextStyle(
                                        color: slot.isActive
                                            ? Colors.green
                                            : Colors.red,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                value: slot.isActive,
                                activeThumbColor:
                                const Color(0xFF059669),
                                onChanged: (value) {
                                  _toggleSlot(
                                    context,
                                    ref,
                                    slot,
                                    value,
                                  );
                                },
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showSlotDialog(
                                      context,
                                      ref,
                                      slots,
                                      existingSlot: slot,
                                    );
                                  } else if (value == 'delete') {
                                    _deleteSlot(
                                      context,
                                      ref,
                                      slot,
                                    );
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        SizedBox(width: 8),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: Colors.red,
                                        ),
                                        SizedBox(width: 8),
                                        Text('Delete'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
