import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/app_config.dart';
import '../../data/models/user_model.dart';
import '../../data/models/wifi_network_model.dart';

class UserRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  UserRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;
    return getUserById(firebaseUser.uid);
  }

  Future<UserModel?> getUserById(String uid) async {
    final doc = await _firestore.collection(AppConfig.colUsers).doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Stream<UserModel?> watchCurrentUser() {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return Stream.value(null);
    return _firestore
        .collection(AppConfig.colUsers)
        .doc(firebaseUser.uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromFirestore(doc) : null);
  }

  Future<List<UserModel>> getEmployeesByCompany(String companyId) async {
    final snapshot = await _firestore
        .collection(AppConfig.colUsers)
        .where('companyId', isEqualTo: companyId)
        .where('isActive', isEqualTo: true)
        .get();
    return snapshot.docs.map(UserModel.fromFirestore).toList();
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _firestore.collection(AppConfig.colUsers).doc(uid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<WifiNetworkModel>> getApprovedWifiNetworks(String companyId) async {
    final snapshot = await _firestore
        .collection(AppConfig.colWifiNetworks)
        .where('companyId', isEqualTo: companyId)
        .where('isActive', isEqualTo: true)
        .get();
    return snapshot.docs.map(WifiNetworkModel.fromFirestore).toList();
  }

  Future<Map<String, dynamic>?> getCompanySettings(String companyId) async {
    final doc = await _firestore
        .collection(AppConfig.colCompanies)
        .doc(companyId)
        .get();
    if (!doc.exists) return null;
    return doc.data();
  }
}
