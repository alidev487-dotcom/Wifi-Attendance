import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../../data/models/leave_request_model.dart';
import '../../../providers/app_providers.dart';

final _leaveHistoryProvider = StreamProvider<List<LeaveRequestModel>>((ref) {
  final user = ref.watch(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection(AppConfig.colLeaveRequests)
      .where('userId', isEqualTo: user.id)
      .snapshots()
      .map((s) {
        final list = s.docs.map(LeaveRequestModel.fromFirestore).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt)); // client-side sort
        return list;
      });
});

class LeaveHistoryScreen extends ConsumerWidget {
  const LeaveHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_leaveHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Leave History')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/leave-request'),
        backgroundColor: const Color(0xFF1A73E8),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (leaves) => leaves.isEmpty
            ? const Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.beach_access_outlined, size: 64, color: Color(0xFF9AA0A6)),
                  SizedBox(height: 16),
                  Text('No leave requests yet.', style: TextStyle(color: Color(0xFF9AA0A6))),
                ]),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: leaves.length,
                itemBuilder: (_, i) => _LeaveTile(leave: leaves[i]),
              ),
      ),
    );
  }
}

class _LeaveTile extends StatelessWidget {
  final LeaveRequestModel leave;
  const _LeaveTile({required this.leave});

  Color get statusColor {
    switch (leave.status) {
      case 'approved': return const Color(0xFF34A853);
      case 'rejected': return const Color(0xFFEA4335);
      default: return const Color(0xFFFBBC04);
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = DateFormat('MMM d').format(DateTime.parse(leave.fromDate));
    final to = DateFormat('MMM d, yyyy').format(DateTime.parse(leave.toDate));

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text('${leave.type.toUpperCase()} LEAVE',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(leave.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 8),
          Text('$from – $to', style: const TextStyle(color: Color(0xFF5F6368))),
          const SizedBox(height: 4),
          Text(leave.reason, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF5F6368), fontSize: 13)),
        ]),
      ),
    );
  }
}
