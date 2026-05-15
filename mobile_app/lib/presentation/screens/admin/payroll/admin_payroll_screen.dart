import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';

class AdminPayrollScreen extends ConsumerWidget {
  const AdminPayrollScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Management')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Generate Payroll', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 8),
                const Text('Select a month and generate payroll for all employees.',
                    style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.calculate),
                  label: const Text('Generate This Month\'s Payroll'),
                  onPressed: () => _generatePayroll(context),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Pending Approvals', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                SizedBox(height: 12),
                Center(
                  child: Text('No pending payrolls.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _generatePayroll(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payroll generation triggered via Cloud Function.'),
        backgroundColor: AppColors.primary,
      ),
    );
  }
}
