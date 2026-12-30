import 'package:material_ui/material_ui.dart';

/// Shared professional confirmation dialogs with reason chips for
/// booking Cancel, Reject, Confirm, and Complete actions.
class BookingActionDialogs {
  BookingActionDialogs._();

  static const List<String> _cancelReasons = [
    'Schedule changed',
    'Booked by mistake',
    'Found another time',
    'No longer needed',
  ];

  static const List<String> _rejectReasons = [
    'Unavailable at this time',
    'Outside service area',
    'Fully booked for the day',
    'Need more details first',
  ];

  /// Returns a non-null reason string if confirmed, or null if dismissed.
  static Future<String?> showCancelDialog(BuildContext context) {
    return _showReasonDialog(
      context: context,
      title: 'Cancel Booking?',
      subtitle: 'Let the provider know why you are cancelling.',
      reasons: _cancelReasons,
      confirmLabel: 'Yes, Cancel',
      confirmColor: const Color(0xFFDC2626),
      fallbackNote: 'Cancelled by customer',
    );
  }

  /// Returns a non-null reason string if confirmed, or null if dismissed.
  static Future<String?> showRejectDialog(BuildContext context) {
    return _showReasonDialog(
      context: context,
      title: 'Reject Booking?',
      subtitle: 'Share a quick reason with the customer.',
      reasons: _rejectReasons,
      confirmLabel: 'Reject Booking',
      confirmColor: const Color(0xFFDC2626),
      fallbackNote: 'Rejected by provider',
    );
  }

  /// Returns true if confirmed, false/null otherwise.
  static Future<bool> showConfirmDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Booking?'),
        content: const Text(
          'Accept this booking request and notify the customer?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Returns a completion note if confirmed (confirming cash collected),
  /// or null if dismissed.
  static Future<String?> showCompleteDialog(
    BuildContext context, {
    required double amount,
  }) async {
    final noteController = TextEditingController();
    var cashCollected = true;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Complete Booking?'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Confirm that the service has been delivered.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: CheckboxListTile(
                        value: cashCollected,
                        onChanged: (val) {
                          setDialogState(() => cashCollected = val ?? false);
                        },
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: const Color(0xFF059669),
                        title: Text(
                          'Cash collected (৳${amount.toStringAsFixed(0)})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Optional completion note...',
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: cashCollected
                      ? () {
                          final note = noteController.text.trim();
                          Navigator.pop(
                            dialogContext,
                            note.isNotEmpty
                                ? note
                                : 'Service completed & cash payment collected',
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  child: const Text('Mark Completed'),
                ),
              ],
            );
          },
        );
      },
    );

    noteController.dispose();
    return result;
  }

  static Future<String?> _showReasonDialog({
    required BuildContext context,
    required String title,
    required String subtitle,
    required List<String> reasons,
    required String confirmLabel,
    required Color confirmColor,
    required String fallbackNote,
  }) async {
    final noteController = TextEditingController();
    String? selectedReason;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: reasons.map((reason) {
                        final isSelected = selectedReason == reason;
                        return ChoiceChip(
                          label: Text(
                            reason,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: isSelected,
                          onSelected: (_) {
                            setDialogState(() {
                              selectedReason = isSelected ? null : reason;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Additional note (optional)...',
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Back'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor,
                    foregroundColor: Colors.white,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () {
                    final custom = noteController.text.trim();
                    final combined = [
                      if (selectedReason != null) selectedReason!,
                      if (custom.isNotEmpty) custom,
                    ].join(' — ');
                    Navigator.pop(
                      dialogContext,
                      combined.isNotEmpty ? combined : fallbackNote,
                    );
                  },
                  child: Text(confirmLabel),
                ),
              ],
            );
          },
        );
      },
    );

    noteController.dispose();
    return result;
  }
}
