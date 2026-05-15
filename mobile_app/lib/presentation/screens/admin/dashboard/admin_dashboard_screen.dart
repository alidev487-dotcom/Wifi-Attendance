import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../providers/app_providers.dart';

class _KpiData {
  final int presentToday;
  final int absentToday;
  final int lateToday;
  final int pendingLeaves;
  const _KpiData({
    required this.presentToday,
    required this.absentToday,
    required this.lateToday,
    required this.pendingLeaves,
  });
}

final _adminKpiProvider = FutureProvider<_KpiData>((ref) async {
  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final attSnap = await FirebaseFirestore.instance
      .collection(AppConfig.colAttendance)
      .where('date', isEqualTo: today)
      .get();

  int present = 0, late = 0, absent = 0;
  for (final doc in attSnap.docs) {
    final status = (doc.data()['status'] ?? '') as String;
    if (status == 'present') present++;
    if (status == 'late') { present++; late++; }
    if (status == 'absent') absent++;
  }

  final leaveSnap = await FirebaseFirestore.instance
      .collection(AppConfig.colLeaveRequests)
      .where('status', isEqualTo: 'pending')
      .get();

  return _KpiData(
    presentToday: present,
    absentToday: absent,
    lateToday: late,
    pendingLeaves: leaveSnap.size,
  );
});

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserStreamProvider);
    final kpiAsync = ref.watch(_adminKpiProvider);

    return userAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (user) {
        if (user == null || (!user.isAdmin && !user.isHR)) {
          return const Scaffold(body: Center(child: Text('Access Denied')));
        }
        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          body: Column(
            children: [
              // ── Blue gradient header ──
              Container(
                color: const Color(0xFF1A73E8),
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    color: const Color(0xFF1A73E8),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 56),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Admin Panel',
                                  style: TextStyle(fontSize: 11, color: Colors.white70)),
                              const Text('Dashboard',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('EEEE, MMM d, yyyy').format(DateTime.now()),
                                style: const TextStyle(fontSize: 11, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.white.withOpacity(0.25),
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name.split(' ').take(2).map((w) => w[0]).join().toUpperCase()
                                : 'A',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── KPI cards overlapping header ──
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  children: [
                    // KPI grid pulled up
                    Transform.translate(
                      offset: const Offset(0, -44),
                      child: kpiAsync.when(
                        loading: () => const SizedBox(
                          height: 140,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, __) => const SizedBox.shrink(),
                        data: (kpi) => GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.55,
                          children: [
                            const _KpiCard2(
                              label: 'Employees',
                              value: '--',
                              iconColor: Color(0xFF1A73E8),
                              iconBg: Color(0xFFE8F0FE),
                              icon: Icons.people_rounded,
                            ),
                            _KpiCard2(
                              label: 'Present Today',
                              value: '${kpi.presentToday}',
                              iconColor: const Color(0xFF34A853),
                              iconBg: const Color(0xFFD9F0E3),
                              icon: Icons.check_circle_rounded,
                            ),
                            _KpiCard2(
                              label: 'Absent',
                              value: '${kpi.absentToday}',
                              iconColor: const Color(0xFFEA4335),
                              iconBg: const Color(0xFFFCE8E6),
                              icon: Icons.cancel_rounded,
                            ),
                            _KpiCard2(
                              label: 'Pending Leaves',
                              value: '${kpi.pendingLeaves}',
                              iconColor: const Color(0xFF9C27B0),
                              iconBg: const Color(0xFFF3E5F5),
                              icon: Icons.pending_actions_rounded,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Adjust for the upward shift
                    const SizedBox(height: -24),

                    // ── Bar chart ──
                    const _AttendanceBarChart(),
                    const SizedBox(height: 14),

                    // ── Quick Actions ──
                    const Text('Quick Actions',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 10),
                    _buildAdminActions(context, user.isAdmin),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminActions(BuildContext context, bool isAdmin) {
    final actions = [
      _AdminAction(icon: Icons.people_outline_rounded, label: 'Employees', sub: 'Manage', color: const Color(0xFF1A73E8), onTap: () => context.push('/admin/employees')),
      _AdminAction(icon: Icons.access_time_rounded, label: 'Attendance', sub: 'View records', color: const Color(0xFF0097A7), onTap: () => context.push('/admin/attendance')),
      _AdminAction(icon: Icons.account_balance_wallet_outlined, label: 'Payroll', sub: 'Generate', color: const Color(0xFF9C27B0), onTap: () => context.push('/admin/payroll')),
      _AdminAction(icon: Icons.bar_chart_rounded, label: 'Reports', sub: 'Analytics', color: const Color(0xFFF57C00), onTap: () => context.push('/admin/reports')),
      if (isAdmin) ...[
        _AdminAction(icon: Icons.wifi_rounded, label: 'Wi-Fi Config', sub: 'Network', color: const Color(0xFF1A73E8), onTap: () => context.push('/admin/wifi-config')),
        _AdminAction(icon: Icons.settings_rounded, label: 'Settings', sub: 'Company', color: const Color(0xFF607D8B), onTap: () => context.push('/admin/settings')),
      ],
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.65,
      children: actions
          .map((a) => GestureDetector(
                onTap: a.onTap,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: a.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(a.icon, color: a.color, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(a.label,
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                          Text(a.sub,
                              style: const TextStyle(fontSize: 10, color: Color(0xFF9AA0A6))),
                        ],
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class _AdminAction {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;
  const _AdminAction(
      {required this.icon, required this.label, required this.sub, required this.color, required this.onTap});
}

class _KpiCard2 extends StatelessWidget {
  final String label;
  final String value;
  final Color iconColor;
  final Color iconBg;
  final IconData icon;
  const _KpiCard2(
      {required this.label, required this.value, required this.iconColor, required this.iconBg, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: iconColor, size: 15),
          ),
          const Spacer(),
          Text(value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF9AA0A6))),
        ],
      ),
    );
  }
}

class _AttendanceBarChart extends StatelessWidget {
  const _AttendanceBarChart();

  @override
  Widget build(BuildContext context) {
    // Static demo data – last 7 days
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final present = [8, 7, 9, 6, 8, 3, 1];
    final absent  = [2, 3, 1, 4, 2, 7, 9];
    final late    = [1, 0, 2, 1, 0, 0, 0];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Last 7 Days Attendance',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
          const SizedBox(height: 10),
          SizedBox(
            height: 70,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                const max = 10.0;
                return Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Bar(height: present[i] / max * 70, color: const Color(0xFF34A853)),
                      const SizedBox(width: 2),
                      _Bar(height: absent[i] / max * 70, color: const Color(0xFFEA4335)),
                      const SizedBox(width: 2),
                      _Bar(height: late[i] / max * 70, color: const Color(0xFFFBBC04)),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: List.generate(7, (i) {
              return Expanded(
                child: Text(days[i],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 8, color: Color(0xFF9AA0A6))),
              );
            }),
          ),
          const SizedBox(height: 8),
          const Row(children: [
            _Legend(color: Color(0xFF34A853), label: 'Present'),
            SizedBox(width: 12),
            _Legend(color: Color(0xFFEA4335), label: 'Absent'),
            SizedBox(width: 12),
            _Legend(color: Color(0xFFFBBC04), label: 'Late'),
          ]),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double height;
  final Color color;
  const _Bar({required this.height, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: height.clamp(2.0, 70.0),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF9AA0A6))),
      ],
    );
  }
}
