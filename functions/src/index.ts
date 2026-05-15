import * as admin from "firebase-admin";
import * as functions from "firebase-functions";

admin.initializeApp();
const db = admin.firestore();

// ─────────────────────────────────────────────
// Types
// ─────────────────────────────────────────────
interface SalaryStructure {
  basicSalary: number;
  allowances: Record<string, number>;
  deductions: Record<string, number>;
}

interface AttendanceRecord {
  userId: string;
  date: string; // YYYY-MM-DD
  status: string; // present | late | absent | earlyOut | onLeave
  checkInTime?: admin.firestore.Timestamp;
  checkOutTime?: admin.firestore.Timestamp;
  workingHours?: number;
  isLate?: boolean;
  isEarlyCheckout?: boolean;
}

// ─────────────────────────────────────────────
// 1. Calculate & Generate Payroll (HTTP Callable)
// ─────────────────────────────────────────────
export const calculatePayroll = functions.https.onCall(
  async (data: { companyId: string; userId: string; month: number; year: number }, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Authentication required.");
    }

    const { companyId, userId, month, year } = data;

    // Check caller is admin or HR
    const callerSnap = await db.collection("companies").doc(companyId).collection("users").doc(context.auth.uid).get();
    const caller = callerSnap.data();
    if (!caller || (!caller.isAdmin && !caller.isHR)) {
      throw new functions.https.HttpsError("permission-denied", "Only admins and HR can generate payroll.");
    }

    // Get user
    const userSnap = await db.collection("companies").doc(companyId).collection("users").doc(userId).get();
    if (!userSnap.exists) {
      throw new functions.https.HttpsError("not-found", "User not found.");
    }
    const user = userSnap.data()!;

    // Get salary structure
    const salarySnap = await db
      .collection("companies")
      .doc(companyId)
      .collection("salaryStructures")
      .doc(userId)
      .get();
    if (!salarySnap.exists) {
      throw new functions.https.HttpsError("not-found", "Salary structure not found for user.");
    }
    const salary = salarySnap.data() as SalaryStructure;

    // Get attendance for the month
    const startDate = `${year}-${String(month).padStart(2, "0")}-01`;
    const endDate = new Date(year, month, 0);
    const endDateStr = `${year}-${String(month).padStart(2, "0")}-${String(endDate.getDate()).padStart(2, "0")}`;

    const attendanceSnap = await db
      .collection("companies")
      .doc(companyId)
      .collection("attendance")
      .where("userId", "==", userId)
      .where("date", ">=", startDate)
      .where("date", "<=", endDateStr)
      .get();

    const attendanceRecords = attendanceSnap.docs.map((d) => d.data() as AttendanceRecord);

    // Calculate working days in month (Mon-Fri only)
    const totalWorkingDays = _countWorkingDays(year, month);
    let presentDays = 0;
    let lateDays = 0;
    let absentDays = 0;
    let leaveDays = 0;
    let totalOvertimeHours = 0;

    for (const rec of attendanceRecords) {
      if (rec.status === "present") presentDays++;
      else if (rec.status === "late") {
        presentDays++;
        lateDays++;
      } else if (rec.status === "absent") absentDays++;
      else if (rec.status === "onLeave") leaveDays++;

      if (rec.workingHours && rec.workingHours > 9) {
        totalOvertimeHours += rec.workingHours - 9;
      }
    }

    // Basic salary computation (per working day)
    const dailyRate = salary.basicSalary / totalWorkingDays;
    const earnedBasic = dailyRate * (presentDays + leaveDays);

    // Sum allowances and deductions
    const totalAllowances = Object.values(salary.allowances || {}).reduce((s, v) => s + v, 0);
    const totalDeductions = Object.values(salary.deductions || {}).reduce((s, v) => s + v, 0);

    // Late penalty: 0.5% of basic salary per late day
    const latePenalty = lateDays * (salary.basicSalary * 0.005);

    // Overtime: 1.5x hourly rate (assuming 26 working days, 8h/day)
    const hourlyRate = salary.basicSalary / (26 * 8);
    const overtimePay = totalOvertimeHours * hourlyRate * 1.5;

    const grossSalary = earnedBasic + totalAllowances + overtimePay;
    const netSalary = grossSalary - totalDeductions - latePenalty;

    // Write payroll document
    const payrollId = `${userId}_${year}_${String(month).padStart(2, "0")}`;
    const payrollData = {
      id: payrollId,
      userId,
      companyId,
      employeeName: user.name,
      month,
      year,
      basicSalary: salary.basicSalary,
      earnedBasic,
      allowances: salary.allowances || {},
      deductions: salary.deductions || {},
      totalAllowances,
      totalDeductions,
      latePenalty,
      overtimePay,
      totalOvertimeHours,
      grossSalary,
      netSalary,
      presentDays,
      absentDays,
      lateDays,
      leaveDays,
      totalWorkingDays,
      status: "draft",
      generatedAt: admin.firestore.FieldValue.serverTimestamp(),
      generatedBy: context.auth.uid,
    };

    await db.collection("companies").doc(companyId).collection("payroll").doc(payrollId).set(payrollData);

    return { success: true, payrollId, netSalary };
  }
);

