import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String id;
  final String userId;
  final String companyId;
  final String date; // YYYY-MM-DD
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String checkInMethod; // 'face' | 'manual'
  final String? checkOutMethod; // 'face' | 'auto' | 'manual'
  final Map<String, String>? checkInWifi; // {ssid, bssid}
  final GeoPoint? checkInLocation;
  final GeoPoint? checkOutLocation;
  final String? checkInFaceImageUrl;
  final String? checkOutFaceImageUrl;
  final int workingHoursMinutes;
  final int lateMinutes;
  final int earlyOutMinutes;
  final String status; // present | absent | late | half-day | on-leave
  final bool isApproved;
  final bool isSuspicious;
  final String? suspiciousReason;
  final String? adminReviewedBy;
  final String? adminNote;
  final DateTime? autoCheckoutTriggeredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AttendanceModel({
    required this.id,
    required this.userId,
    required this.companyId,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    this.checkInMethod = 'face',
    this.checkOutMethod,
    this.checkInWifi,
    this.checkInLocation,
    this.checkOutLocation,
    this.checkInFaceImageUrl,
    this.checkOutFaceImageUrl,
    this.workingHoursMinutes = 0,
    this.lateMinutes = 0,
    this.earlyOutMinutes = 0,
    this.status = 'present',
    this.isApproved = false,
    this.isSuspicious = false,
    this.suspiciousReason,
    this.adminReviewedBy,
    this.adminNote,
    this.autoCheckoutTriggeredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AttendanceModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      companyId: data['companyId'] ?? '',
      date: data['date'] ?? '',
      checkInTime: (data['checkInTime'] as Timestamp?)?.toDate(),
      checkOutTime: (data['checkOutTime'] as Timestamp?)?.toDate(),
      checkInMethod: data['checkInMethod'] ?? 'face',
      checkOutMethod: data['checkOutMethod'],
      checkInWifi: data['checkInWifi'] != null
          ? Map<String, String>.from(data['checkInWifi'])
          : null,
      checkInLocation: data['checkInLocation'] as GeoPoint?,
      checkOutLocation: data['checkOutLocation'] as GeoPoint?,
      checkInFaceImageUrl: data['checkInFaceImageUrl'],
      checkOutFaceImageUrl: data['checkOutFaceImageUrl'],
      workingHoursMinutes: data['workingHoursMinutes'] ?? 0,
      lateMinutes: data['lateMinutes'] ?? 0,
      earlyOutMinutes: data['earlyOutMinutes'] ?? 0,
      status: data['status'] ?? 'present',
      isApproved: data['isApproved'] ?? false,
      isSuspicious: data['isSuspicious'] ?? false,
      suspiciousReason: data['suspiciousReason'],
      adminReviewedBy: data['adminReviewedBy'],
      adminNote: data['adminNote'],
      autoCheckoutTriggeredAt:
          (data['autoCheckoutTriggeredAt'] as Timestamp?)?.toDate(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'companyId': companyId,
      'date': date,
      'checkInTime': checkInTime != null ? Timestamp.fromDate(checkInTime!) : null,
      'checkOutTime': checkOutTime != null ? Timestamp.fromDate(checkOutTime!) : null,
      'checkInMethod': checkInMethod,
      'checkOutMethod': checkOutMethod,
      'checkInWifi': checkInWifi,
      'checkInLocation': checkInLocation,
      'checkOutLocation': checkOutLocation,
      'checkInFaceImageUrl': checkInFaceImageUrl,
      'checkOutFaceImageUrl': checkOutFaceImageUrl,
      'workingHoursMinutes': workingHoursMinutes,
      'lateMinutes': lateMinutes,
      'earlyOutMinutes': earlyOutMinutes,
      'status': status,
      'isApproved': isApproved,
      'isSuspicious': isSuspicious,
      'suspiciousReason': suspiciousReason,
      'adminReviewedBy': adminReviewedBy,
      'adminNote': adminNote,
      'autoCheckoutTriggeredAt': autoCheckoutTriggeredAt != null
          ? Timestamp.fromDate(autoCheckoutTriggeredAt!)
          : null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AttendanceModel copyWith({
    String? status,
    DateTime? checkOutTime,
    String? checkOutMethod,
    GeoPoint? checkOutLocation,
    String? checkOutFaceImageUrl,
    int? workingHoursMinutes,
    int? lateMinutes,
    int? earlyOutMinutes,
    bool? isApproved,
    bool? isSuspicious,
    String? suspiciousReason,
    String? adminReviewedBy,
    String? adminNote,
    DateTime? autoCheckoutTriggeredAt,
  }) {
    return AttendanceModel(
      id: id,
      userId: userId,
      companyId: companyId,
      date: date,
      checkInTime: checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      checkInMethod: checkInMethod,
      checkOutMethod: checkOutMethod ?? this.checkOutMethod,
      checkInWifi: checkInWifi,
      checkInLocation: checkInLocation,
      checkOutLocation: checkOutLocation ?? this.checkOutLocation,
      checkInFaceImageUrl: checkInFaceImageUrl,
      checkOutFaceImageUrl: checkOutFaceImageUrl ?? this.checkOutFaceImageUrl,
      workingHoursMinutes: workingHoursMinutes ?? this.workingHoursMinutes,
      lateMinutes: lateMinutes ?? this.lateMinutes,
      earlyOutMinutes: earlyOutMinutes ?? this.earlyOutMinutes,
      status: status ?? this.status,
      isApproved: isApproved ?? this.isApproved,
      isSuspicious: isSuspicious ?? this.isSuspicious,
      suspiciousReason: suspiciousReason ?? this.suspiciousReason,
      adminReviewedBy: adminReviewedBy ?? this.adminReviewedBy,
      adminNote: adminNote ?? this.adminNote,
      autoCheckoutTriggeredAt:
          autoCheckoutTriggeredAt ?? this.autoCheckoutTriggeredAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
