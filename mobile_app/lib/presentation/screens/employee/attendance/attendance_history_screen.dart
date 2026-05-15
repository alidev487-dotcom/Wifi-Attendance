import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/attendance_model.dart';
import '../../../providers/app_providers.dart';
import '../../../widgets/common/status_badge.dart';

final _selectedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());
final _attendanceListProvider = FutureProvider.family<List<AttendanceModel>, String>(
  (ref, userId) => ref.read(attendanceRepositoryProvider).getAttendanceHistory(userId, limit: 60),
);

class AttendanceHistoryScreen extends ConsumerWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final attendanceAsync = ref.watch(_attendanceListProvider(user.id));
    final selectedDay = ref.watch(_selectedDayProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Attendance',
            style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1A1A2E)),
            onPressed: () {},
          ),
        ],
      ),
      body: attendanceAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (records) {
          final recordsByDate = { for (var r in records) r.date: r };

          return Column(
            children: [
              // ── Calendar (white card) ──
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: TableCalendar(
                  firstDay: DateTime.now().subtract(const Duration(days: 365)),
                  lastDay: DateTime.now(),
                  focusedDay: selectedDay,
                  calendarFormat: CalendarFormat.month,
                  selectedDayPredicate: (day) => isSameDay(day, selectedDay),
                  onDaySelected: (selected, focused) {
                    ref.read(_selectedDayProvider.notifier).state = selected;
                  },
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (ctx, day, events) {
                      final dateStr = DateFormat('yyyy-MM-dd').format(day);
                      final record = recordsByDate[dateStr];
                      if (record == null) return null;
                      return Positioned(
                        bottom: 1,
                        child: Container(
                          width: 4, height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _statusColor(record.status),
                          ),
                        ),
                      );
                    },
                    todayBuilder: (ctx, day, focused) => Container(
                      margin: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1A73E8),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${day.day}',
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    selectedBuilder: (ctx, day, focused) => Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A73E8).withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${day.day}',
                            style: const TextStyle(color: Color(0xFF1A73E8), fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                    leftChevronIcon: Icon(Icons.chevron_left, color: Color(0xFF1A1A2E)),
                    rightChevronIcon: Icon(Icons.chevron_right, color: Color(0xFF1A1A2E)),
                  ),
                  daysOfWeekStyle: const DaysOfWeekStyle(
                    weekdayStyle: TextStyle(fontSize: 11, color: Color(0xFF9AA0A6), fontWeight: FontWeight.w600),
                    weekendStyle: TextStyle(fontSize: 11, color: Color(0xFF9AA0A6), fontWeight: FontWeight.w600),
                  ),
                  calendarStyle: const CalendarStyle(
                    defaultTextStyle: TextStyle(fontSize: 13, color: Color(0xFF1A1A2E), fontWeight: FontWeight.w600),
                    weekendTextStyle: TextStyle(fontSize: 13, color: Color(0xFF9AA0A6)),
                    outsideTextStyle: TextStyle(fontSize: 13, color: Color(0xFFCCCCCC)),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // ── Recent Records ──
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Row(
                  children: [
                    const Text('Recent Records',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1A1A2E))),
                    const Spacer(),
                    Text('${records.length} records',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF9AA0A6))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  itemCount: records.length,
                  itemBuilder: (ctx, i) => _AttendanceTile(record: records[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'present': return AppColors.present;
      case 'late': return AppColors.late;
      case 'absent': return AppColors.absent;
      case 'on-leave': return AppColors.onLeave;
      default: return AppColors.textHint;
    }
  }
}

class _AttendanceTile extends StatelessWidget {
  final AttendanceModel record;
  const _AttendanceTile({required this.record});

  Color get _statusColor {
    switch (record.status) {
      case 'present': return AppColors.present;
      case 'late': return AppColors.late;
      case 'absent': return AppColors.absent;
      case 'on-leave': return AppColors.onLeave;
      default: return AppColors.textHint;
    }
  }

  IconData get _statusIcon {
    switch (record.status) {
      case 'present': return Icons.check_circle_rounded;
      case 'late': return Icons.schedule_rounded;
      case 'absent': return Icons.cancel_rounded;
      case 'on-leave': return Icons.beach_access_rounded;
      default: return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final inTime = record.checkInTime != null
        ? DateFormat('hh:mm a').format(record.checkInTime!)
        : '--:--';
    final outTime = record.checkOutTime != null
        ? DateFormat('hh:mm a').format(record.checkOutTime!)
        : '--:--';
    final hours = record.workingHoursMinutes > 0
        ? '${record.workingHoursMinutes ~/ 60}h ${record.workingHoursMinutes % 60}m'
        : '--';
    final parsedDate = DateTime.tryParse(record.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
      ),
      child: InkWell(
        onTap: () => context.push('/attendance-detail/${record.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Status icon circle
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_statusIcon, color: _statusColor, size: 20),
              ),
              const SizedBox(width: 10),
              // Date + times
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parsedDate != null ? DateFormat('EEE, d MMM yyyy').format(parsedDate) : record.date,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$inTime  →  $outTime',
                      style: const TextStyle(fontSize: 10, color: Color(0xFF9AA0A6)),
                    ),
                  ],
                ),
              ),
              // Hours + badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(hours,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF5A6A8A))),
                  const SizedBox(height: 4),
                  StatusBadge(status: record.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
