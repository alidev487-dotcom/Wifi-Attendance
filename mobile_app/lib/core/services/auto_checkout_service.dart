import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../config/app_config.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/wifi_network_model.dart';
import 'location_service.dart';
import 'wifi_service.dart';

/// Monitors presence in the background and triggers auto check-out.
class AutoCheckoutService {
  final LocationService _locationService;
  final WifiService _wifiService;
  final FirebaseFirestore _firestore;

  Timer? _presenceTimer;
  DateTime? _absenceStartTime;
  bool _isAbsent = false;

  static const int _checkIntervalMinutes = 5;
  static const int _gracePeriodMinutes = 10;

  AutoCheckoutService({
    required LocationService locationService,
    required WifiService wifiService,
    FirebaseFirestore? firestore,
  })  : _locationService = locationService,
        _wifiService = wifiService,
        _firestore = firestore ?? FirebaseFirestore.instance;

  void startMonitoring({
    required String userId,
    required String companyId,
    required String todayDate,
    required double officeLat,
    required double officeLon,
    required double geofenceRadius,
    required List<WifiNetworkModel> approvedNetworks,
  }) {
    stopMonitoring();
    _presenceTimer = Timer.periodic(
      const Duration(minutes: _checkIntervalMinutes),
      (_) => _checkPresence(
        userId: userId,
        companyId: companyId,
        todayDate: todayDate,
        officeLat: officeLat,
        officeLon: officeLon,
        geofenceRadius: geofenceRadius,
        approvedNetworks: approvedNetworks,
      ),
    );
  }

  void stopMonitoring() {
    _presenceTimer?.cancel();
    _presenceTimer = null;
    _absenceStartTime = null;
    _isAbsent = false;
  }

  Future<void> _checkPresence({
    required String userId,
    required String companyId,
    required String todayDate,
    required double officeLat,
    required double officeLon,
    required double geofenceRadius,
    required List<WifiNetworkModel> approvedNetworks,
  }) async {
    // Check if already checked out
    final attendanceQuery = await _firestore
        .collection(AppConfig.colAttendance)
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: todayDate)
        .limit(1)
        .get();

    if (attendanceQuery.docs.isEmpty) return;
    final attendance = AttendanceModel.fromFirestore(attendanceQuery.docs.first);
    if (attendance.checkOutTime != null) {
      stopMonitoring();
      return;
    }

    // Check Wi-Fi
    final connectedNetwork = await _wifiService.isConnectedToApprovedWifi(approvedNetworks);
    final onWifi = connectedNetwork != null;

    // Check geofence
    final insideGeofence = await _locationService.isInsideGeofence(
      officeLat: officeLat,
      officeLon: officeLon,
      radiusMeters: geofenceRadius,
    );

    final isOutside = !onWifi && !insideGeofence;

    if (isOutside) {
      if (!_isAbsent) {
        _isAbsent = true;
        _absenceStartTime = DateTime.now();
      } else {
        final elapsed = DateTime.now().difference(_absenceStartTime!).inMinutes;
        if (elapsed >= _gracePeriodMinutes) {
          await _triggerAutoCheckout(
            attendanceId: attendance.id,
            checkoutTime: _absenceStartTime!,
          );
          stopMonitoring();
        }
      }
    } else {
      // Reset if employee returned
      _isAbsent = false;
      _absenceStartTime = null;
    }
  }

  Future<void> _triggerAutoCheckout({
    required String attendanceId,
    required DateTime checkoutTime,
  }) async {
    final now = DateTime.now();
    final docRef = _firestore.collection(AppConfig.colAttendance).doc(attendanceId);
    final doc = await docRef.get();
    if (!doc.exists) return;
    final attendance = AttendanceModel.fromFirestore(doc);
    if (attendance.checkInTime == null) return;

    final workingMinutes = checkoutTime.difference(attendance.checkInTime!).inMinutes;

    await docRef.update({
      'checkOutTime': Timestamp.fromDate(checkoutTime),
      'checkOutMethod': 'auto',
      'autoCheckoutTriggeredAt': Timestamp.fromDate(now),
      'workingHoursMinutes': workingMinutes,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
