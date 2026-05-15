import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../providers/app_providers.dart';

class CompanySettingsScreen extends ConsumerStatefulWidget {
  const CompanySettingsScreen({super.key});

  @override
  ConsumerState<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends ConsumerState<CompanySettingsScreen> {
  final _startHourCtrl = TextEditingController(text: '9');
  final _startMinCtrl = TextEditingController(text: '0');
  final _endHourCtrl = TextEditingController(text: '18');
  final _endMinCtrl = TextEditingController(text: '0');
  final _lateGraceCtrl = TextEditingController(text: '15');
  final _autoCheckoutCtrl = TextEditingController(text: '10');
  final _geofenceCtrl = TextEditingController(text: '100');
  bool _isSaving = false;

  @override
  void dispose() {
    _startHourCtrl.dispose(); _startMinCtrl.dispose();
    _endHourCtrl.dispose(); _endMinCtrl.dispose();
    _lateGraceCtrl.dispose(); _autoCheckoutCtrl.dispose();
    _geofenceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (user == null) { setState(() => _isSaving = false); return; }
      await FirebaseFirestore.instance
          .collection(AppConfig.colCompanies)
          .doc(user.companyId)
          .update({
        'workStartHour': int.tryParse(_startHourCtrl.text) ?? 9,
        'workStartMinute': int.tryParse(_startMinCtrl.text) ?? 0,
        'workEndHour': int.tryParse(_endHourCtrl.text) ?? 18,
        'workEndMinute': int.tryParse(_endMinCtrl.text) ?? 0,
        'lateGracePeriodMinutes': int.tryParse(_lateGraceCtrl.text) ?? 15,
        'autoCheckoutGracePeriodMinutes': int.tryParse(_autoCheckoutCtrl.text) ?? 10,
        'geofenceRadiusMeters': double.tryParse(_geofenceCtrl.text) ?? 100.0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved.'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Company Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(title: 'Work Hours', children: [
            Row(children: [
              Expanded(child: TextFormField(
                controller: _startHourCtrl,
                decoration: const InputDecoration(labelText: 'Start Hour'),
                keyboardType: TextInputType.number,
              )),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(
                controller: _startMinCtrl,
                decoration: const InputDecoration(labelText: 'Start Min'),
                keyboardType: TextInputType.number,
              )),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextFormField(
                controller: _endHourCtrl,
                decoration: const InputDecoration(labelText: 'End Hour'),
                keyboardType: TextInputType.number,
              )),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(
                controller: _endMinCtrl,
                decoration: const InputDecoration(labelText: 'End Min'),
                keyboardType: TextInputType.number,
              )),
            ]),
          ]),
          const SizedBox(height: 16),
          _Section(title: 'Attendance Rules', children: [
            TextFormField(
              controller: _lateGraceCtrl,
              decoration: const InputDecoration(
                labelText: 'Late Grace Period (minutes)',
                suffixText: 'min',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _autoCheckoutCtrl,
              decoration: const InputDecoration(
                labelText: 'Auto Check-Out Grace Period (minutes)',
                suffixText: 'min',
              ),
              keyboardType: TextInputType.number,
            ),
          ]),
          const SizedBox(height: 16),
          _Section(title: 'Geofence', children: [
            TextFormField(
              controller: _geofenceCtrl,
              decoration: const InputDecoration(
                labelText: 'Office Geofence Radius (meters)',
                suffixText: 'm',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            const Text(
              'Employees must be within this radius from the office location to check in.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ]),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save Settings'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 16),
          ...children,
        ]),
      ),
    );
  }
}
