import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mcq_test_app/core/theme/app_icons.dart';
import 'package:mcq_test_app/features/teacher/theme/teacher_arctic_palette.dart';
import 'package:mcq_test_app/features/teacher/widgets/teacher_arctic_components.dart';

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

    final pickedDate = await showTeacherArcticDatePicker(
      context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Select Test Start Date',
    );
    if (pickedDate == null || !context.mounted) return null;

    final defaultTimeDt = (initial != null && initial.isAfter(now))
        ? initial
        : now.add(const Duration(minutes: 10));

    final pickedTime = await showTeacherArcticTimePicker(
      context,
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
      showTeacherToast(
        context,
        'Past date or time cannot be selected. Please choose a future time.',
        isError: true,
      );
      return null;
    }

    return combined;
  }
}

/// Dialog shown when publishing/sending a test with 2 choices:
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

  void _confirmSchedule() {
    if (_scheduledAt == null) return;
    if (!_scheduledAt!.isAfter(DateTime.now())) {
      showTeacherToast(
        context,
        'Selected time has passed. Please choose a future time.',
        isError: true,
      );
      return;
    }
    Navigator.pop(
      context,
      TestSendChoice(isInstant: false, scheduledAt: _scheduledAt),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: TeacherArcticPalette.cardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TeacherArcticPalette.cardBorder),
            boxShadow: TeacherArcticPalette.dialogShadow,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: TeacherArcticPalette.lightCyan,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: TeacherArcticPalette.cardBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.send,
                        color: TeacherArcticPalette.primaryTeal,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Send Test to Students',
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: TeacherArcticPalette.primaryText,
                              fontFamilyFallback:
                                  TeacherArcticPalette.fontFallback,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Choose when students can start this test',
                            style: TextStyle(
                              fontSize: 13,
                              color: TeacherArcticPalette.secondaryText,
                              fontFamilyFallback:
                                  TeacherArcticPalette.fontFallback,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context, null),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: TeacherArcticPalette.secondaryText,
                      ),
                      tooltip: 'Close',
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_scheduledAt != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: TeacherArcticPalette.softSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: TeacherArcticPalette.primaryTeal.withValues(
                          alpha: 0.35,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: TeacherArcticPalette.lightCyan,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            AppIcons.eventAvailable,
                            color: TeacherArcticPalette.primaryTeal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Scheduled Start Time',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: TeacherArcticPalette.secondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                TestScheduleHelper.formatDateTime(
                                  _scheduledAt!,
                                ),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: TeacherArcticPalette.primaryNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _pickSchedule,
                          style: TextButton.styleFrom(
                            foregroundColor: TeacherArcticPalette.primaryTeal,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _confirmSchedule,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TeacherArcticPalette.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(AppIcons.scheduleSend, size: 18),
                    label: const Text(
                      'Confirm Schedule & Send',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Expanded(
                        child: Divider(color: TeacherArcticPalette.cardBorder),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'OR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: TeacherArcticPalette.secondaryText,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: TeacherArcticPalette.cardBorder),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                          backgroundColor: TeacherArcticPalette.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                          foregroundColor: TeacherArcticPalette.primaryNavy,
                          backgroundColor: TeacherArcticPalette.softSurface,
                          side: const BorderSide(
                            color: TeacherArcticPalette.primaryTeal,
                            width: 1.4,
                          ),
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                  style: TextButton.styleFrom(
                    foregroundColor: TeacherArcticPalette.secondaryText,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
