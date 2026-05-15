class AppStrings {
  // App
  static const String appName = 'WiFi Attendance';

  // Auth
  static const String login = 'Login';
  static const String logout = 'Logout';
  static const String email = 'Email';
  static const String password = 'Password';
  static const String forgotPassword = 'Forgot Password?';
  static const String resetPassword = 'Reset Password';
  static const String loginSuccess = 'Logged in successfully';

  // Attendance
  static const String checkIn = 'Check In';
  static const String checkOut = 'Check Out';
  static const String attendanceHistory = 'Attendance History';
  static const String todayStatus = 'Today\'s Status';
  static const String notCheckedIn = 'Not Checked In';
  static const String alreadyCheckedIn = 'Already Checked In';
  static const String alreadyCheckedOut = 'Already Checked Out';
  static const String autoCheckout = 'Auto Check-Out Recorded';

  // Validation errors
  static const String notOnCompanyWifi = 'Not connected to company Wi-Fi. Please connect and try again.';
  static const String outsideGeofence = 'You are outside the office boundary. Please be inside the office to check in.';
  static const String faceNotRecognized = 'Face not recognized. Please try again.';
  static const String livenessCheckFailed = 'Liveness check failed. Please look directly at the camera.';
  static const String locationPermissionRequired = 'Location permission is required for attendance.';
  static const String cameraPermissionRequired = 'Camera permission is required for face verification.';
  static const String noInternet = 'No internet connection. Please check your network.';

  // Face
  static const String faceRegistration = 'Face Registration';
  static const String faceVerification = 'Face Verification';
  static const String scanFace = 'Scan Your Face';
  static const String faceGuideText = 'Position your face within the oval and follow the prompts.';
  static const String blinkPrompt = 'Please blink your eyes';
  static const String smilePrompt = 'Please smile';
  static const String turnLeftPrompt = 'Turn your head slightly left';
  static const String turnRightPrompt = 'Turn your head slightly right';

  // Status
  static const String present = 'Present';
  static const String absent = 'Absent';
  static const String late = 'Late';
  static const String earlyOut = 'Early Out';
  static const String onLeave = 'On Leave';
  static const String halfDay = 'Half Day';
  static const String pending = 'Pending';
  static const String approved = 'Approved';
  static const String rejected = 'Rejected';

  // Leave
  static const String leaveRequest = 'Leave Request';
  static const String leaveHistory = 'Leave History';
  static const String leaveBalance = 'Leave Balance';
  static const String submitLeave = 'Submit Leave Request';

  // Payroll
  static const String payroll = 'Payroll';
  static const String salary = 'Salary';
  static const String netSalary = 'Net Salary';
  static const String basicSalary = 'Basic Salary';
  static const String deductions = 'Deductions';
  static const String allowances = 'Allowances';
  static const String overtime = 'Overtime';

  // Common
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String view = 'View';
  static const String approve = 'Approve';
  static const String reject = 'Reject';
  static const String export = 'Export';
  static const String loading = 'Loading...';
  static const String retry = 'Retry';
  static const String somethingWentWrong = 'Something went wrong. Please try again.';
}
