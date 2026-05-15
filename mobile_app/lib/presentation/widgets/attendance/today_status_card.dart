import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/attendance_model.dart';
import '../common/status_badge.dart';

class TodayStatusCard extends StatelessWidget {
  final AttendanceModel? attendance;
  const TodayStatusCard({super.key, required this.attendance});

  String _fmt(DateTime? dt) => dt != null ? DateFormat('hh:mm a').format(dt) : '—';
  String _sub(DateTime? dt) => dt != null ? 'Recorded' : 'Pending';

  @override
  Widget build(BuildContext context) {
    final att = attendance;

    // Calculate progress (hours worked / 9 hours)
    double progress = 0;
    double hoursWorked = 0;
    if (att?.checkInTime != null) {
      final end = att!.checkOutTime ?? DateTime.now();
      hoursWorked = end.difference(att.checkInTime!).inMinutes / 60.0;
      progress = (hoursWorked / 9.0).clamp(0.0, 1.0);
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1A73E8).withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text("Today's Status",
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.textSecondary)),
          const Spacer(),
          if (att != null) StatusBadge(status: att.status),
          if (att == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Not In',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            ),
        ]),
        const SizedBox(height: 10),

        // 3-column time row
        Row(children: [
          Expanded(child: _TimeBlock(label: 'Check In', value: _fmt(att?.checkInTime), sub: att?.checkInTime != null ? 'On time' : 'Not yet')),
          Container(width: 1, height: 40, color: const Color(0xFFE0E0E0), margin: const EdgeInsets.symmetric(horizontal: 8)),
          Expanded(child: _TimeBlock(label: 'Check Out', value: _fmt(att?.checkOutTime), sub: _sub(att?.checkOutTime))),
          Container(width: 1, height: 40, color: const Color(0xFFE0E0E0), margin: const EdgeInsets.symmetric(horizontal: 8)),
          Expanded(child: _TimeBlock(label: 'Hours', value: '${hoursWorked.toStringAsFixed(1)}h', sub: 'of 9.0h')),
        ]),

        // Progress bar
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE8F0FE),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
          ),
        ),
      ]),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  const _TimeBlock({required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      Text(sub, style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
    ]);
  }
}
