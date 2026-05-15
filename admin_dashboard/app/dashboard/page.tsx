"use client";
import { useEffect, useState } from "react";
import { collection, query, where, getDocs } from "firebase/firestore";
import { db } from "@/lib/firebase";
import { format } from "date-fns";
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Cell,
} from "recharts";

interface KPI {
  label: string;
  value: string | number;
  sub?: string;
  icon: React.ReactNode;
  cardBg: string;
  borderColor: string;
  iconBg: string;
  circleBg: string;
  subBadge?: string;
}

interface ChartPoint {
  day: string;
  present: number;
  absent: number;
  late: number;
}

export default function DashboardPage() {
  const [kpis, setKpis] = useState<KPI[]>([]);
  const [chartData, setChartData] = useState<ChartPoint[]>([]);
  const [loading, setLoading] = useState(true);
  const today = format(new Date(), "yyyy-MM-dd");

  useEffect(() => {
    loadDashboard();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const loadDashboard = async () => {
    setLoading(true);
    try {
      // Total employees
      const usersSnap = await getDocs(
        query(collection(db, "users"), where("isActive", "==", true), where("role", "==", "employee"))
      );
      const totalEmployees = usersSnap.size;

      // Today's attendance
      const todaySnap = await getDocs(
        query(collection(db, "attendance"), where("date", "==", today))
      );

      let presentCount = 0, lateCount = 0, absentCount = 0;
      todaySnap.docs.forEach((d) => {
        const s = d.data().status;
        if (s === "present") presentCount++;
        else if (s === "late") { presentCount++; lateCount++; }
        else if (s === "absent") absentCount++;
      });
      const notCheckedIn = totalEmployees - todaySnap.size;

      // Pending leave requests
      const leaveSnap = await getDocs(
        query(collection(db, "leaveRequests"), where("status", "==", "pending"))
      );

      setKpis([
        {
          label: "Total Employees",
          value: totalEmployees,
          icon: (
            <svg xmlns="http://www.w3.org/2000/svg" className="w-5 h-5 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
              <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/>
              <circle cx="9" cy="7" r="4"/>
              <path d="M23 21v-2a4 4 0 0 0-3-3.87"/>
              <path d="M16 3.13a4 4 0 0 1 0 7.75"/>
            </svg>
          ),
          cardBg: "bg-gradient-to-br from-blue-50 to-indigo-100/70",
          borderColor: "border-blue-100",
          iconBg: "bg-blue-500",
          circleBg: "bg-blue-400",
        },
        {
          label: "Present Today",
          value: presentCount,
          sub: lateCount > 0 ? `${lateCount} late` : undefined,
          icon: (
            <svg xmlns="http://www.w3.org/2000/svg" className="w-5 h-5 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
              <polyline points="20 6 9 17 4 12"/>
            </svg>
          ),
          cardBg: "bg-gradient-to-br from-emerald-50 to-green-100/70",
          borderColor: "border-emerald-100",
          iconBg: "bg-emerald-500",
          circleBg: "bg-emerald-400",
          subBadge: "bg-amber-100 text-amber-700",
        },
        {
          label: "Absent / Not In",
          value: absentCount + notCheckedIn,
          icon: (
            <svg xmlns="http://www.w3.org/2000/svg" className="w-5 h-5 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
              <line x1="18" y1="6" x2="6" y2="18"/>
              <line x1="6" y1="6" x2="18" y2="18"/>
            </svg>
          ),
          cardBg: "bg-gradient-to-br from-red-50 to-rose-100/70",
          borderColor: "border-red-100",
          iconBg: "bg-red-500",
          circleBg: "bg-red-400",
        },
        {
          label: "Pending Leaves",
          value: leaveSnap.size,
          icon: (
            <svg xmlns="http://www.w3.org/2000/svg" className="w-5 h-5 text-white" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
              <rect x="3" y="4" width="18" height="18" rx="2" ry="2"/>
              <line x1="16" y1="2" x2="16" y2="6"/>
              <line x1="8" y1="2" x2="8" y2="6"/>
              <line x1="3" y1="10" x2="21" y2="10"/>
            </svg>
          ),
          cardBg: "bg-gradient-to-br from-amber-50 to-yellow-100/70",
          borderColor: "border-amber-100",
          iconBg: "bg-amber-500",
          circleBg: "bg-amber-400",
        },
      ]);

      // Last 7 days chart
      const chartPoints: ChartPoint[] = [];
      for (let i = 6; i >= 0; i--) {
        const d = new Date();
        d.setDate(d.getDate() - i);
        const dateStr = format(d, "yyyy-MM-dd");
        const snap = await getDocs(
          query(collection(db, "attendance"), where("date", "==", dateStr))
        );
        let p = 0, a = 0, l = 0;
        snap.docs.forEach((doc) => {
          const s = doc.data().status;
          if (s === "present") p++;
          else if (s === "late") { p++; l++; }
          else if (s === "absent") a++;
        });
        chartPoints.push({ day: format(d, "EEE"), present: p, absent: a, late: l });
      }
      setChartData(chartPoints);
    } finally {
      setLoading(false);
    }
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-full">
        <div className="animate-spin rounded-full h-10 w-10 border-b-2 border-primary" />
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-6 space-y-4 sm:space-y-6">
      <div className="flex items-center justify-between">
        <h1 className="text-xl sm:text-2xl font-bold text-slate-900">Dashboard</h1>
        <span className="hidden sm:block text-sm text-slate-500">{format(new Date(), "EEEE, MMMM d, yyyy")}</span>
        <span className="sm:hidden text-xs text-slate-500">{format(new Date(), "MMM d, yyyy")}</span>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
        {kpis.map((k) => (
          <div key={k.label} className={`relative overflow-hidden rounded-2xl p-4 sm:p-5 ${k.cardBg} border ${k.borderColor} shadow-sm`}>
            {/* decorative background circle */}
            <div className={`absolute -top-6 -right-6 w-28 h-28 sm:w-32 sm:h-32 rounded-full ${k.circleBg} opacity-15`} />
            <div className={`relative w-9 h-9 sm:w-11 sm:h-11 ${k.iconBg} rounded-xl flex items-center justify-center mb-3 sm:mb-4 shadow-md`}>
              <span className="scale-90 sm:scale-100">{k.icon}</span>
            </div>
            <p className="text-2xl sm:text-3xl font-bold text-slate-900 tracking-tight">{k.value}</p>
            <p className="text-xs sm:text-sm font-semibold text-slate-600 mt-1 leading-tight">{k.label}</p>
            {k.sub && (
              <span className={`inline-block mt-1.5 sm:mt-2 text-xs font-medium px-2 py-0.5 rounded-full ${k.subBadge ?? "bg-white/60 text-slate-500"}`}>
                {k.sub}
              </span>
            )}
          </div>
        ))}
      </div>

      {/* Chart */}
      <div className="bg-white rounded-xl p-4 sm:p-6 shadow-sm border border-slate-100">
        <h2 className="text-sm sm:text-base font-semibold text-slate-800 mb-3 sm:mb-4">Last 7 Days Attendance</h2>
        <ResponsiveContainer width="100%" height={200} minHeight={160}>
          <BarChart data={chartData} barSize={14}>
            <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f5f9" />
            <XAxis dataKey="day" tick={{ fontSize: 12, fill: "#94a3b8" }} axisLine={false} tickLine={false} />
            <YAxis tick={{ fontSize: 12, fill: "#94a3b8" }} axisLine={false} tickLine={false} />
            <Tooltip />
            <Bar dataKey="present" name="Present" fill="#22C55E" radius={[4, 4, 0, 0]} />
            <Bar dataKey="late" name="Late" fill="#EAB308" radius={[4, 4, 0, 0]} />
            <Bar dataKey="absent" name="Absent" fill="#EF4444" radius={[4, 4, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
}
