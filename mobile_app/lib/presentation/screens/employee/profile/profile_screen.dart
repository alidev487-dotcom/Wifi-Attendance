import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../providers/app_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (user) {
          if (user == null) return const SizedBox();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Avatar
              Center(
                child: Column(children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundImage: user.faceImageUrl != null
                        ? NetworkImage(user.faceImageUrl!)
                        : null,
                    backgroundColor: AppColors.primary,
                    child: user.faceImageUrl == null
                        ? Text(user.name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(fontSize: 36, color: Colors.white))
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(user.designation ?? user.role,
                      style: const TextStyle(color: AppColors.textSecondary)),
                  if (!user.faceRegistered) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.warning_amber, color: AppColors.warning, size: 16),
                        SizedBox(width: 6),
                        Text('Face not registered', style: TextStyle(color: AppColors.warning)),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.push('/face-registration'),
                      child: const Text('Register Face Now'),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 24),
              Card(
                child: Column(children: [
                  _InfoTile(icon: Icons.badge_outlined, label: 'Employee ID', value: user.employeeId),
                  const Divider(height: 0),
                  _InfoTile(icon: Icons.email_outlined, label: 'Email', value: user.email),
                  if (user.phone != null) ...[
                    const Divider(height: 0),
                    _InfoTile(icon: Icons.phone_outlined, label: 'Phone', value: user.phone!),
                  ],
                  if (user.department != null) ...[
                    const Divider(height: 0),
                    _InfoTile(icon: Icons.business_outlined, label: 'Department', value: user.department!),
                  ],
                  if (user.designation != null) ...[
                    const Divider(height: 0),
                    _InfoTile(icon: Icons.work_outline, label: 'Designation', value: user.designation!),
                  ],
                ]),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.face_retouching_natural),
                label: const Text('Update Face Registration'),
                onPressed: () => context.push('/face-registration'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 20),
      title: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      subtitle: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
    );
  }
}
