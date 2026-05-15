import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../presentation/providers/app_providers.dart';
import '../presentation/screens/auth/login_screen.dart';
import '../presentation/screens/auth/forgot_password_screen.dart';
import '../presentation/screens/auth/register_screen.dart';
import '../presentation/screens/auth/account_setup_screen.dart';
import '../presentation/screens/employee/home/home_screen.dart';
import '../presentation/screens/employee/attendance/attendance_history_screen.dart';
import '../presentation/screens/employee/attendance/attendance_detail_screen.dart';
import '../presentation/screens/employee/face/face_registration_screen.dart';
import '../presentation/screens/employee/face/check_in_screen.dart';
import '../presentation/screens/employee/face/check_out_screen.dart';
import '../presentation/screens/employee/leave/leave_request_screen.dart';
import '../presentation/screens/employee/leave/leave_history_screen.dart';
import '../presentation/screens/employee/payroll/payroll_summary_screen.dart';
import '../presentation/screens/employee/payroll/payroll_detail_screen.dart';
import '../presentation/screens/employee/profile/profile_screen.dart';
import '../presentation/screens/admin/dashboard/admin_dashboard_screen.dart';
import '../presentation/screens/admin/employees/employee_list_screen.dart';
import '../presentation/screens/admin/employees/employee_form_screen.dart';
import '../presentation/screens/admin/attendance/admin_attendance_screen.dart';
import '../presentation/screens/admin/attendance/attendance_correction_screen.dart';
import '../presentation/screens/admin/payroll/admin_payroll_screen.dart';
import '../presentation/screens/admin/settings/company_settings_screen.dart';
import '../presentation/screens/admin/settings/wifi_config_screen.dart';
import '../presentation/screens/admin/reports/reports_screen.dart';
import '../presentation/screens/splash_screen.dart';
import '../presentation/screens/employee/notifications/notifications_screen.dart';

// Notifier that triggers GoRouter redirect re-evaluation without recreating the router
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, __) => notifyListeners());
    ref.listen(currentUserStreamProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final isLoggedIn = authState.maybeWhen(data: (v) => v, orElse: () => null) != null;
      final isAuthLoading = authState.isLoading;

      final loc = state.matchedLocation;
      final onSplash = loc == '/splash';
      final onSetup = loc == '/setup';
      final onAuthPage = loc == '/login' || loc == '/forgot-password' || loc == '/register' || onSplash;

      // Still loading auth — stay on splash
      if (isAuthLoading && onSplash) return null;

      // Not logged in → go to login (unless already on auth pages)
      if (!isLoggedIn && !onAuthPage && !onSetup) return '/login';
      if (!isLoggedIn && onSetup) return '/login';

      // Logged in — check user profile
      if (isLoggedIn) {
        final userAsync = ref.read(currentUserStreamProvider);
        // Still loading — stay put, let each screen show its own loader
        if (userAsync.isLoading) return null;
        final currentUser = userAsync.maybeWhen(data: (v) => v, orElse: () => null);

        // No Firestore profile → first-time setup
        if (currentUser == null && !onSetup) return '/setup';

        // Has profile, on auth/setup page → go to home (mobile app = employees only)
        if (currentUser != null && (onAuthPage || onSetup)) return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const AccountSetupScreen()),

      // Employee routes
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/check-in', builder: (_, __) => const CheckInScreen()),
      GoRoute(path: '/check-out', builder: (_, __) => const CheckOutScreen()),
      GoRoute(path: '/face-registration', builder: (_, __) => const FaceRegistrationScreen()),
      GoRoute(path: '/attendance-history', builder: (_, __) => const AttendanceHistoryScreen()),
      GoRoute(
        path: '/attendance-detail/:id',
        builder: (_, state) => AttendanceDetailScreen(attendanceId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/leave-request', builder: (_, __) => const LeaveRequestScreen()),
      GoRoute(path: '/leave-history', builder: (_, __) => const LeaveHistoryScreen()),
      GoRoute(path: '/payroll', builder: (_, __) => const PayrollSummaryScreen()),
      GoRoute(
        path: '/payroll-detail/:id',
        builder: (_, state) => PayrollDetailScreen(payrollId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),

      // Admin routes
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/employees', builder: (_, __) => const EmployeeListScreen()),
      GoRoute(
        path: '/admin/employees/edit/:id',
        builder: (_, state) => EmployeeFormScreen(employeeId: state.pathParameters['id']),
      ),
      GoRoute(path: '/admin/employees/add', builder: (_, __) => const EmployeeFormScreen()),
      GoRoute(path: '/admin/attendance', builder: (_, __) => const AdminAttendanceScreen()),
      GoRoute(
        path: '/admin/attendance/correct/:id',
        builder: (_, state) => AttendanceCorrectionScreen(attendanceId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/admin/payroll', builder: (_, __) => const AdminPayrollScreen()),
      GoRoute(path: '/admin/settings', builder: (_, __) => const CompanySettingsScreen()),
      GoRoute(path: '/admin/wifi-config', builder: (_, __) => const WifiConfigScreen()),
      GoRoute(path: '/admin/reports', builder: (_, __) => const ReportsScreen()),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
