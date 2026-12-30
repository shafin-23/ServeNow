import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/availability_model.dart';
import '../providers/availability_provider.dart';
import '../providers/availability_controller.dart';

class ProviderAvailabilityScreen extends ConsumerWidget {
  const ProviderAvailabilityScreen({super.key});

  static const List<String> _days = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  String _formatTime(BuildContext context, String time) {
    final parts = time.split(':');

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    return TimeOfDay(hour: hour, minute: minute).format(context);
  }

  Future<void> _showAvailabilityDialog(
      BuildContext context,
      WidgetRef ref, {
        AvailabilityModel? availability,
      }) async {
    Set<int> selectedDays = {
      availability?.dayOfWeek ?? 1,
    };

    TimeOfDay startTime = _parseTime(
      availability?.startTime ?? '09:00:00',
    );

    TimeOfDay endTime = _parseTime(
      availability?.endTime ?? '17:00:00',
    );

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                availability == null
                    ? 'Add Availability'
                    : 'Edit Availability',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select Working Days',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (availability == null)
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: List.generate(
                          _days.length,
                              (index) {
                            final isSelected =
                            selectedDays.contains(index);

                            return FilterChip(
                              label: Text(_days[index]),
                              selected: isSelected,
                              onSelected: (selected) {
                                setDialogState(() {
                                  if (selected) {
                                    selectedDays.add(index);
                                  } else {
                                    selectedDays.remove(index);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      )
                    else
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Day of Week',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(_days[availability.dayOfWeek]),
                      ),

                    if (availability == null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${selectedDays.length} day(s) selected',
                        style: const TextStyle(
                          color: Color(0xFF059669),
                          fontSize: 13,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start Time'),
                      subtitle: Text(startTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: startTime,
                        );

                        if (picked != null) {
                          setDialogState(() {
                            startTime = picked;
                          });
                        }
                      },
                    ),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End Time'),
                      subtitle: Text(endTime.format(context)),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: endTime,
                        );

                        if (picked != null) {
                          setDialogState(() {
                            endTime = picked;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedDays.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please select at least one day.',
                          ),
                        ),
                      );
                      return;
                    }

                    final startMinutes =
                        startTime.hour * 60 + startTime.minute;

                    final endMinutes =
                        endTime.hour * 60 + endTime.minute;

                    if (endMinutes <= startMinutes) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'End time must be after start time.',
                          ),
                        ),
                      );
                      return;
                    }

                    final controller = ref.read(
                      availabilityControllerProvider.notifier,
                    );

                    if (availability != null) {
                      await controller.updateAvailability(
                        id: availability.id,
                        dayOfWeek: availability.dayOfWeek,
                        startTime: _toDatabaseTime(startTime),
                        endTime: _toDatabaseTime(endTime),
                        isActive: availability.isActive,
                      );
                    } else {
                      final existingSlots =
                      ref.read(myAvailabilityProvider).maybeWhen(
                        data: (slots) => slots,
                        orElse: () => <AvailabilityModel>[],
                      );

                      final sortedDays = selectedDays.toList()..sort();

                      var addedCount = 0;
                      var skippedCount = 0;
                      var failed = false;

                      for (final day in sortedDays) {
                        final alreadyExists = existingSlots.any(
                              (slot) =>
                          slot.dayOfWeek == day &&
                              slot.startTime.substring(0, 5) ==
                                  _toDatabaseTime(startTime)
                                      .substring(0, 5),
                        );

                        if (alreadyExists) {
                          skippedCount++;
                          continue;
                        }

                        await controller.addAvailability(
                          dayOfWeek: day,
                          startTime: _toDatabaseTime(startTime),
                          endTime: _toDatabaseTime(endTime),
                        );

                        if (ref
                            .read(availabilityControllerProvider)
                            .hasError) {
                          failed = true;
                          break;
                        }

                        addedCount++;
                      }

                      if (!context.mounted) return;

                      if (failed) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Some availability slots could not be saved.',
                            ),
                          ),
                        );
                        return;
                      }

                      if (addedCount == 0 && skippedCount > 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Selected availability slots already exist.',
                            ),
                          ),
                        );
                        return;
                      }

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '$addedCount slot(s) added.'
                                '${skippedCount > 0 ? ' $skippedCount duplicate(s) skipped.' : ''}',
                          ),
                        ),
                      );
                      return;
                    }

                    if (!context.mounted) return;

                    final hasError = ref
                        .read(availabilityControllerProvider)
                        .hasError;

                    if (hasError) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Failed to save availability.',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Availability saved successfully.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');

    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  String _toDatabaseTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute:00';
  }

  Future<void> _deleteAvailability(
      BuildContext context,
      WidgetRef ref,
      AvailabilityModel availability,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Availability'),
        content: const Text(
          'Are you sure you want to delete this time slot?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref
        .read(availabilityControllerProvider.notifier)
        .deleteAvailability(availability.id);

    if (!context.mounted) return;

    final hasError = ref
        .read(availabilityControllerProvider)
        .hasError;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hasError
              ? 'Failed to delete availability.'
              : 'Availability deleted successfully.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availabilityAsync = ref.watch(myAvailabilityProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Availability'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAvailabilityDialog(context, ref),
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
              const Text('Failed to load availability.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(myAvailabilityProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (availabilityList) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myAvailabilityProvider);
              await ref.read(myAvailabilityProvider.future);
            },
            child: availabilityList.isEmpty
                ? ListView(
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
                    'No availability added yet.',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
                SizedBox(height: 8),
                Center(
                  child: Text(
                    'Tap Add Slot to set your working hours.',
                  ),
                ),
              ],
            )
                : ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                16,
                16,
                100,
              ),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const Text(
                  'Manage your weekly working hours',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(7, (dayIndex) {
                  final daySlots = availabilityList
                      .where(
                        (item) => item.dayOfWeek == dayIndex,
                  )
                      .toList();

                  if (daySlots.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            _days[dayIndex],
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          ...daySlots.map(
                                (slot) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.access_time,
                                color: slot.isActive
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              title: Text(
                                '${_formatTime(context, slot.startTime)} - '
                                    '${_formatTime(context, slot.endTime)}',
                              ),
                              subtitle: Text(
                                slot.isActive
                                    ? 'Active'
                                    : 'Inactive',
                                style: TextStyle(
                                  color: slot.isActive
                                      ? Colors.green
                                      : Colors.grey,
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    await _showAvailabilityDialog(
                                      context,
                                      ref,
                                      availability: slot,
                                    );
                                  } else if (value == 'toggle') {
                                    await ref
                                        .read(
                                      availabilityControllerProvider
                                          .notifier,
                                    )
                                        .toggleAvailability(
                                      id: slot.id,
                                      isActive: !slot.isActive,
                                    );
                                  } else if (value == 'delete') {
                                    await _deleteAvailability(
                                      context,
                                      ref,
                                      slot,
                                    );
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem(
                                    value: 'toggle',
                                    child: Text(
                                      slot.isActive
                                          ? 'Deactivate'
                                          : 'Activate',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
