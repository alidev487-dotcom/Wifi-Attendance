import 'package:cloud_firestore/cloud_firestore.dart';

class WifiNetworkModel {
  final String id;
  final String companyId;
  final String ssid;
  final String bssid;
  final String label;
  final bool isActive;
  final String addedBy;
  final DateTime createdAt;

  const WifiNetworkModel({
    required this.id,
    required this.companyId,
    required this.ssid,
    required this.bssid,
    required this.label,
    this.isActive = true,
    required this.addedBy,
    required this.createdAt,
  });

  factory WifiNetworkModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WifiNetworkModel(
      id: doc.id,
      companyId: data['companyId'] ?? '',
      ssid: data['ssid'] ?? '',
      bssid: data['bssid'] ?? '',
      label: data['label'] ?? '',
      isActive: data['isActive'] ?? true,
      addedBy: data['addedBy'] ?? '',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'companyId': companyId,
      'ssid': ssid,
      'bssid': bssid,
      'label': label,
      'isActive': isActive,
      'addedBy': addedBy,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
