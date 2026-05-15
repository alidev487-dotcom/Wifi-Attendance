import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';
import '../../config/app_config.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/wifi_network_model.dart';
import '../../core/services/wifi_service.dart';
import '../../core/services/location_service.dart';

class AttendanceValidationResult {
  final bool isValid;
  final String? errorMessage;
  final WifiNetworkModel? connectedNetwork;
  final Position? position;

  const AttendanceValidationResult({
    required this.isValid,
    this.errorMessage,
    this.connectedNetwork,
    this.position,
  });
}

class AttendanceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final WifiService _wifiService;
  final LocationService _locationService;

  AttendanceRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    WifiService? wifiService,
    LocationService? locationService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _wifiService = wifiService ?? WifiService(),
        _locationService = locationService ?? LocationService();

  String _todayDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<AttendanceModel?> getTodayAttendance(String userId) async {
    final snapshot = await _firestore
        .collection(AppConfig.colAttendance)
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: _todayDate())
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return AttendanceModel.fromFirestore(snapshot.docs.first);
  }

  Future<List<AttendanceModel>> getAttendanceHistory(
    String userId, {
    String? month, // YYYY-MM
    int limit = 60,
  }) async {
    // Single-field query — no composite index required
    final snapshot = await _firestore
        .collection(AppConfig.colAttendance)
        .where('userId', isEqualTo: userId)
        .get();

    var records = snapshot.docs.map(AttendanceModel.fromFirestore).toList();

    // Filter by month client-side
    if (month != null) {
      records = records.where((r) => r.date.startsWith(month)).toList();
    }

    // Sort descending by date client-side
    records.sort((a, b) => b.date.compareTo(a.date));
    return records.take(limit).toList();
  }

  Future<AttendanceValidationResult> validateCheckIn({
    required String companyId,
    required List<WifiNetworkModel> approvedNetworks,
    required double officeLat,
    required double officeLon,
    required double geofenceRadius,
  }) async {
    // 1. Validate Wi-Fi (skip if admin has not configured any networks yet)
    WifiNetworkModel? connectedNetwork;
    if (approvedNetworks.isEmpty) {
      // No networks configured — create a placeholder so check-in proceeds
      connectedNetwork = WifiNetworkModel(
        id: 'unrestricted',
        companyId: companyId,
        ssid: 'No restriction',
        bssid: '',
        label: 'No WiFi restriction',
        addedBy: 'system',
        createdAt: DateTime.now(),
      );
    } else {
      connectedNetwork = await _wifiService.isConnectedToApprovedWifi(approvedNetworks);
      if (connectedNetwork == null) {
        final ssid = await _wifiService.getCurrentSSID();
        final msg = ssid == null || ssid.isEmpty
            ? 'Cannot read WiFi network. Make sure location permission is granted and WiFi is on.'
            : 'Connected to "$ssid" but it is not an approved office network.';
        return AttendanceValidationResult(isValid: false, errorMessage: msg);
      }
    }

    // 2. Validate geofence (skip if office location not configured)
    if (officeLat == 0 && officeLon == 0) {
      // Office location not set — skip geofence
      return AttendanceValidationResult(
        isValid: true,
        connectedNetwork: connectedNetwork,
        position: null,
      );
    }

    final position = await _locationService.getCurrentPosition();
    if (position == null) {
      return const AttendanceValidationResult(
        isValid: false,
        errorMessage: 'Unable to get your location. Please enable GPS.',
      );
    }

    if (position.isMocked) {
      return const AttendanceValidationResult(
        isValid: false,
        errorMessage: 'Mock location detected. Attendance cannot be recorded.',
      );
    }

    final distance = _locationService.distanceBetween(
      position.latitude, position.longitude,
      officeLat, officeLon,
    );
    if (distance > geofenceRadius) {
      return AttendanceValidationResult(
        isValid: false,
        errorMessage:
            'You are ${distance.toStringAsFixed(0)}m away from the office. Must be within ${geofenceRadius.toStringAsFixed(0)}m.',
      );
    }

    return AttendanceValidationResult(
      isValid: true,
      connectedNetwork: connectedNetwork,
      position: position,
    );
  }

  Future<String?> uploadFaceImage({
    required File imageFile,
    required String userId,
    required String type, // 'checkin' | 'checkout' | 'registration'
  }) async {
    final date = _todayDate();
    final fileName = '${type}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref('attendanceImages/$userId/$date/$fileName');
    final uploadTask = await ref.putFile(imageFile);
    return await uploadTask.ref.getDownloadURL();
  }

  Future<AttendanceModel> recordCheckIn({
    required String userId,
    required String companyId,
    required WifiNetworkModel connectedNetwork,
    required Position? position,
    required String faceImageUrl,
    bool isSuspicious = false,
    String? suspiciousReason,
  }) async {
    final now = DateTime.now();
    final date = _todayDate();

    // Calculate late minutes
    final workStart = DateTime(now.year, now.month, now.day,
        AppConfig.workStartHour, AppConfig.workStartMinute);
    final lateThreshold = workStart.add(
        const Duration(minutes: AppConfig.lateGracePeriodMinutes));
    final lateMinutes =
        now.isAfter(lateThreshold) ? now.difference(workStart).inMinutes : 0;
    final status = lateMinutes > 0 ? 'late' : 'present';

    final docRef = _firestore.collection(AppConfig.colAttendance).doc();
    final model = AttendanceModel(
      id: docRef.id,
      userId: userId,
      companyId: companyId,
      date: date,
      checkInTime: now,
      checkInMethod: 'face',
      checkInWifi: {'ssid': connectedNetwork.ssid, 'bssid': connectedNetwork.bssid},
      checkInLocation: position != null ? GeoPoint(position.latitude, position.longitude) : const GeoPoint(0, 0),
      checkInFaceImageUrl: faceImageUrl,
      lateMinutes: lateMinutes,
      status: status,
      isApproved: !isSuspicious,
      isSuspicious: isSuspicious,
      suspiciousReason: suspiciousReason,
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set(model.toFirestore());
    return model;
  }

  Future<void> recordCheckOut({
    required String attendanceId,
    required String method,
    required Position? position,
    String? faceImageUrl,
  }) async {
    final now = DateTime.now();
    final docRef = _firestore.collection(AppConfig.colAttendance).doc(attendanceId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('Attendance record not found.');

    final attendance = AttendanceModel.fromFirestore(doc);
    if (attendance.checkInTime == null) throw Exception('No check-in found.');
    if (attendance.checkOutTime != null) throw Exception('Already checked out.');

    final workingMinutes = now.difference(attendance.checkInTime!).inMinutes;

    // Calculate early out
    final workEnd = DateTime(now.year, now.month, now.day,
        AppConfig.workEndHour, AppConfig.workEndMinute);
    final earlyOutMinutes = now.isBefore(workEnd)
        ? workEnd.difference(now).inMinutes
        : 0;

    await docRef.update({
      'checkOutTime': Timestamp.fromDate(now),
      'checkOutMethod': method,
      'checkOutLocation': position != null
          ? GeoPoint(position.latitude, position.longitude)
          : null,
      'checkOutFaceImageUrl': faceImageUrl,
      'workingHoursMinutes': workingMinutes,
      'earlyOutMinutes': earlyOutMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<AttendanceModel?> watchTodayAttendance(String userId) {
    final today = _todayDate();
    return _firestore
        .collection(AppConfig.colAttendance)
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: today)
        .limit(1)
        .snapshots()
        .map((s) => s.docs.isEmpty ? null : AttendanceModel.fromFirestore(s.docs.first));
  }
}
