import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/payroll_model.dart';

final _payrollDetailProvider = FutureProvider.family<PayrollModel?, String>((ref, id) async {
  final doc = await FirebaseFirestore.instance.collection(AppConfig.colPayroll).doc(id).get();
  if (!doc.exists) return null;
  return PayrollModel.fromFirestore(doc);
});

class PayrollDetailScreen extends ConsumerWidget {
  final String payrollId;
  const PayrollDetailScreen({super.key, required this.payrollId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_payrollDetailProvider(payrollId));
    final currency = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return Scaffold(
      appBar: AppBar(title: const Text('Payroll Detail')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) {
          if (p == null) return const Center(child: Text('Not found.'));
          final month = DateFormat('MMMM yyyy').format(DateTime.parse('${p.month}-01'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: AppColors.primary,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    Text(month, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(currency.format(p.netSalary),
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Net Salary', style: TextStyle(color: Colors.white70)),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              _Section(title: 'Earnings', children: [
                _Row('Basic Salary', currency.format(p.basicSalary), AppColors.textPrimary),
                ...p.allowances.entries.map((e) =>
                    _Row('${e.key} Allowance', currency.format(e.value), AppColors.textPrimary)),
                if (p.overtimeAmount > 0)
                  _Row('Overtime (${p.overtimeHours.toStringAsFixed(1)}h)', currency.format(p.overtimeAmount), AppColors.success),
                _Row('Gross Salary', currency.format(p.grossSalary), AppColors.primary, isBold: true),
              ]),
              const SizedBox(height: 16),
              _Section(title: 'Deductions', children: [
                if (p.absentDeductionAmount > 0)
                  _Row('Absent (${p.absentDays}d)', '- ${currency.format(p.absentDeductionAmount)}', AppColors.error),
                if (p.lateDeductionAmount > 0)
                  _Row('Late (${p.lateDays}d)', '- ${currency.format(p.lateDeductionAmount)}', AppColors.error),
                if (p.earlyOutDeductionAmount > 0)
                  _Row('Early Out (${p.earlyOutDays}d)', '- ${currency.format(p.earlyOutDeductionAmount)}', AppColors.error),
                if (p.otherDeductions > 0)
                  _Row('Other Deductions', '- ${currency.format(p.otherDeductions)}', AppColors.error),
                _Row('Total Deductions', '- ${currency.format(p.totalDeductions)}', AppColors.error, isBold: true),
              ]),
              const SizedBox(height: 16),
              _Section(title: 'Attendance', children: [
                _Row('Working Days', '${p.totalWorkingDays}', AppColors.textPrimary),
                _Row('Present Days', '${p.presentDays}', AppColors.success),
                _Row('Absent Days', '${p.absentDays}', AppColors.error),
                _Row('Late Days', '${p.lateDays}', AppColors.late),
                _Row('Early Out Days', '${p.earlyOutDays}', AppColors.earlyOut),
                _Row('Approved Leaves', '${p.approvedLeaveDays}', AppColors.onLeave),
              ]),
            ],
          );
        },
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
          const Divider(height: 20),
          ...children,
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isBold;
  const _Row(this.label, this.value, this.color, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
          )),
          Text(value, style: TextStyle(color: color, fontWeight: isBold ? FontWeight.bold : FontWeight.w500)),
        ],
      ),
    );
  }
}
