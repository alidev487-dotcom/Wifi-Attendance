import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/attendance_model.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  bool _isLoading = false;
  List<AttendanceModel> _records = [];

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range != null) {
      setState(() { _from = range.start; _to = range.end; });
    }
  }

  Future<void> _fetchReports() async {
    setState(() => _isLoading = true);
    try {
      final fromStr = DateFormat('yyyy-MM-dd').format(_from);
      final toStr = DateFormat('yyyy-MM-dd').format(_to);
      final snap = await FirebaseFirestore.instance
          .collection(AppConfig.colAttendance)
          .where('date', isGreaterThanOrEqualTo: fromStr)
          .where('date', isLessThanOrEqualTo: toStr)
          .get();
      setState(() => _records = snap.docs.map(AttendanceModel.fromFirestore).toList());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, int> get _summary {
    final present = _records.where((r) => r.status == 'present').length;
    final late = _records.where((r) => r.status == 'late').length;
    final absent = _records.where((r) => r.status == 'absent').length;
    final onLeave = _records.where((r) => r.status == 'on-leave').length;
    return {'present': present, 'late': late, 'absent': absent, 'onLeave': onLeave};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    const Text('Date Range', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      '${DateFormat('MMM d').format(_from)} - ${DateFormat('MMM d, yyyy').format(_to)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ]),
                  OutlinedButton(
                    onPressed: _pickDateRange,
                    child: const Text('Change'),
                  ),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _fetchReports,
                    child: _isLoading
                        ? const SizedBox(height: 20, width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Generate Report'),
                  ),
                ),
              ]),
            ),
          ),
          if (_records.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Summary', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 16),
                  Row(children: [
                    _StatBox(label: 'Present', value: _summary['present']!, color: AppColors.success),
                    const SizedBox(width: 8),
                    _StatBox(label: 'Late', value: _summary['late']!, color: AppColors.warning),
                    const SizedBox(width: 8),
                    _StatBox(label: 'Absent', value: _summary['absent']!, color: AppColors.error),
                    const SizedBox(width: 8),
                    _StatBox(label: 'Leave', value: _summary['onLeave']!, color: AppColors.onLeave),
                  ]),
                  const SizedBox(height: 12),
                  Text('Total records: ${_records.length}',
                      style: const TextStyle(color: AppColors.textSecondary)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Records', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.download, size: 16),
                      label: const Text('Export'),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Export feature coming soon.')),
                        );
                      },
                    ),
                  ]),
                  const Divider(),
                  ...List.generate(
                    _records.length > 50 ? 50 : _records.length,
                    (i) {
                      final r = _records[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(child: Text(r.date, style: const TextStyle(fontSize: 13))),
                          Expanded(child: Text(r.status, style: const TextStyle(fontSize: 13))),
                        ]),
                      );
                    },
                  ),
                  if (_records.length > 50)
                    Text('+ ${_records.length - 50} more records. Export for full data.',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Text(value.toString(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20)),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ]),
      ),
    );
  }
}
