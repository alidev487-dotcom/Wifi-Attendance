import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';
import '../../../providers/app_providers.dart';

// ── Providers ────────────────────────────────────────────────────────────────

final _notificationsProvider = StreamProvider.family<List<_NotifModel>, String>(
  (ref, userId) => FirebaseFirestore.instance
      .collection(AppConfig.colNotifications)
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((snap) {
        final list = snap.docs.map(_NotifModel.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      }),
);

final unreadCountProvider = StreamProvider.family<int, String>(
  (ref, userId) => FirebaseFirestore.instance
      .collection(AppConfig.colNotifications)
      .where('userId', isEqualTo: userId)
      .where('isRead', isEqualTo: false)
      .snapshots()
      .map((s) => s.size),
);

// ── Model ─────────────────────────────────────────────────────────────────────

class _NotifModel {
  final String id;
  final String title;
  final String body;
  final String type; // 'attendance', 'leave', 'payroll', 'system'
  final bool isRead;
  final DateTime createdAt;

  const _NotifModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory _NotifModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return _NotifModel(
      id: doc.id,
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      type: d['type'] ?? 'system',
      isRead: d['isRead'] ?? false,
      createdAt: d['createdAt'] != null
          ? (d['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _markAllRead(String userId) async {
    final snap = await FirebaseFirestore.instance
        .collection(AppConfig.colNotifications)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> _markOneRead(String docId) async {
    await FirebaseFirestore.instance
        .collection(AppConfig.colNotifications)
        .doc(docId)
        .update({'isRead': true});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserStreamProvider)
        .maybeWhen(data: (v) => v, orElse: () => null);
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final async = ref.watch(_notificationsProvider(user.id));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          // ── Header ──
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1557B0), Color(0xFF1A73E8)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Expanded(
                      child: Text('Notifications',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ),
                    async.maybeWhen(
                      data: (list) {
                        final hasUnread = list.any((n) => !n.isRead);
                        if (!hasUnread) return const SizedBox.shrink();
                        return TextButton(
                          onPressed: () => _markAllRead(user.id),
                          child: const Text('Mark all read',
                              style: TextStyle(color: Colors.white70, fontSize: 12)),
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── List ──
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (notifications) => notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F0FE),
                              borderRadius: BorderRadius.circular(36),
                            ),
                            child: const Icon(Icons.notifications_none_rounded,
                                size: 36, color: Color(0xFF1A73E8)),
                          ),
                          const SizedBox(height: 16),
                          const Text('No notifications yet',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A2E))),
                          const SizedBox(height: 6),
                          const Text("You're all caught up!",
                              style: TextStyle(fontSize: 13, color: Color(0xFF9AA0A6))),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                      itemCount: notifications.length,
                      itemBuilder: (_, i) => _NotifTile(
                        notif: notifications[i],
                        onTap: () => _markOneRead(notifications[i].id),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tile ──────────────────────────────────────────────────────────────────────

class _NotifTile extends StatelessWidget {
  final _NotifModel notif;
  final VoidCallback onTap;
  const _NotifTile({required this.notif, required this.onTap});

  IconData get _icon {
    switch (notif.type) {
      case 'attendance': return Icons.fingerprint_rounded;
      case 'leave': return Icons.event_available_rounded;
      case 'payroll': return Icons.account_balance_wallet_rounded;
      default: return Icons.info_outline_rounded;
    }
  }

  Color get _iconBg {
    switch (notif.type) {
      case 'attendance': return const Color(0xFFE8F0FE);
      case 'leave': return const Color(0xFFD9F0E3);
      case 'payroll': return const Color(0xFFFEF7E0);
      default: return const Color(0xFFF3E5F5);
    }
  }

  Color get _iconColor {
    switch (notif.type) {
      case 'attendance': return const Color(0xFF1A73E8);
      case 'leave': return const Color(0xFF34A853);
      case 'payroll': return const Color(0xFFFBBC04);
      default: return const Color(0xFF9C27B0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('MMM d • h:mm a').format(notif.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: notif.isRead ? Colors.white : const Color(0xFFEEF4FF),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6),
        ],
        border: notif.isRead
            ? null
            : Border.all(color: const Color(0xFF1A73E8).withOpacity(0.25)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon circle
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, color: _iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(notif.title,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: notif.isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                                color: const Color(0xFF1A1A2E))),
                      ),
                      if (!notif.isRead)
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF1A73E8),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ]),
                    const SizedBox(height: 3),
                    Text(notif.body,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF5F6368)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    Text(timeStr,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF9AA0A6))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
