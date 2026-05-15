import 'package:cloud_firestore/cloud_firestore.dart';

class PayrollModel {
  final String id;
  final String userId;
  final String companyId;
  final String month; // YYYY-MM
  final double basicSalary;
  final Map<String, double> allowances;
  final double grossSalary;
  final int totalWorkingDays;
  final int presentDays;
  final int absentDays;
  final int lateDays;
  final int earlyOutDays;
  final int approvedLeaveDays;
  final double lateDeductionAmount;
  final double absentDeductionAmount;
  final double earlyOutDeductionAmount;
  final double otherDeductions;
  final double overtimeHours;
  final double overtimeAmount;
  final double netSalary;
  final String status; // draft | approved | paid
  final String generatedBy;
  final DateTime generatedAt;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime? paidAt;

  const PayrollModel({
    required this.id,
    required this.userId,
    required this.companyId,
    required this.month,
    required this.basicSalary,
    required this.allowances,
    required this.grossSalary,
    required this.totalWorkingDays,
    required this.presentDays,
    required this.absentDays,
    required this.lateDays,
    required this.earlyOutDays,
    required this.approvedLeaveDays,
    required this.lateDeductionAmount,
    required this.absentDeductionAmount,
    required this.earlyOutDeductionAmount,
    required this.otherDeductions,
    required this.overtimeHours,
    required this.overtimeAmount,
    required this.netSalary,
    this.status = 'draft',
    required this.generatedBy,
    required this.generatedAt,
    this.approvedBy,
    this.approvedAt,
    this.paidAt,
  });

  double get totalDeductions =>
      lateDeductionAmount + absentDeductionAmount + earlyOutDeductionAmount + otherDeductions;

  factory PayrollModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PayrollModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      companyId: data['companyId'] ?? '',
      month: data['month'] ?? '',
      basicSalary: (data['basicSalary'] ?? 0).toDouble(),
      allowances: Map<String, double>.from(
        (data['allowances'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        ),
      ),
      grossSalary: (data['grossSalary'] ?? 0).toDouble(),
      totalWorkingDays: data['totalWorkingDays'] ?? 0,
      presentDays: data['presentDays'] ?? 0,
      absentDays: data['absentDays'] ?? 0,
      lateDays: data['lateDays'] ?? 0,
      earlyOutDays: data['earlyOutDays'] ?? 0,
      approvedLeaveDays: data['approvedLeaveDays'] ?? 0,
      lateDeductionAmount: (data['lateDeductionAmount'] ?? 0).toDouble(),
      absentDeductionAmount: (data['absentDeductionAmount'] ?? 0).toDouble(),
      earlyOutDeductionAmount: (data['earlyOutDeductionAmount'] ?? 0).toDouble(),
      otherDeductions: (data['otherDeductions'] ?? 0).toDouble(),
      overtimeHours: (data['overtimeHours'] ?? 0).toDouble(),
      overtimeAmount: (data['overtimeAmount'] ?? 0).toDouble(),
      netSalary: (data['netSalary'] ?? 0).toDouble(),
      status: data['status'] ?? 'draft',
      generatedBy: data['generatedBy'] ?? '',
      generatedAt: data['generatedAt'] != null
          ? (data['generatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      approvedBy: data['approvedBy'],
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
      paidAt: (data['paidAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'companyId': companyId,
      'month': month,
      'basicSalary': basicSalary,
      'allowances': allowances,
      'grossSalary': grossSalary,
      'totalWorkingDays': totalWorkingDays,
      'presentDays': presentDays,
      'absentDays': absentDays,
      'lateDays': lateDays,
      'earlyOutDays': earlyOutDays,
      'approvedLeaveDays': approvedLeaveDays,
      'lateDeductionAmount': lateDeductionAmount,
      'absentDeductionAmount': absentDeductionAmount,
      'earlyOutDeductionAmount': earlyOutDeductionAmount,
      'otherDeductions': otherDeductions,
      'overtimeHours': overtimeHours,
      'overtimeAmount': overtimeAmount,
      'netSalary': netSalary,
      'status': status,
      'generatedBy': generatedBy,
      'generatedAt': FieldValue.serverTimestamp(),
      'approvedBy': approvedBy,
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
    };
  }
}
