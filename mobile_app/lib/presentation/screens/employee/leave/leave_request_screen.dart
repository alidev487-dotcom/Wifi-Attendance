import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../providers/app_providers.dart';

class LeaveRequestScreen extends ConsumerStatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  ConsumerState<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends ConsumerState<LeaveRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  String _type = 'casual';
  DateTime? _from;
  DateTime? _to;
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _from = picked;
        } else {
          _to = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_from == null || _to == null) {
      setState(() => _error = 'Please select dates.');
      return;
    }
    if (_to!.isBefore(_from!)) {
      setState(() => _error = 'End date must be after start date.');
      return;
    }

    setState(() { _isSubmitting = true; _error = null; });

    try {
      final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (user == null) { setState(() { _isSubmitting = false; _error = 'Not logged in.'; }); return; }
      await FirebaseFirestore.instance.collection(AppConfig.colLeaveRequests).add({
        'userId': user.id,
        'companyId': user.companyId,
        'type': _type,
        'fromDate': DateFormat('yyyy-MM-dd').format(_from!),
        'toDate': DateFormat('yyyy-MM-dd').format(_to!),
        'reason': _reasonController.text.trim(),
        'status': 'pending',
        'reviewedBy': null,
        'reviewedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Leave request submitted!'), backgroundColor: AppColors.success),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _error = 'Failed to submit: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Request')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Leave Type', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _type,
              decoration: const InputDecoration(),
              items: const [
                DropdownMenuItem(value: 'casual', child: Text('Casual Leave')),
                DropdownMenuItem(value: 'sick', child: Text('Sick Leave')),
                DropdownMenuItem(value: 'annual', child: Text('Annual Leave')),
                DropdownMenuItem(value: 'unpaid', child: Text('Unpaid Leave')),
              ],
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 16),
            const Text('From Date', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _DateTile(
              date: _from,
              hint: 'Select start date',
              onTap: () => _pickDate(true),
            ),
            const SizedBox(height: 16),
            const Text('To Date', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _DateTile(
              date: _to,
              hint: 'Select end date',
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _reasonController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Reason', alignLabelWithHint: true),
              validator: (v) => v == null || v.isEmpty ? 'Reason is required' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit Request'),
            ),
          ]),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final DateTime? date;
  final String hint;
  final VoidCallback onTap;
  const _DateTile({required this.date, required this.hint, required this.onTap});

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
          const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Text(
            date != null ? DateFormat('MMM d, yyyy').format(date!) : hint,
            style: TextStyle(color: date != null ? AppColors.textPrimary : AppColors.textHint),
          ),
        ]),
      ),
    );
  }
}
