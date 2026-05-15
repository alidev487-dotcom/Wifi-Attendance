import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveRequestModel {
  final String id;
  final String userId;
  final String companyId;
  final String type; // sick | casual | annual | unpaid
  final String fromDate; // YYYY-MM-DD
  final String toDate; // YYYY-MM-DD
  final String reason;
  final String status; // pending | approved | rejected
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  const LeaveRequestModel({
    required this.id,
    required this.userId,
    required this.companyId,
    required this.type,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    this.status = 'pending',
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  factory LeaveRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LeaveRequestModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      companyId: data['companyId'] ?? '',
      type: data['type'] ?? 'casual',
      fromDate: data['fromDate'] ?? '',
      toDate: data['toDate'] ?? '',
      reason: data['reason'] ?? '',
      status: data['status'] ?? 'pending',
      reviewedBy: data['reviewedBy'],
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'companyId': companyId,
      'type': type,
      'fromDate': fromDate,
      'toDate': toDate,
      'reason': reason,
      'status': status,
      'reviewedBy': reviewedBy,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  LeaveRequestModel copyWith({String? status, String? reviewedBy, DateTime? reviewedAt}) {
    return LeaveRequestModel(
      id: id,
      userId: userId,
      companyId: companyId,
      type: type,
      fromDate: fromDate,
      toDate: toDate,
      reason: reason,
      status: status ?? this.status,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      createdAt: createdAt,
    );
  }
}
