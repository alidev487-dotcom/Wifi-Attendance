import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../config/app_config.dart';
import '../../../providers/app_providers.dart';
import '../../../widgets/face/face_overlay_painter.dart';

class FaceRegistrationScreen extends ConsumerStatefulWidget {
  const FaceRegistrationScreen({super.key});

  @override
  ConsumerState<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends ConsumerState<FaceRegistrationScreen> {
  CameraController? _cameraController;
  bool _isUploading = false;
  String? _error;
  String? _capturedImagePath;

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
    _cameraController = CameraController(front, ResolutionPreset.high);
    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    final photo = await _cameraController!.takePicture();
    setState(() => _capturedImagePath = photo.path);
  }

  Future<void> _register() async {
    if (_capturedImagePath == null) return;
    setState(() { _isUploading = true; _error = null; });

    try {
      final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (user == null) { setState(() { _isUploading = false; _error = 'Not logged in.'; }); return; }
      final imageFile = File(_capturedImagePath!);

      final ref_ = FirebaseStorage.instance
          .ref('faceRegistrations/${user.id}/face_${DateTime.now().millisecondsSinceEpoch}.jpg');
      final uploadTask = await ref_.putFile(imageFile);
      final url = await uploadTask.ref.getDownloadURL();

      // Update user document
      await FirebaseFirestore.instance
          .collection(AppConfig.colUsers)
          .doc(user.id)
          .update({
        'faceRegistered': true,
        'faceImageUrl': url,
        'faceEmbeddingRef': 'faceRegistrations/${user.id}/',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Face registered successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      setState(() => _error = 'Registration failed: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Face Registration')),
      body: _capturedImagePath != null
          ? _buildPreview()
          : _buildCamera(),
    );
  }

  Widget _buildCamera() {
    return Column(
      children: [
        Expanded(
          child: _cameraController?.value.isInitialized == true
              ? Stack(children: [
                  SizedBox.expand(child: CameraPreview(_cameraController!)),
                  const CustomPaint(painter: FaceOverlayPainter(), child: SizedBox.expand()),
                  const Positioned(
                    top: 48, left: 0, right: 0,
                    child: Center(
                      child: Text(
                        'Position your face inside the oval',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ])
              : const Center(child: CircularProgressIndicator()),
        ),
        Padding(
          padding: const EdgeInsets.all(32),
          child: GestureDetector(
            onTap: _capture,
            child: Container(
              width: 72, height: 72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 36),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreview() {
    return Column(
      children: [
        Expanded(
          child: Image.file(File(_capturedImagePath!), fit: BoxFit.cover, width: double.infinity),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, style: const TextStyle(color: AppColors.error)),
          ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Register This Face'),
                onPressed: _isUploading ? null : _register,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Retake Photo'),
                onPressed: _isUploading
                    ? null
                    : () => setState(() => _capturedImagePath = null),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
