class AppConfig {
  static const String appName = 'WiFi Attendance';
  static const String appVersion = '1.0.0';

  // Attendance rules
  static const int lateGracePeriodMinutes = 15;
  static const int autoCheckoutGracePeriodMinutes = 10;
  static const int presenceCheckIntervalMinutes = 5;
  static const int workStartHour = 9;
  static const int workStartMinute = 0;
  static const int workEndHour = 18;
  static const int workEndMinute = 0;

  // Geofence
  static const double defaultGeofenceRadiusMeters = 100.0;

  // Face verification
  static const double faceMatchThreshold = 0.75;
  static const int maxFaceRetries = 3;

  // Firebase collections
  static const String colCompanies = 'companies';
  static const String colUsers = 'users';
  static const String colAttendance = 'attendance';
  static const String colWifiNetworks = 'wifiNetworks';
  static const String colLeaveRequests = 'leaveRequests';
  static const String colPayroll = 'payroll';
  static const String colSalaryStructures = 'salaryStructures';
  static const String colAuditLogs = 'auditLogs';
  static const String colHolidays = 'holidays';
  static const String colNotifications = 'notifications';
}
