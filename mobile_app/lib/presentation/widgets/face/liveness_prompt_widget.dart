import 'package:flutter/material.dart';
import '../../../core/services/face_verification_service.dart';
import '../../../core/theme/app_colors.dart';

class LivenessPromptWidget extends StatelessWidget {
  final LivenessStep step;
  final bool isCompleted;
  const LivenessPromptWidget({super.key, required this.step, this.isCompleted = false});

  String get _instruction {
    if (isCompleted) return 'Processing...';
    switch (step) {
      case LivenessStep.blink: return 'Blink your eyes';
      case LivenessStep.smile: return 'Smile naturally';
      case LivenessStep.turnLeft: return 'Turn head slightly left';
      case LivenessStep.turnRight: return 'Turn head slightly right';
    }
  }

  IconData get _icon {
    switch (step) {
      case LivenessStep.blink: return Icons.remove_red_eye_outlined;
      case LivenessStep.smile: return Icons.sentiment_satisfied_alt_outlined;
      case LivenessStep.turnLeft: return Icons.arrow_back;
      case LivenessStep.turnRight: return Icons.arrow_forward;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      margin: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: isCompleted ? AppColors.success.withOpacity(0.9) : Colors.black.withOpacity(0.75),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(isCompleted ? Icons.check_circle : _icon, color: Colors.white, size: 22),
        const SizedBox(width: 10),
        Text(_instruction, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
      ]),
    );
  }
}