// ─────────────────────────────────────────────
// 2. Server-side Attendance Validation (HTTP Callable)
// ─────────────────────────────────────────────
export const validateAttendanceCheckIn = functions.https.onCall(
  async (
    data: {
      companyId: string;
      userId: string;
      ssid: string;
      bssid: string;
      latitude: number;
      longitude: number;
    },
    context
  ) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Authentication required.");
    }

    const { companyId, userId, ssid, bssid, latitude, longitude } = data;

    // Only the user themselves can validate their check-in
    if (context.auth.uid !== userId) {
      throw new functions.https.HttpsError("permission-denied", "Cannot validate check-in for another user.");
    }

    // Get approved WiFi networks
    const wifiSnap = await db.collection("companies").doc(companyId).collection("wifiNetworks").get();
    const approvedNetworks = wifiSnap.docs.map((d) => d.data());

    const isApprovedWifi = approvedNetworks.some(
      (n) => (n.ssid === ssid && n.bssid === bssid) || n.ssid === ssid
    );

    // Get company geofence settings
    const settingsSnap = await db.collection("companies").doc(companyId).collection("settings").doc("general").get();
    const settings = settingsSnap.data();
    let isInGeofence = false;
    if (settings?.geofenceEnabled && settings.geofenceLat && settings.geofenceLng) {
      const dist = _haversineDistanceMeters(latitude, longitude, settings.geofenceLat, settings.geofenceLng);
      isInGeofence = dist <= (settings.geofenceRadiusMeters || 100);
    }

    // Check for existing check-in today
    const today = new Date().toISOString().split("T")[0];
    const existingSnap = await db
      .collection("companies")
      .doc(companyId)
      .collection("attendance")
      .where("userId", "==", userId)
      .where("date", "==", today)
      .limit(1)
      .get();

    if (!existingSnap.empty) {
      throw new functions.https.HttpsError("already-exists", "Already checked in today.");
    }

    if (!isApprovedWifi && !isInGeofence) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "Not connected to approved WiFi or inside company geofence."
      );
    }

    return { valid: true, isApprovedWifi, isInGeofence };
  }
);

