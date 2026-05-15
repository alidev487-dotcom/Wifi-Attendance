import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../providers/app_providers.dart';
import '../../../widgets/face/face_overlay_painter.dart';

class CheckOutScreen extends ConsumerStatefulWidget {
  const CheckOutScreen({super.key});

  @override
  ConsumerState<CheckOutScreen> createState() => _CheckOutScreenState();
}

class _CheckOutScreenState extends ConsumerState<CheckOutScreen> {
  CameraController? _cameraController;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    _cameraController = CameraController(front, ResolutionPreset.medium);
    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _confirmCheckOut() async {
    setState(() { _isSubmitting = true; _error = null; });
    try {
      final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (user == null) throw Exception('Not logged in.');
      final todayAtt = ref.read(todayAttendanceProvider(user.id)).maybeWhen(data: (v) => v, orElse: () => null);
      if (todayAtt == null) throw Exception('No check-in record found.');
      if (todayAtt.checkOutTime != null) throw Exception('Already checked out.');

      final position = await ref.read(locationServiceProvider).getCurrentPosition();

      String? imageUrl;
      if (_cameraController != null && _cameraController!.value.isInitialized) {
        final photo = await _cameraController!.takePicture();
        imageUrl = await ref.read(attendanceRepositoryProvider).uploadFaceImage(
          imageFile: File(photo.path),
          userId: user.id,
          type: 'checkout',
        );
      }

      await ref.read(attendanceRepositoryProvider).recordCheckOut(
        attendanceId: todayAtt.id,
        method: 'face',
        position: position,
        faceImageUrl: imageUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Check-Out recorded!'), backgroundColor: AppColors.success),
        );
        context.go('/home');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _manualCheckOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Check-Out'),
        content: const Text('Are you sure you want to check out now?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() { _isSubmitting = true; _error = null; });
      try {
        final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
        if (user == null) throw Exception('Not logged in.');
        final todayAtt = ref.read(todayAttendanceProvider(user.id)).maybeWhen(data: (v) => v, orElse: () => null);
        if (todayAtt == null) throw Exception('No check-in record found.');
        final position = await ref.read(locationServiceProvider).getCurrentPosition();
        await ref.read(attendanceRepositoryProvider).recordCheckOut(
          attendanceId: todayAtt.id,
          method: 'manual',
          position: position,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Check-Out recorded!'), backgroundColor: AppColors.success),
          );
          context.go('/home');
        }
      } catch (e) {
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check Out')),
      body: _isSubmitting
          ? const Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Recording check-out...')],
            ))
          : Column(
              children: [
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                  ),
                Expanded(
                  child: _cameraController?.value.isInitialized == true
                      ? Stack(children: [
                          SizedBox.expand(child: CameraPreview(_cameraController!)),
                          const CustomPaint(painter: FaceOverlayPainter(), child: SizedBox.expand()),
                        ])
                      : const Center(child: CircularProgressIndicator()),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.logout),
                        label: const Text('Check Out with Face'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                        onPressed: _confirmCheckOut,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.touch_app),
                        label: const Text('Manual Check-Out'),
                        onPressed: _manualCheckOut,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
