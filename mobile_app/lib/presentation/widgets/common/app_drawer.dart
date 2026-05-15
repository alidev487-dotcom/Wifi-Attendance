import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_model.dart';

class AppDrawer extends ConsumerWidget {
  final UserModel user;
  const AppDrawer({super.key, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: SafeArea(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            color: AppColors.primary,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white24,
                backgroundImage: user.faceImageUrl != null
                    ? NetworkImage(user.faceImageUrl!) as ImageProvider
                    : null,
                child: user.faceImageUrl == null
                    ? Text(user.name[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold))
                    : null,
              ),
              const SizedBox(height: 12),
              Text(user.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              if (user.department != null)
                Text(user.department!, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
          Expanded(
            child: ListView(children: [
              const _DrawerItem(icon: Icons.home_outlined, label: 'Home', route: '/home'),
              const _DrawerItem(icon: Icons.access_time, label: 'Check In / Out', route: '/check-in'),
              const _DrawerItem(icon: Icons.history, label: 'Attendance History', route: '/attendance-history'),
              const _DrawerItem(icon: Icons.beach_access_outlined, label: 'Leave Request', route: '/leave-request'),
              const _DrawerItem(icon: Icons.list_alt, label: 'Leave History', route: '/leave-history'),
              const _DrawerItem(icon: Icons.payments_outlined, label: 'Payroll', route: '/payroll'),
              const _DrawerItem(icon: Icons.person_outline, label: 'My Profile', route: '/profile'),
              if (user.isAdmin || user.isHR) ...[
                const Divider(),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Text('Admin', style: TextStyle(color: AppColors.textHint, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const _DrawerItem(icon: Icons.dashboard_outlined, label: 'Admin Dashboard', route: '/admin'),
                const _DrawerItem(icon: Icons.people_outline, label: 'Employees', route: '/admin/employees'),
                const _DrawerItem(icon: Icons.fact_check_outlined, label: 'Attendance', route: '/admin/attendance'),
                const _DrawerItem(icon: Icons.account_balance_wallet_outlined, label: 'Payroll', route: '/admin/payroll'),
                const _DrawerItem(icon: Icons.bar_chart, label: 'Reports', route: '/admin/reports'),
                const _DrawerItem(icon: Icons.wifi, label: 'Wi-Fi Config', route: '/admin/wifi-config'),
                const _DrawerItem(icon: Icons.settings_outlined, label: 'Settings', route: '/admin/settings'),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  const _DrawerItem({required this.icon, required this.label, required this.route});

  @override
  Widget build(BuildContext context) {
    final isCurrent = GoRouterState.of(context).uri.path == route;
    return ListTile(
      leading: Icon(icon, color: isCurrent ? AppColors.primary : null),
      title: Text(label, style: TextStyle(color: isCurrent ? AppColors.primary : null, fontWeight: isCurrent ? FontWeight.w600 : null)),
      selected: isCurrent,
      selectedTileColor: AppColors.primary.withOpacity(0.08),
      onTap: () {
        Navigator.pop(context);
        context.go(route);
      },
    );
  }
}
