import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../providers/app_providers.dart';

final _correctionRecordProvider = FutureProvider.family<AttendanceModel?, String>((ref, id) async {
  final doc = await FirebaseFirestore.instance.collection(AppConfig.colAttendance).doc(id).get();
  if (!doc.exists) return null;
  return AttendanceModel.fromFirestore(doc);
});

class AttendanceCorrectionScreen extends ConsumerStatefulWidget {
  final String attendanceId;
  const AttendanceCorrectionScreen({super.key, required this.attendanceId});

  @override
  ConsumerState<AttendanceCorrectionScreen> createState() => _AttendanceCorrectionScreenState();
}

class _AttendanceCorrectionScreenState extends ConsumerState<AttendanceCorrectionScreen> {
  TimeOfDay? _checkIn;
  TimeOfDay? _checkOut;
  String _status = 'present';
  bool _isApproved = true;
  final _noteController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _initFromRecord(AttendanceModel record) {
    if (_checkIn == null && record.checkInTime != null) {
      _checkIn = TimeOfDay.fromDateTime(record.checkInTime!);
    }
    if (_checkOut == null && record.checkOutTime != null) {
      _checkOut = TimeOfDay.fromDateTime(record.checkOutTime!);
    }
    if (_status == 'present') _status = record.status;
    _isApproved = record.isApproved;
  }

  Future<void> _pickTime(bool isCheckIn) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isCheckIn ? (_checkIn ?? TimeOfDay.now()) : (_checkOut ?? TimeOfDay.now()),
    );
    if (picked != null) {
      setState(() => isCheckIn ? _checkIn = picked : _checkOut = picked);
    }
  }

  Future<void> _save(AttendanceModel record) async {
    if (_noteController.text.trim().isEmpty) {
      setState(() => _error = 'Admin note is required for corrections.');
      return;
    }

    setState(() { _isSaving = true; _error = null; });

    try {
      final adminUser = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (adminUser == null) {
        setState(() { _error = 'Unable to verify admin. Please try again.'; _isSaving = false; });
        return;
      }
      final date = DateTime.parse(record.date);

      DateTime? newCheckIn;
      if (_checkIn != null) {
        newCheckIn = DateTime(date.year, date.month, date.day, _checkIn!.hour, _checkIn!.minute);
      }
      DateTime? newCheckOut;
      if (_checkOut != null) {
        newCheckOut = DateTime(date.year, date.month, date.day, _checkOut!.hour, _checkOut!.minute);
      }

      final workingMinutes = (newCheckIn != null && newCheckOut != null)
          ? newCheckOut.difference(newCheckIn).inMinutes
          : record.workingHoursMinutes;

      // Write audit log
      await FirebaseFirestore.instance.collection(AppConfig.colAuditLogs).add({
        'companyId': record.companyId,
        'performedBy': adminUser.id,
        'action': 'attendance_correction',
        'targetCollection': 'attendance',
        'targetDocId': record.id,
        'previousValue': {
          'checkInTime': record.checkInTime?.toIso8601String(),
          'checkOutTime': record.checkOutTime?.toIso8601String(),
          'status': record.status,
          'isApproved': record.isApproved,
        },
        'newValue': {
          'checkInTime': newCheckIn?.toIso8601String(),
          'checkOutTime': newCheckOut?.toIso8601String(),
          'status': _status,
          'isApproved': _isApproved,
          'adminNote': _noteController.text.trim(),
        },
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update attendance
      await FirebaseFirestore.instance
          .collection(AppConfig.colAttendance)
          .doc(record.id)
          .update({
        if (newCheckIn != null) 'checkInTime': Timestamp.fromDate(newCheckIn),
        if (newCheckOut != null) 'checkOutTime': Timestamp.fromDate(newCheckOut),
        'status': _status,
        'isApproved': _isApproved,
        'workingHoursMinutes': workingMinutes,
        'adminReviewedBy': adminUser.id,
        'adminNote': _noteController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance corrected.'), backgroundColor: AppColors.success),
        );
        context.pop();
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_correctionRecordProvider(widget.attendanceId));

    return Scaffold(
      appBar: AppBar(title: const Text('Correct Attendance')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (record) {
          if (record == null) return const Center(child: Text('Record not found.'));
          _initFromRecord(record);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Date: ${record.date}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Employee: ${record.userId}', style: const TextStyle(color: AppColors.textSecondary)),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Correct Times', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 12),
              _TimePicker(
                label: 'Check-In Time',
                time: _checkIn,
                onTap: () => _pickTime(true),
              ),
              const SizedBox(height: 12),
              _TimePicker(
                label: 'Check-Out Time',
                time: _checkOut,
                onTap: () => _pickTime(false),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'present', child: Text('Present')),
                  DropdownMenuItem(value: 'late', child: Text('Late')),
                  DropdownMenuItem(value: 'absent', child: Text('Absent')),
                  DropdownMenuItem(value: 'half-day', child: Text('Half Day')),
                  DropdownMenuItem(value: 'on-leave', child: Text('On Leave')),
                ],
                onChanged: (v) => setState(() => _status = v!),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Mark as Approved'),
                value: _isApproved,
                onChanged: (v) => setState(() => _isApproved = v),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Admin Note (required)',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.error)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSaving ? null : () => _save(record),
                child: _isSaving
                    ? const SizedBox(height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save Correction'),
              ),
            ]),
          );
        },
      ),
    );
  }
}

class _TimePicker extends StatelessWidget {
  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;
  const _TimePicker({required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12),
          color: AppColors.surface,
        ),
        child: Row(children: [
          const Icon(Icons.access_time, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            Text(
              time != null ? time!.format(context) : 'Tap to select',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ]),
        ]),
      ),
    );
  }
}
