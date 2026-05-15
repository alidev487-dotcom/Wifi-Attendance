import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../data/models/payroll_model.dart';
import '../../../providers/app_providers.dart';

final _payrollListProvider = StreamProvider<List<PayrollModel>>((ref) {
  final user = ref.watch(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection(AppConfig.colPayroll)
      .where('userId', isEqualTo: user.id)
      .snapshots()
      .map((s) {
        final list = s.docs.map(PayrollModel.fromFirestore).toList();
        list.sort((a, b) => b.month.compareTo(a.month)); // client-side sort, no index needed
        return list.take(12).toList();
      });
});

class PayrollSummaryScreen extends ConsumerWidget {
  const PayrollSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_payrollListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          // ── Gradient header ──
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1557B0), Color(0xFF1A73E8)],
              ),
            ),
            child: const SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Payroll',
                        style: TextStyle(fontSize: 13, color: Colors.white70)),
                    Text('My Salary',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),

          // ── Content ──
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (payrolls) => payrolls.isEmpty
                  ? const Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.account_balance_wallet_outlined,
                            size: 64, color: Color(0xFF9AA0A6)),
                        SizedBox(height: 16),
                        Text('No payroll records yet.',
                            style: TextStyle(color: Color(0xFF9AA0A6))),
                      ]),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                      itemCount: payrolls.length,
                      itemBuilder: (_, i) => _PayrollTile(payroll: payrolls[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayrollTile extends StatelessWidget {
  final PayrollModel payroll;
  const _PayrollTile({required this.payroll});

  Color get statusColor {
    switch (payroll.status) {
      case 'paid': return const Color(0xFF34A853);
      case 'approved': return const Color(0xFF1A73E8);
      default: return const Color(0xFFFBBC04);
    }
  }

  @override
  Widget build(BuildContext context) {
    final month = DateFormat('MMMM yyyy').format(
      DateTime.parse('${payroll.month}-01'),
    );
    final currency = NumberFormat.currency(symbol: '\$', decimalDigits: 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
      ),
      child: InkWell(
        onTap: () => context.push('/payroll-detail/${payroll.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(month,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 2),
                  const Text('Net Salary',
                      style: TextStyle(fontSize: 11, color: Color(0xFF9AA0A6))),
                ]),
              ),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (payroll.status == 'paid')
                    const Icon(Icons.check_circle_rounded,
                        size: 12, color: Color(0xFF34A853)),
                  const SizedBox(width: 4),
                  Text(
                    payroll.status.toUpperCase(),
                    style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w600, color: statusColor),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 10),
            Text(
              currency.format(payroll.netSalary),
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 10),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(
                value: 1.0,
                minHeight: 4,
                backgroundColor: Color(0xFFE8F0FE),
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
              ),
            ),
            const SizedBox(height: 8),
            // Stats
            Row(children: [
              _PayStat(label: 'Present', value: '${payroll.presentDays}d',
                  color: const Color(0xFF34A853)),
              const SizedBox(width: 16),
              _PayStat(label: 'Absent', value: '${payroll.absentDays}d',
                  color: const Color(0xFFEA4335)),
              const SizedBox(width: 16),
              _PayStat(label: 'Gross', value: currency.format(payroll.grossSalary),
                  color: const Color(0xFF1A73E8)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PayStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PayStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
      Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF9AA0A6))),
    ]);
  }
}
