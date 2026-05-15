import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/services/face_verification_service.dart';
import '../../../providers/app_providers.dart';
import '../../../widgets/face/face_overlay_painter.dart';

enum CheckInStep { checkingWifi, checkingLocation, livenessDetection, capturing, submitting }

final _checkInStepProvider = StateProvider<CheckInStep>((ref) => CheckInStep.checkingWifi);
final _checkInErrorProvider = StateProvider<String?>((ref) => null);
final _livenessStepProvider = StateProvider<int>((ref) => 0);

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen>
    with TickerProviderStateMixin {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  final FaceVerificationService _faceService = FaceVerificationService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isProcessing = false;
  bool _faceDetected = false;
  int _noFaceFrames = 0;
  final List<LivenessStep> _livenessSteps = [
    LivenessStep.blink,
    LivenessStep.smile,
  ];

  // Animation controllers
  late AnimationController _scanController;   // scan line 0→1 loop
  late AnimationController _pulseController;  // glow pulse on face detect
  late AnimationController _stepDoneController; // step completion flash
  late Animation<double> _pulseAnim;
  late Animation<double> _stepFlash;

  @override
  void initState() {
    super.initState();

    // Scan line: 2.5s per sweep, repeat
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    // Pulse: 1.2s, triggered when face detected
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    // Step flash: 400ms quick flash on success
    _stepDoneController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _stepFlash = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _stepDoneController, curve: Curves.easeInOut),
    );

    _initFlow();
  }

  @override
  void dispose() {
    _scanController.dispose();
    _pulseController.dispose();
    _stepDoneController.dispose();
    _audioPlayer.dispose();
    _cameraController?.dispose();
    _faceService.dispose();
    super.dispose();
  }

  Future<void> _playSound(String type) async {
    try {
      switch (type) {
        case 'detect':
          await HapticFeedback.lightImpact();
          await _audioPlayer.play(AssetSource('sounds/beep_detect.wav'));
          break;
        case 'step':
          await HapticFeedback.mediumImpact();
          await _audioPlayer.play(AssetSource('sounds/beep_step.wav'));
          break;
        case 'success':
          await HapticFeedback.heavyImpact();
          await _audioPlayer.play(AssetSource('sounds/success.wav'));
          break;
        case 'error':
          await HapticFeedback.vibrate();
          await _audioPlayer.play(AssetSource('sounds/error.wav'));
          break;
      }
    } catch (_) {
      // Audio optional — continue silently
    }
  }

  Future<void> _initFlow() async {
    await _checkPermissions();
    await _validateWifiAndLocation();
  }

  Future<void> _checkPermissions() async {
    await Permission.camera.request();
    await Permission.location.request();
  }

  Future<void> _validateWifiAndLocation() async {
    ref.read(_checkInStepProvider.notifier).state = CheckInStep.checkingWifi;
    ref.read(_checkInErrorProvider.notifier).state = null;

    final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
    if (user == null) return;

    final approvedNetworks = await ref
        .read(userRepositoryProvider)
        .getApprovedWifiNetworks(user.companyId);

    final settings = await ref
        .read(userRepositoryProvider)
        .getCompanySettings(user.companyId);

    final result = await ref
        .read(attendanceRepositoryProvider)
        .validateCheckIn(
          companyId: user.companyId,
          approvedNetworks: approvedNetworks,
          officeLat: (settings?['officeLocation']?.latitude ?? 0).toDouble(),
          officeLon: (settings?['officeLocation']?.longitude ?? 0).toDouble(),
          geofenceRadius: (settings?['geofenceRadiusMeters'] ?? 100).toDouble(),
        );

    if (!result.isValid) {
      ref.read(_checkInErrorProvider.notifier).state = result.errorMessage;
      return;
    }

    ref.read(_checkInStepProvider.notifier).state = CheckInStep.livenessDetection;
    await _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    _frontCamera = frontCamera;
    _cameraController = CameraController(frontCamera, ResolutionPreset.medium);
    await _cameraController!.initialize();
    if (mounted) setState(() {});
    _startLivenessDetection();
  }

  void _startLivenessDetection() {
    _cameraController?.startImageStream((image) async {
      if (_isProcessing) return;
      _isProcessing = true;

      if (!mounted) {
        _isProcessing = false;
        return;
      }

      final step = ref.read(_checkInStepProvider);
      if (step != CheckInStep.livenessDetection) {
        _isProcessing = false;
        return;
      }

      final livenessIndex = ref.read(_livenessStepProvider);
      if (livenessIndex >= _livenessSteps.length) {
        _isProcessing = false;
        return;
      }

      try {
        final faces = await _faceService.detectFaces(
          image,
          _frontCamera!,
          _cameraController!.value.deviceOrientation,
        );

        // Update face detection indicator
        if (mounted) {
          if (faces.length == 1) {
            _noFaceFrames = 0;
            if (!_faceDetected) {
              setState(() => _faceDetected = true);
              _pulseController.repeat(reverse: true);
              _playSound('detect');
            }
          } else {
            _noFaceFrames++;
            if (_noFaceFrames > 5 && _faceDetected) {
              setState(() => _faceDetected = false);
              _pulseController.stop();
            }
          }
        }

        if (faces.length == 1) {
          final face = faces.first;
          final currentLivenessStep = _livenessSteps[livenessIndex];
          final passed = _faceService.verifyLivenessStep(face, currentLivenessStep);

          if (passed) {
            final next = livenessIndex + 1;
            if (next >= _livenessSteps.length) {
              await _cameraController!.stopImageStream();
              if (!mounted) return;
              _stepDoneController.forward(from: 0);
              _playSound('success');
              ref.read(_checkInStepProvider.notifier).state = CheckInStep.capturing;
              await _captureAndSubmit();
            } else {
              if (!mounted) return;
              _stepDoneController.forward(from: 0);
              _playSound('step');
              ref.read(_livenessStepProvider.notifier).state = next;
            }
          }
        }
      } catch (_) {
        // Continue
      } finally {
        _isProcessing = false;
      }
    });
  }

  Future<void> _captureAndSubmit() async {
    ref.read(_checkInStepProvider.notifier).state = CheckInStep.submitting;

    try {
      final photo = await _cameraController!.takePicture();
      final imageFile = File(photo.path);
      final user = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (user == null) {
        ref.read(_checkInErrorProvider.notifier).state = 'Not logged in.';
        return;
      }

      final approvedNetworks = await ref
          .read(userRepositoryProvider)
          .getApprovedWifiNetworks(user.companyId);

      final settings = await ref
          .read(userRepositoryProvider)
          .getCompanySettings(user.companyId);

      final validationResult = await ref
          .read(attendanceRepositoryProvider)
          .validateCheckIn(
            companyId: user.companyId,
            approvedNetworks: approvedNetworks,
            officeLat: (settings?['officeLocation']?.latitude ?? 0).toDouble(),
            officeLon: (settings?['officeLocation']?.longitude ?? 0).toDouble(),
            geofenceRadius: (settings?['geofenceRadiusMeters'] ?? 100).toDouble(),
          );

      if (!validationResult.isValid) {
        ref.read(_checkInErrorProvider.notifier).state = validationResult.errorMessage;
        return;
      }

      final imageUrl = await ref.read(attendanceRepositoryProvider).uploadFaceImage(
        imageFile: imageFile,
        userId: user.id,
        type: 'checkin',
      );

      await ref.read(attendanceRepositoryProvider).recordCheckIn(
        userId: user.id,
        companyId: user.companyId,
        connectedNetwork: validationResult.connectedNetwork!,
        position: validationResult.position,
        faceImageUrl: imageUrl ?? '',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check-In recorded successfully!'),
            backgroundColor: Color(0xFF34A853),
          ),
        );
        context.go('/home');
      }
    } catch (e) {
      ref.read(_checkInErrorProvider.notifier).state = 'Failed to record check-in: $e';
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(_checkInStepProvider);
    final error = ref.watch(_checkInErrorProvider);
    final livenessIndex = ref.watch(_livenessStepProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: error != null
            ? _buildError(error)
            : step == CheckInStep.checkingWifi || step == CheckInStep.checkingLocation
                ? _buildValidating(step)
                : step == CheckInStep.submitting
                    ? _buildSubmitting()
                    : _buildCameraView(livenessIndex),
      ),
    );
  }

  Widget _buildValidating(CheckInStep step) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTopBar(context),
          const Spacer(),
          // Status pills
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatusPill(
                label: 'WiFi',
                state: step == CheckInStep.checkingLocation
                    ? _PillState.ok
                    : _PillState.scanning,
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: 'Location',
                state: step == CheckInStep.checkingLocation
                    ? _PillState.scanning
                    : _PillState.pending,
              ),
              const SizedBox(width: 8),
              const _StatusPill(label: 'Face', state: _PillState.pending),
            ],
          ),
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: Color(0xFF1A73E8)),
          const SizedBox(height: 16),
          Text(
            step == CheckInStep.checkingWifi
                ? 'Checking Wi-Fi connection...'
                : 'Verifying your location...',
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildError(String error) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTopBar(context),
          const Spacer(),
          const Icon(Icons.error_outline, size: 64, color: Color(0xFFEA4335)),
          const SizedBox(height: 24),
          Text(error,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.white)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A73E8),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                ref.read(_checkInErrorProvider.notifier).state = null;
                ref.read(_livenessStepProvider.notifier).state = 0;
                _validateWifiAndLocation();
              },
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildSubmitting() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF1A73E8)),
          SizedBox(height: 24),
          Text('Recording your attendance...',
              style: TextStyle(fontSize: 16, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildCameraView(int livenessIndex) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF1A73E8)));
    }

    final stepLabel = livenessIndex < _livenessSteps.length
        ? _livenessSteps[livenessIndex]
        : null;

    final progress = livenessIndex / _livenessSteps.length;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // ── Top bar ──
          _buildTopBar(context),
          const SizedBox(height: 8),

          // ── Status pills ──
          Row(
            children: [
              const _StatusPill(label: 'WiFi', state: _PillState.ok),
              const SizedBox(width: 8),
              const _StatusPill(label: 'Location', state: _PillState.ok),
              const SizedBox(width: 8),
              _StatusPill(
                label: _faceDetected ? 'Face ✓' : 'Scanning...',
                state: _faceDetected ? _PillState.ok : _PillState.scanning,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Face oval + live camera ──
          Expanded(
            child: Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([_scanController, _pulseController]),
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Full camera preview
                      AspectRatio(
                        aspectRatio: _cameraController!.value.aspectRatio,
                        child: CameraPreview(_cameraController!),
                      ),
                      // Animated overlay
                      CustomPaint(
                        painter: FaceOverlayPainter(
                          ovalColor: _faceDetected
                              ? const Color(0xFF4ADE80)
                              : Colors.white54,
                          progress: progress,
                          scanLine: _faceDetected ? 0.0 : _scanController.value,
                          faceDetected: _faceDetected,
                          pulseRadius: _pulseAnim.value,
                        ),
                        child: const SizedBox.expand(),
                      ),
                      // Face detection badge
                      Positioned(
                        bottom: 16,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: _faceDetected
                                ? const Color(0xFF4ADE80).withOpacity(0.15)
                                : Colors.black54,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: _faceDetected
                                  ? const Color(0xFF4ADE80)
                                  : Colors.white24,
                              width: 1.5,
                            ),
                            boxShadow: _faceDetected
                                ? [BoxShadow(
                                    color: const Color(0xFF4ADE80).withOpacity(0.3),
                                    blurRadius: 12,
                                  )]
                                : [],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _faceDetected
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white38,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _faceDetected
                                    ? 'Face detected — follow the steps'
                                    : 'Position your face in the oval',
                                style: TextStyle(
                                  color: _faceDetected
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white60,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Liveness steps ──
          AnimatedBuilder(
            animation: _stepDoneController,
            builder: (context, _) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_livenessSteps.length, (i) {
                  final done = i < livenessIndex;
                  final active = i == livenessIndex;
                  final flashScale = (done && _stepFlash.value > 0)
                      ? 1.0 + _stepFlash.value * 0.3
                      : 1.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      children: [
                        Transform.scale(
                          scale: active ? flashScale : 1.0,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: done
                                    ? const Color(0xFF4ADE80)
                                    : active
                                        ? const Color(0xFF1A73E8)
                                        : const Color(0xFF333333),
                                width: done || active ? 2.5 : 1.5,
                              ),
                              color: done
                                  ? const Color(0xFF4ADE80).withOpacity(0.2)
                                  : active
                                      ? const Color(0xFF1A73E8).withOpacity(0.2)
                                      : Colors.transparent,
                              boxShadow: active
                                  ? [BoxShadow(
                                      color: const Color(0xFF1A73E8).withOpacity(0.4),
                                      blurRadius: 12,
                                    )]
                                  : done
                                      ? [BoxShadow(
                                          color: const Color(0xFF4ADE80).withOpacity(0.3),
                                          blurRadius: 8,
                                        )]
                                      : [],
                            ),
                            child: Center(
                              child: done
                                  ? const Icon(Icons.check, color: Color(0xFF4ADE80), size: 22)
                                  : Text(
                                      _livenessEmoji(_livenessSteps[i]),
                                      style: const TextStyle(fontSize: 20),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _livenessLabel(_livenessSteps[i]),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                            color: done
                                ? const Color(0xFF4ADE80)
                                : active
                                    ? Colors.white
                                    : const Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 10),

          // ── Prompt card ──
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (stepLabel != null) ...[
                  Text(
                    _livenessPrompt(stepLabel),
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hold still and follow the instructions',
                    style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Bottom button ──
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A73E8),
                disabledBackgroundColor: const Color(0xFF1A73E8),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'Detecting face...',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Face Check-In',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            Text(
              DateFormat('EEE, MMM d • hh:mm a').format(DateTime.now()),
              style: const TextStyle(color: Color(0xFF888888), fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }

  String _livenessEmoji(LivenessStep step) {
    switch (step) {
      case LivenessStep.blink: return '😉';
      case LivenessStep.smile: return '😊';
      case LivenessStep.turnLeft: return '↩️';
      case LivenessStep.turnRight: return '↪️';
      default: return '👁️';
    }
  }

  String _livenessLabel(LivenessStep step) {
    switch (step) {
      case LivenessStep.blink: return 'Blink';
      case LivenessStep.smile: return 'Smile';
      case LivenessStep.turnLeft: return 'Turn Left';
      case LivenessStep.turnRight: return 'Turn Right';
      default: return '';
    }
  }

  String _livenessPrompt(LivenessStep step) {
    switch (step) {
      case LivenessStep.blink: return 'Please blink your eyes';
      case LivenessStep.smile: return 'Please smile for the camera';
      case LivenessStep.turnLeft: return 'Slowly turn your head left';
      case LivenessStep.turnRight: return 'Slowly turn your head right';
      default: return 'Follow the instructions';
    }
  }
}

enum _PillState { ok, scanning, pending }

class _StatusPill extends StatelessWidget {
  final String label;
  final _PillState state;

  const _StatusPill({required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    Color bg, fg;
    String dot = '●';
    switch (state) {
      case _PillState.ok:
        bg = const Color(0xFF4ADE80).withOpacity(0.15);
        fg = const Color(0xFF4ADE80);
        dot = '✓';
        break;
      case _PillState.scanning:
        bg = const Color(0xFFFBBC04).withOpacity(0.15);
        fg = const Color(0xFFFBBC04);
        break;
      case _PillState.pending:
        bg = Colors.white.withOpacity(0.08);
        fg = const Color(0xFF888888);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
          ),
          const SizedBox(width: 5),
          Text(state == _PillState.ok ? '$label $dot' : label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}
