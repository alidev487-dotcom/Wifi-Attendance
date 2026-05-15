export interface UserModel {
  id: string;
  companyId: string;
  name: string;
  email: string;
  phone?: string;
  department?: string;
  designation?: string;
  employeeId?: string;
  role: 'admin' | 'hr' | 'employee';
  isActive: boolean;
  faceRegistered: boolean;
  faceImageUrl?: string;
  joinDate?: string;
  createdAt?: Date;
}

export interface AttendanceModel {
  id: string;
  userId: string;
  companyId: string;
  date: string;
  status: "present" | "late" | "absent" | "earlyOut" | "onLeave";
  checkInTime?: Date;
  checkOutTime?: Date;
  workingHours?: number;
  isLate?: boolean;
  isEarlyCheckout?: boolean;
  wifiSSID?: string;
  latitude?: number;
  longitude?: number;
  checkInFaceUrl?: string;
  checkOutFaceUrl?: string;
  note?: string;
}

export interface LeaveRequestModel {
  id: string;
  userId: string;
  companyId: string;
  employeeName: string;
  leaveType: "annual" | "sick" | "emergency" | "unpaid" | "other";
  startDate: string;
  endDate: string;
  days: number;
  reason: string;
  status: "pending" | "approved" | "rejected";
  reviewedBy?: string;
  reviewNote?: string;
  createdAt?: Date;
}

export interface PayrollModel {
  id: string;
  userId: string;
  companyId: string;
  employeeName: string;
  month: number;
  year: number;
  basicSalary: number;
  earnedBasic: number;
  allowances: Record<string, number>;
  deductions: Record<string, number>;
  totalAllowances: number;
  totalDeductions: number;
  latePenalty: number;
  overtimePay: number;
  grossSalary: number;
  netSalary: number;
  presentDays: number;
  absentDays: number;
  lateDays: number;
  leaveDays: number;
  totalWorkingDays: number;
  status: "draft" | "approved" | "paid";
  generatedAt?: Date;
}

export interface WifiNetworkModel {
  id: string;
  companyId: string;
  ssid: string;
  bssid: string;
  name: string;
  isActive: boolean;
}

export interface CompanySettings {
  workStartTime: string;
  workEndTime: string;
  lateGracePeriodMinutes: number;
  geofenceEnabled: boolean;
  geofenceLat?: number;
  geofenceLng?: number;
  geofenceRadiusMeters?: number;
  autoCheckoutEnabled: boolean;
}
