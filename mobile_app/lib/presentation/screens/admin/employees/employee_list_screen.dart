import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/user_model.dart';
import '../../../providers/app_providers.dart';

final _employeeListProvider = StreamProvider<List<UserModel>>((ref) {
  final user = ref.watch(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection(AppConfig.colUsers)
      .where('companyId', isEqualTo: user.companyId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(UserModel.fromFirestore).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });
});

class EmployeeListScreen extends ConsumerStatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  ConsumerState<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends ConsumerState<EmployeeListScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_employeeListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Employees')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/admin/employees/add'),
        child: const Icon(Icons.person_add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search employees...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (employees) {
                final filtered = employees.where((e) =>
                    e.name.toLowerCase().contains(_search) ||
                    e.email.toLowerCase().contains(_search) ||
                    e.employeeId.toLowerCase().contains(_search)).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _EmployeeTile(employee: filtered[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmployeeTile extends StatelessWidget {
  final UserModel employee;
  const _EmployeeTile({required this.employee});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: employee.faceImageUrl != null ? NetworkImage(employee.faceImageUrl!) : null,
          backgroundColor: AppColors.primary,
          child: employee.faceImageUrl == null
              ? Text(employee.name.substring(0, 1), style: const TextStyle(color: Colors.white))
              : null,
        ),
        title: Row(children: [
          Expanded(child: Text(employee.name, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (!employee.isActive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text('Inactive', style: TextStyle(color: AppColors.error, fontSize: 10)),
            ),
        ]),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(employee.designation ?? employee.role),
          Row(children: [
            Icon(
              employee.faceRegistered ? Icons.check_circle : Icons.cancel,
              size: 14,
              color: employee.faceRegistered ? AppColors.success : AppColors.error,
            ),
            const SizedBox(width: 4),
            Text(
              employee.faceRegistered ? 'Face Registered' : 'No Face',
              style: const TextStyle(fontSize: 11),
            ),
          ]),
        ]),
        trailing: IconButton(
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => context.push('/admin/employees/edit/${employee.id}'),
        ),
      ),
    );
  }
}
