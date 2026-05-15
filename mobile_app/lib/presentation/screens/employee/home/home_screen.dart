import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/user_model.dart';
import '../../../providers/app_providers.dart';
import '../../../widgets/attendance/today_status_card.dart';
import '../notifications/notifications_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserStreamProvider);

    return userAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF5F7FA),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1A73E8))),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error loading profile: $e',
                style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
          ),
        ),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            backgroundColor: const Color(0xFFF5F7FA),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF3E0),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.pending_actions_rounded,
                          size: 44, color: Color(0xFFFF9800)),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Account Pending Approval',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A2E),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your account is awaiting admin approval.\nPlease contact your administrator to activate your account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF5A6A8A),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    OutlinedButton.icon(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign Out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1A73E8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        side: const BorderSide(color: Color(0xFF1A73E8)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final todayAttendanceAsync = ref.watch(todayAttendanceProvider(user.id));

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
                    decoration: const BoxDecoration(
                      color: Color(0xFF1A73E8),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(24),
                        bottomRight: Radius.circular(24),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Good ${_greeting()},',
                                style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8)),
                              ),
                              Text(
                                '${user.name.split(' ').first} 👋',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('EEEE, MMM d, yyyy').format(DateTime.now()),
                                style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.65)),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.wifi_rounded, color: Colors.white, size: 12),
                                    SizedBox(width: 5),
                                    Text('Office-WiFi • Connected',
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            CircleAvatar(
                              radius: 19,
                              backgroundColor: Colors.white.withOpacity(0.25),
                              child: Text(
                                user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(height: 4),
                            IconButton(
                              icon: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
                                  Consumer(builder: (context, ref, _) {
                                    final user = ref.watch(currentUserStreamProvider)
                                        .maybeWhen(data: (v) => v, orElse: () => null);
                                    if (user == null) return const SizedBox.shrink();
                                    final count = ref.watch(unreadCountProvider(user.id))
                                        .maybeWhen(data: (v) => v, orElse: () => 0);
                                    if (count == 0) return const SizedBox.shrink();
                                    return Positioned(
                                      right: -4, top: -4,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFEA4335),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          count > 9 ? '9+' : '$count',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                              onPressed: () => context.push('/notifications'),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Scrollable content ──
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => ref.refresh(todayAttendanceProvider(user.id)),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                    children: [
                      // Status card overlapping header
                      const SizedBox(height: 4),
                      TodayStatusCard(
                          attendance: todayAttendanceAsync.maybeWhen(data: (v) => v, orElse: () => null)),
                      const SizedBox(height: 14),
                      _buildQuickActions(context, user, todayAttendanceAsync),
                      const SizedBox(height: 14),
                      _buildWeekSummary(context),
                      const SizedBox(height: 14),
                      _buildInfoRow(context, user),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomNav(
            activeIndex: 0,
            onTap: (i) {
              if (i == 1) context.push('/attendance-history');
              if (i == 2) context.push('/leave-request');
              if (i == 3) context.push('/profile');
            },
          ),
        );
      },
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  Widget _buildQuickActions(BuildContext context, UserModel? user, AsyncValue<dynamic> todayAttendanceAsync) {
    final attendance = todayAttendanceAsync.maybeWhen(data: (v) => v, orElse: () => null);
    final checkedIn = attendance?.checkInTime != null;
    final checkedOut = attendance?.checkOutTime != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick Actions',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            _QACard(
              icon: Icons.login_rounded,
              iconColor: const Color(0xFF1A73E8),
              iconBg: const Color(0xFFE8F0FE),
              label: 'Check In',
              sub: checkedIn ? 'Already in' : 'Mark attendance',
              disabled: checkedIn,
              onTap: checkedIn ? null : () => context.push('/check-in'),
            ),
            _QACard(
              icon: Icons.logout_rounded,
              iconColor: const Color(0xFFEA4335),
              iconBg: const Color(0xFFFCE8E6),
              label: 'Check Out',
              sub: (!checkedIn || checkedOut) ? 'Not checked in' : 'End your day',
              disabled: !checkedIn || checkedOut,
              onTap: (!checkedIn || checkedOut) ? null : () => context.push('/check-out'),
            ),
            _QACard(
              icon: Icons.beach_access_rounded,
              iconColor: const Color(0xFF9C27B0),
              iconBg: const Color(0xFFF3E5F5),
              label: 'Request Leave',
              sub: 'Apply for leave',
              onTap: () => context.push('/leave-request'),
            ),
            _QACard(
              icon: Icons.history_rounded,
              iconColor: const Color(0xFF0097A7),
              iconBg: const Color(0xFFE0F7FA),
              label: 'My Attendance',
              sub: 'View history',
              onTap: () => context.push('/attendance-history'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekSummary(BuildContext context) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    final today = DateTime.now().weekday; // 1=Mon

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('This Week',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(5, (i) {
              final dayNum = i + 1;
              final isPast = dayNum < today;
              final isToday = dayNum == today;
              Color circleColor;
              Color borderColor;
              Color textColor;
              if (isToday) {
                circleColor = const Color(0xFF1A73E8);
                borderColor = const Color(0xFF1A73E8);
                textColor = Colors.white;
              } else if (isPast) {
                circleColor = const Color(0xFFD9F0E3);
                borderColor = const Color(0xFF34A853);
                textColor = const Color(0xFF34A853);
              } else {
                circleColor = Colors.transparent;
                borderColor = const Color(0xFFE0E0E0);
                textColor = const Color(0xFF9AA0A6);
              }
              return Column(
                children: [
                  Text(days[i], style: const TextStyle(fontSize: 9, color: Color(0xFF9AA0A6))),
                  const SizedBox(height: 4),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: circleColor,
                      border: Border.all(color: borderColor),
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: textColor),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, UserModel? user) {
    return Row(
      children: [
        Expanded(
          child: _InfoTile(
            icon: Icons.beach_access_outlined,
            label: 'Leave Balance',
            value: '8 days',
            color: const Color(0xFF9C27B0),
            onTap: () => context.push('/leave-history'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _InfoTile(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Last Payroll',
            value: 'View',
            color: const Color(0xFF1A73E8),
            onTap: () => context.push('/payroll'),
          ),
        ),
      ],
    );
  }
}

class _QACard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String sub;
  final bool disabled;
  final VoidCallback? onTap;

  const _QACard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.sub,
    this.disabled = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: disabled ? const Color(0xFFF5F5F5) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: disabled
              ? []
              : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: disabled ? const Color(0xFFEEEEEE) : iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: disabled ? const Color(0xFFBDBDBD) : iconColor, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: disabled ? const Color(0xFFBDBDBD) : AppColors.textPrimary),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: const TextStyle(fontSize: 10, color: AppColors.textHint),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon, required this.label,
    required this.value, required this.color, this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.activeIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = [
      _NavItem(icon: Icons.home_rounded, label: 'Home'),
      _NavItem(icon: Icons.calendar_today_rounded, label: 'Attend.'),
      _NavItem(icon: Icons.beach_access_rounded, label: 'Leave'),
      _NavItem(icon: Icons.person_rounded, label: 'Profile'),
    ];

    return Container(
      height: 60,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final active = i == activeIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(items[i].icon,
                      size: 22,
                      color: active ? const Color(0xFF1A73E8) : const Color(0xFF9AA0A6)),
                  const SizedBox(height: 3),
                  Text(
                    items[i].label,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: active ? const Color(0xFF1A73E8) : const Color(0xFF9AA0A6),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
