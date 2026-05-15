import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String companyId;
  final String name;
  final String email;
  final String? phone;
  final String role; // admin | hr | employee
  final String? department;
  final String? designation;
  final String employeeId;
  final DateTime joiningDate;
  final bool isActive;
  final bool faceRegistered;
  final String? faceImageUrl;
  final String? faceEmbeddingRef;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.companyId,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.department,
    this.designation,
    required this.employeeId,
    required this.joiningDate,
    this.isActive = true,
    this.faceRegistered = false,
    this.faceImageUrl,
    this.faceEmbeddingRef,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isHR => role == 'hr';
  bool get isEmployee => role == 'employee';

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel(
      id: doc.id,
      companyId: (data['companyId'] as String?) ?? '',
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: data['phone'] as String?,
      role: (data['role'] as String?) ?? 'employee',
      department: data['department'] as String?,
      designation: data['designation'] as String?,
      employeeId: (data['employeeId'] as String?) ?? '',
      joiningDate: data['joiningDate'] != null
          ? (data['joiningDate'] as Timestamp).toDate()
          : DateTime.now(),
      isActive: (data['isActive'] as bool?) ?? true,
      faceRegistered: (data['faceRegistered'] as bool?) ?? false,
      faceImageUrl: (data['faceImageUrl'] as String?)?.isEmpty == true ? null : data['faceImageUrl'] as String?,
      faceEmbeddingRef: (data['faceEmbeddingRef'] as String?)?.isEmpty == true ? null : data['faceEmbeddingRef'] as String?,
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
      'companyId': companyId,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'department': department,
      'designation': designation,
      'employeeId': employeeId,
      'joiningDate': Timestamp.fromDate(joiningDate),
      'isActive': isActive,
      'faceRegistered': faceRegistered,
      'faceImageUrl': faceImageUrl,
      'faceEmbeddingRef': faceEmbeddingRef,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserModel copyWith({
    String? name,
    String? phone,
    String? role,
    String? department,
    String? designation,
    bool? isActive,
    bool? faceRegistered,
    String? faceImageUrl,
    String? faceEmbeddingRef,
  }) {
    return UserModel(
      id: id,
      companyId: companyId,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      employeeId: employeeId,
      joiningDate: joiningDate,
      isActive: isActive ?? this.isActive,
      faceRegistered: faceRegistered ?? this.faceRegistered,
      faceImageUrl: faceImageUrl ?? this.faceImageUrl,
      faceEmbeddingRef: faceEmbeddingRef ?? this.faceEmbeddingRef,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