// ─────────────────────────────────────────────
// 3. End-of-Day Auto Checkout (Scheduled — 8 PM daily)
// ─────────────────────────────────────────────
export const endOfDayAutoCheckout = functions.pubsub
  .schedule("0 20 * * *")
  .timeZone("Asia/Karachi")
  .onRun(async (_context) => {
    const today = new Date().toISOString().split("T")[0];

    // Find all attendance records checked in today but NOT checked out
    const companiesSnap = await db.collection("companies").get();

    for (const companyDoc of companiesSnap.docs) {
      const uncheckedSnap = await db
        .collection("companies")
        .doc(companyDoc.id)
        .collection("attendance")
        .where("date", "==", today)
        .where("checkOutTime", "==", null)
        .get();

      const batch = db.batch();
      const checkoutTime = admin.firestore.Timestamp.now();

      for (const doc of uncheckedSnap.docs) {
        const data = doc.data();
        const checkIn = data.checkInTime as admin.firestore.Timestamp;
        const checkInDate = checkIn.toDate();
        const hoursWorked = (checkoutTime.toMillis() - checkIn.toMillis()) / (1000 * 60 * 60);

        // Determine if early checkout (before 6 PM = 18:00)
        const checkoutDate = checkoutTime.toDate();
        const isEarlyCheckout = checkoutDate.getHours() < 18;

        batch.update(doc.ref, {
          checkOutTime: checkoutTime,
          workingHours: parseFloat(hoursWorked.toFixed(2)),
          isAutoCheckout: true,
          isEarlyCheckout,
          checkOutNote: "Auto checkout by system at end of work day",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        functions.logger.log(`Auto checkout: ${data.userId} on ${today}, worked ${hoursWorked.toFixed(2)}h`);
        // Suppress unused variable warning
        void checkInDate;
      }

      await batch.commit();
      functions.logger.log(`Auto checkout complete for company ${companyDoc.id}: ${uncheckedSnap.size} records`);
    }
  });

// ─────────────────────────────────────────────
// 4. New Employee Setup (Firestore Trigger)
// ─────────────────────────────────────────────
export const onNewEmployee = functions.firestore
  .document("companies/{companyId}/users/{userId}")
  .onCreate(async (snap, context) => {
    const user = snap.data();
    const { companyId, userId } = context.params;

    // Create default salary structure
    const defaultSalary: SalaryStructure = {
      basicSalary: 0,
      allowances: { transport: 0, medical: 0 },
      deductions: { tax: 0, providentFund: 0 },
    };

    await db
      .collection("companies")
      .doc(companyId)
      .collection("salaryStructures")
      .doc(userId)
      .set(defaultSalary);

    functions.logger.log(`Default salary structure created for new employee ${user.name} (${userId})`);
  });

// ─────────────────────────────────────────────
// 5. Approve / Reject Leave Request (HTTP Callable)
// ─────────────────────────────────────────────
export const updateLeaveRequest = functions.https.onCall(
  async (
    data: { companyId: string; leaveId: string; action: "approved" | "rejected"; reason?: string },
    context
  ) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Authentication required.");
    }

    const { companyId, leaveId, action, reason } = data;

    const callerSnap = await db.collection("companies").doc(companyId).collection("users").doc(context.auth.uid).get();
    const caller = callerSnap.data();
    if (!caller || (!caller.isAdmin && !caller.isHR)) {
      throw new functions.https.HttpsError("permission-denied", "Only admins and HR can approve/reject leave.");
    }

    await db
      .collection("companies")
      .doc(companyId)
      .collection("leaveRequests")
      .doc(leaveId)
      .update({
        status: action,
        reviewedBy: context.auth.uid,
        reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
        reviewNote: reason || "",
      });

    return { success: true };
  }
);

// ─────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────
function _countWorkingDays(year: number, month: number): number {
  const daysInMonth = new Date(year, month, 0).getDate();
  let count = 0;
  for (let d = 1; d <= daysInMonth; d++) {
    const day = new Date(year, month - 1, d).getDay();
    if (day !== 0 && day !== 6) count++; // exclude Sun, Sat
  }
  return count;
}

function _haversineDistanceMeters(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371000;
  const dLat = ((lat2 - lat1) * Math.PI) / 180;
  const dLon = ((lon2 - lon1) * Math.PI) / 180;
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((lat1 * Math.PI) / 180) * Math.cos((lat2 * Math.PI) / 180) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}
