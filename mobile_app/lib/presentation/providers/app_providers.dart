import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/user_repository.dart';
import '../../core/services/wifi_service.dart';
import '../../core/services/location_service.dart';
import '../../data/repositories/attendance_repository.dart';

// Core service providers
final wifiServiceProvider = Provider<WifiService>((ref) => WifiService());
final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

// Repository providers
final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository());
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(
    wifiService: ref.read(wifiServiceProvider),
    locationService: ref.read(locationServiceProvider),
  );
});

// Auth state provider
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// Current user provider
final currentUserProvider = FutureProvider<UserModel?>((ref) async {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) async {
      if (user == null) return null;
      return ref.read(userRepositoryProvider).getCurrentUser();
    },
    loading: () => null,
    error: (_, __) => null,
  );
});

// Current user stream provider — re-evaluates when auth state changes
final currentUserStreamProvider = StreamProvider<UserModel?>((ref) {
  final authUser = ref.watch(authStateProvider).maybeWhen(data: (v) => v, orElse: () => null);
  if (authUser == null) return Stream.value(null);
  return ref.read(userRepositoryProvider).watchCurrentUser();
});

// Approved WiFi networks provider
final approvedWifiNetworksProvider = FutureProvider.family<List<dynamic>, String>(
  (ref, companyId) async {
    return ref.read(userRepositoryProvider).getApprovedWifiNetworks(companyId);
  },
);

// Company settings provider
final companySettingsProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, companyId) async {
    return ref.read(userRepositoryProvider).getCompanySettings(companyId);
  },
);

// Today's attendance stream
final todayAttendanceProvider = StreamProvider.family<dynamic, String>(
  (ref, userId) {
    return ref.read(attendanceRepositoryProvider).watchTodayAttendance(userId);
  },
);
