import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum LivenessStep { blink, smile, turnLeft, turnRight }

class FaceVerificationService {
  late FaceDetector _faceDetector;

  FaceVerificationService() {
    _init();
  }

  void _init() {
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
  }

  void dispose() {
    _faceDetector.close();
  }

  static const Map<DeviceOrientation, int> _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  Future<List<Face>> detectFaces(
    CameraImage cameraImage,
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) async {
    final inputImage = _buildInputImage(cameraImage, camera, deviceOrientation);
    if (inputImage == null) return [];
    return await _faceDetector.processImage(inputImage);
  }

  InputImage? _buildInputImage(
    CameraImage image,
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    try {
      // Calculate correct rotation based on sensor orientation + device orientation
      InputImageRotation rotation;
      if (Platform.isAndroid) {
        int deviceAngle = _orientations[deviceOrientation] ?? 0;
        int rotationCompensation;
        if (camera.lensDirection == CameraLensDirection.front) {
          rotationCompensation = (camera.sensorOrientation + deviceAngle) % 360;
        } else {
          rotationCompensation = (camera.sensorOrientation - deviceAngle + 360) % 360;
        }
        rotation = InputImageRotationValue.fromRawValue(rotationCompensation) ??
            InputImageRotation.rotation0deg;
      } else {
        // iOS handles rotation in the framework
        rotation = InputImageRotation.rotation0deg;
      }

      // Android: convert YUV_420_888 → NV21 (what ML Kit expects)
      if (Platform.isAndroid && image.planes.length == 3) {
        final nv21 = _yuv420ToNv21(image);
        return InputImage.fromBytes(
          bytes: nv21,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: rotation,
            format: InputImageFormat.nv21,
            bytesPerRow: image.width,
          ),
        );
      }

      // iOS: BGRA single-plane
      if (image.planes.isEmpty) return null;
      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) return null;
      return InputImage.fromBytes(
        bytes: image.planes[0].bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Convert Android YUV_420_888 CameraImage to NV21 byte array
  Uint8List _yuv420ToNv21(CameraImage image) {
    final int width = image.width;
    final int height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final nv21 = Uint8List(width * height + 2 * ((width + 1) ~/ 2) * ((height + 1) ~/ 2));
    int idx = 0;

    // Copy Y plane row by row (respects row stride)
    for (int row = 0; row < height; row++) {
      final rowStart = row * yPlane.bytesPerRow;
      for (int col = 0; col < width; col++) {
        nv21[idx++] = yPlane.bytes[rowStart + col];
      }
    }

    // Interleave V then U (NV21 = Y + VU interleaved)
    final int uvHeight = (height + 1) ~/ 2;
    final int uvWidth = (width + 1) ~/ 2;
    final int vStride = vPlane.bytesPerPixel ?? 2;
    final int uStride = uPlane.bytesPerPixel ?? 2;
    for (int row = 0; row < uvHeight; row++) {
      for (int col = 0; col < uvWidth; col++) {
        final vIdx = row * vPlane.bytesPerRow + col * vStride;
        final uIdx = row * uPlane.bytesPerRow + col * uStride;
        nv21[idx++] = vPlane.bytes[vIdx];
        nv21[idx++] = uPlane.bytes[uIdx];
      }
    }

    return nv21;
  }

  /// Check if exactly one face is in frame
  bool isSingleFaceDetected(List<Face> faces) => faces.length == 1;

  /// Check liveness — blink detected
  bool isBlinking(Face face) {
    final leftEye = face.leftEyeOpenProbability ?? 1.0;
    final rightEye = face.rightEyeOpenProbability ?? 1.0;
    return leftEye < 0.3 && rightEye < 0.3;
  }

  /// Check liveness — smile detected
  bool isSmiling(Face face) {
    final smile = face.smilingProbability ?? 0.0;
    return smile > 0.7;
  }

  /// Check if face is turned left
  bool isTurnedLeft(Face face) {
    final yaw = face.headEulerAngleY ?? 0.0;
    return yaw < -20;
  }

  /// Check if face is turned right
  bool isTurnedRight(Face face) {
    final yaw = face.headEulerAngleY ?? 0.0;
    return yaw > 20;
  }

  /// Verify a liveness step
  bool verifyLivenessStep(Face face, LivenessStep step) {
    switch (step) {
      case LivenessStep.blink:
        return isBlinking(face);
      case LivenessStep.smile:
        return isSmiling(face);
      case LivenessStep.turnLeft:
        return isTurnedLeft(face);
      case LivenessStep.turnRight:
        return isTurnedRight(face);
    }
  }

  /// Detect if face is well-positioned (centered, not tilted too much)
  bool isFaceWellPositioned(Face face, Size imageSize) {
    final box = face.boundingBox;
    final centerX = box.center.dx;
    final centerY = box.center.dy;
    final tilt = (face.headEulerAngleZ ?? 0).abs();

    final xOk = centerX > imageSize.width * 0.2 && centerX < imageSize.width * 0.8;
    final yOk = centerY > imageSize.height * 0.2 && centerY < imageSize.height * 0.8;
    final tiltOk = tilt < 30;

    return xOk && yOk && tiltOk;
  }
}
