import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../widgets/common/status_badge.dart';

final _adminAttendanceDateProvider = StateProvider<DateTime>((ref) => DateTime.now());
final _adminAttendanceListProvider = StreamProvider.family<List<AttendanceModel>, String>((ref, date) {
  return FirebaseFirestore.instance
      .collection(AppConfig.colAttendance)
      .where('date', isEqualTo: date)
      .snapshots()
      .map((s) {
        final list = s.docs.map(AttendanceModel.fromFirestore).toList();
        list.sort((a, b) => (a.checkInTime ?? DateTime(0)).compareTo(b.checkInTime ?? DateTime(0)));
        return list;
      });
});

class AdminAttendanceScreen extends ConsumerWidget {
  const AdminAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(_adminAttendanceDateProvider);
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final async = ref.watch(_adminAttendanceListProvider(dateStr));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                ref.read(_adminAttendanceDateProvider.notifier).state = picked;
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.primaryLight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(DateFormat('EEEE, MMMM d, yyyy').format(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                async.when(
                  loading: () => const SizedBox(),
                  error: (_, __) => const SizedBox(),
                  data: (list) => Text('${list.length} records',
                      style: const TextStyle(color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (records) => records.isEmpty
                  ? const Center(
                      child: Text('No attendance records for this date.',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: records.length,
                      itemBuilder: (_, i) => _AdminAttendanceTile(record: records[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminAttendanceTile extends StatelessWidget {
  final AttendanceModel record;
  const _AdminAttendanceTile({required this.record});

  String _fmt(DateTime? dt) => dt != null ? DateFormat('hh:mm a').format(dt) : '--:--';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(record.userId,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              StatusBadge(status: record.status),
              if (record.isSuspicious) ...[
                const SizedBox(width: 6),
                const Icon(Icons.warning_amber, color: AppColors.warning, size: 18),
              ],
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _TimeChip(label: 'In', time: _fmt(record.checkInTime), color: AppColors.success),
              const SizedBox(width: 8),
              _TimeChip(label: 'Out', time: _fmt(record.checkOutTime), color: AppColors.error),
              const Spacer(),
              if (record.checkInFaceImageUrl != null)
                GestureDetector(
                  onTap: () => _showFaceImage(context, record.checkInFaceImageUrl!),
                  child: const Icon(Icons.face, color: AppColors.primary),
                ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => context.push('/admin/attendance/correct/${record.id}'),
                child: const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
              ),
            ]),
            if (!record.isApproved) ...[
              const SizedBox(height: 8),
              const Row(children: [
                Icon(Icons.pending_actions, size: 14, color: AppColors.warning),
                SizedBox(width: 4),
                Text('Pending approval', style: TextStyle(color: AppColors.warning, fontSize: 12)),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  void _showFaceImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.network(url),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ]),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final String time;
  final Color color;
  const _TimeChip({required this.label, required this.time, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$label: $time', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }
}
