import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/constants/app_colors.dart';
import 'package:mcq_test_app/core/theme/app_text_styles.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';

class TestSendChoice {
  final bool isInstant;
  final DateTime? scheduledAt;

  const TestSendChoice({required this.isInstant, this.scheduledAt});
}

class TestScheduleHelper {
  static String formatDateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
  }

  /// Opens Date & Time pickers that strictly disallow past dates and past times.
  static Future<DateTime?> pickFutureDateTime(
    BuildContext context, {
    DateTime? initial,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialDate = (initial != null && initial.isAfter(now))
        ? DateTime(initial.year, initial.month, initial.day)
        : today;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Select Test Start Date',
    );
    if (pickedDate == null || !context.mounted) return null;

    final defaultTimeDt = (initial != null && initial.isAfter(now))
        ? initial
        : now.add(const Duration(minutes: 10));

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(defaultTimeDt),
      helpText: 'Select Test Start Time',
    );
    if (pickedTime == null || !context.mounted) return null;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!combined.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Past date or time cannot be selected. Please choose a future time.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return null;
    }

    return combined;
  }
}

/// Dialog shown when clicking "Send to Class Chat" with 2 choices:
/// Instant or Schedule (with future-only date & time picker).
class TestSendModeDialog extends StatefulWidget {
  final DateTime? initialSchedule;

  const TestSendModeDialog({super.key, this.initialSchedule});

  static Future<TestSendChoice?> show(
    BuildContext context, {
    DateTime? initialSchedule,
  }) {
    return showDialog<TestSendChoice>(
      context: context,
      builder: (_) => TestSendModeDialog(initialSchedule: initialSchedule),
    );
  }

  @override
  State<TestSendModeDialog> createState() => _TestSendModeDialogState();
}

class _TestSendModeDialogState extends State<TestSendModeDialog> {
  DateTime? _scheduledAt;

  @override
  void initState() {
    super.initState();
    if (widget.initialSchedule != null &&
        widget.initialSchedule!.isAfter(DateTime.now())) {
      _scheduledAt = widget.initialSchedule;
    }
  }

  Future<void> _pickSchedule() async {
    final picked = await TestScheduleHelper.pickFutureDateTime(
      context,
      initial: _scheduledAt,
    );
    if (picked != null && mounted) {
      setState(() => _scheduledAt = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AppIcons.send,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Send Test to Students',
                        style: AppTextStyles.sectionTitle,
                      ),
                      Text(
                        'Choose when students can start this test',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_scheduledAt != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.secondary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.eventAvailable,
                      color: AppColors.secondary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Scheduled Start Time',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            TestScheduleHelper.formatDateTime(_scheduledAt!),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _pickSchedule,
                      child: const Text('Change'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  if (!_scheduledAt!.isAfter(DateTime.now())) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Selected time has passed. Please choose a future time.',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    TestSendChoice(isInstant: false, scheduledAt: _scheduledAt),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(AppIcons.scheduleSend, size: 18),
                label: const Text(
                  'Confirm Schedule & Send',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(
                      context,
                      const TestSendChoice(isInstant: true),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(AppIcons.flashOn, size: 18),
                    label: const Text(
                      'Instant',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickSchedule,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.secondary,
                      side: const BorderSide(
                        color: AppColors.secondary,
                        width: 1.5,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(AppIcons.schedule, size: 18),
                    label: Text(
                      _scheduledAt == null ? 'Schedule' : 'Reschedule',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
