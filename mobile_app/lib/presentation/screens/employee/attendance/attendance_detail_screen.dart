import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../widgets/common/status_badge.dart';

final _attendanceDetailProvider = FutureProvider.family<AttendanceModel?, String>((ref, id) async {
  final doc = await FirebaseFirestore.instance.collection(AppConfig.colAttendance).doc(id).get();
  if (!doc.exists) return null;
  return AttendanceModel.fromFirestore(doc);
});

class AttendanceDetailScreen extends ConsumerWidget {
  final String attendanceId;
  const AttendanceDetailScreen({super.key, required this.attendanceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_attendanceDetailProvider(attendanceId));

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Detail')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (record) {
          if (record == null) return const Center(child: Text('Record not found.'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _InfoCard(record: record),
              const SizedBox(height: 16),
              _TimeCard(record: record),
              const SizedBox(height: 16),
              if (record.checkInFaceImageUrl != null) _FaceImageCard(record: record),
            ],
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final AttendanceModel record;
  const _InfoCard({required this.record});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          Row(children: [
            StatusBadge(status: record.status),
            const Spacer(),
            if (!record.isApproved)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text('Pending Review', style: TextStyle(color: AppColors.warning, fontSize: 12)),
              ),
          ]),
          if (record.isSuspicious) ...[
            const SizedBox(height: 8),
            const Row(children: [
              Icon(Icons.warning_amber, color: AppColors.warning, size: 16),
              SizedBox(width: 4),
              Text('Flagged as suspicious', style: TextStyle(color: AppColors.warning)),
            ]),
          ],
          if (record.adminNote != null) ...[
            const SizedBox(height: 8),
            Text('Admin Note: ${record.adminNote}', style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ]),
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  final AttendanceModel record;
  const _TimeCard({required this.record});

  String _fmt(DateTime? dt) => dt != null ? DateFormat('hh:mm a').format(dt) : '--:--';
  String _fmtDate(String date) => DateFormat('EEEE, MMMM d, yyyy').format(DateTime.parse(date));

  @override
  Widget build(BuildContext context) {
    final hours = record.workingHoursMinutes > 0
        ? '${record.workingHoursMinutes ~/ 60}h ${record.workingHoursMinutes % 60}m'
        : '--';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_fmtDate(record.date), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const Divider(height: 24),
          _Row(label: 'Check In', value: _fmt(record.checkInTime), color: AppColors.success),
          const SizedBox(height: 12),
          _Row(label: 'Check Out', value: _fmt(record.checkOutTime), color: AppColors.error),
          const SizedBox(height: 12),
          _Row(label: 'Working Hours', value: hours, color: AppColors.primary),
          if (record.lateMinutes > 0) ...[
            const SizedBox(height: 12),
            _Row(label: 'Late By', value: '${record.lateMinutes} min', color: AppColors.late),
          ],
          if (record.earlyOutMinutes > 0) ...[
            const SizedBox(height: 12),
            _Row(label: 'Early Out By', value: '${record.earlyOutMinutes} min', color: AppColors.earlyOut),
          ],
          if (record.checkOutMethod == 'auto') ...[
            const SizedBox(height: 12),
            const Row(children: [
              Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
              SizedBox(width: 4),
              Text('Auto checkout (left office)', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Row({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
    ],
  );
}

class _FaceImageCard extends StatelessWidget {
  final AttendanceModel record;
  const _FaceImageCard({required this.record});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Face Verification Images', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              if (record.checkInFaceImageUrl != null)
                Expanded(child: Column(children: [
                  const Text('Check-In', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(record.checkInFaceImageUrl!, height: 120, fit: BoxFit.cover),
                  ),
                ])),
              if (record.checkOutFaceImageUrl != null) ...[
                const SizedBox(width: 12),
                Expanded(child: Column(children: [
                  const Text('Check-Out', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(record.checkOutFaceImageUrl!, height: 120, fit: BoxFit.cover),
                  ),
                ])),
              ],
            ],
          ),
        ]),
      ),
    );
  }
}
