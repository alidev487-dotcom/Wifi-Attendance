import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  Color get _color {
    switch (status.toLowerCase()) {
      case 'present': return AppColors.present;
      case 'late': return AppColors.late;
      case 'absent': return AppColors.absent;
      case 'early-out': return AppColors.earlyOut;
      case 'on-leave': return AppColors.onLeave;
      case 'half-day': return AppColors.warning;
      case 'pending': return AppColors.warning;
      case 'approved': return AppColors.success;
      case 'rejected': return AppColors.error;
      case 'paid': return AppColors.primary;
      case 'draft': return AppColors.textSecondary;
      default: return AppColors.textHint;
    }
  }

  String get _label => status.isNotEmpty
      ? '${status[0].toUpperCase()}${status.substring(1)}'
      : status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color.withOpacity(0.4)),
      ),
      child: Text(
        _label,
        style: TextStyle(color: _color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
