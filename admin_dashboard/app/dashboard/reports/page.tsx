"use client";
import { useEffect, useState } from "react";
import { collection, query, where, getDocs } from "firebase/firestore";
import { db } from "@/lib/firebase";
import { AttendanceModel } from "@/lib/types";
import { format, eachDayOfInterval, parseISO } from "date-fns";
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
} from "recharts";

interface DayStat { date: string; present: number; absent: number; late: number; }

export default function ReportsPage() {
  const [startDate, setStartDate] = useState(
    format(new Date(new Date().getFullYear(), new Date().getMonth(), 1), "yyyy-MM-dd")
  );
  const [endDate, setEndDate] = useState(format(new Date(), "yyyy-MM-dd"));
  const [records, setRecords] = useState<AttendanceModel[]>([]);
  const [loading, setLoading] = useState(false);

  const load = async () => {
    setLoading(true);
    const snap = await getDocs(
      query(
        collection(db, "attendance"),
        where("date", ">=", startDate),
        where("date", "<=", endDate)
      )
    );
    setRecords(snap.docs.map((d) => ({ id: d.id, ...d.data() } as AttendanceModel)));
    setLoading(false);
  };

  useEffect(() => { load(); }, []);

  // Aggregate by day
  const byDay: Record<string, DayStat> = {};
  for (const r of records) {
    if (!byDay[r.date]) byDay[r.date] = { date: r.date, present: 0, absent: 0, late: 0 };
    if (r.status === "present") byDay[r.date].present++;
    else if (r.status === "late") { byDay[r.date].present++; byDay[r.date].late++; }
    else if (r.status === "absent") byDay[r.date].absent++;
  }
  const chartData = Object.values(byDay).sort((a, b) => a.date.localeCompare(b.date));

  const totalPresent = records.filter((r) => r.status === "present" || r.status === "late").length;
  const totalAbsent = records.filter((r) => r.status === "absent").length;
  const totalLate = records.filter((r) => r.status === "late").length;
  const avgHours = records.filter((r) => r.workingHours).reduce((s, r) => s + (r.workingHours ?? 0), 0) /
    (records.filter((r) => r.workingHours).length || 1);

  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-slate-900 mb-6">Reports</h1>

      {/* Date range */}
      <div className="flex gap-3 mb-6 flex-wrap">
        <div>
          <label className="text-xs font-medium text-slate-500">Start Date</label>
          <input type="date" value={startDate} onChange={(e) => setStartDate(e.target.value)}
            className="block mt-1 border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
        </div>
        <div>
          <label className="text-xs font-medium text-slate-500">End Date</label>
          <input type="date" value={endDate} onChange={(e) => setEndDate(e.target.value)}
            className="block mt-1 border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
        </div>
        <div className="flex items-end">
          <button onClick={load} className="bg-primary text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-primary-dark">
            Generate
          </button>
        </div>
      </div>

      {/* Summary */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
        {[
          { label: "Total Records", value: records.length, color: "text-slate-900" },
          { label: "Present Days", value: totalPresent, color: "text-green-600" },
          { label: "Absent Days", value: totalAbsent, color: "text-red-600" },
          { label: "Avg Hours/Day", value: avgHours.toFixed(1) + "h", color: "text-blue-600" },
        ].map((s) => (
          <div key={s.label} className="bg-white rounded-xl p-5 shadow-sm border border-slate-100">
            <p className={`text-3xl font-bold ${s.color}`}>{s.value}</p>
            <p className="text-sm text-slate-500 mt-1">{s.label}</p>
          </div>
        ))}
      </div>

      {/* Chart */}
      {loading ? (
        <div className="flex justify-center py-16"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary" /></div>
      ) : (
        <div className="bg-white rounded-xl p-6 shadow-sm border border-slate-100">
          <h2 className="text-base font-semibold mb-4">Daily Attendance</h2>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={chartData}>
              <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f5f9" />
              <XAxis dataKey="date" tick={{ fontSize: 10, fill: "#94a3b8" }} axisLine={false} tickLine={false}
                tickFormatter={(v) => format(parseISO(v), "MMM d")} />
              <YAxis tick={{ fontSize: 12, fill: "#94a3b8" }} axisLine={false} tickLine={false} />
              <Tooltip />
              <Legend />
              <Bar dataKey="present" name="Present" fill="#22C55E" radius={[4,4,0,0]} />
              <Bar dataKey="late" name="Late" fill="#EAB308" radius={[4,4,0,0]} />
              <Bar dataKey="absent" name="Absent" fill="#EF4444" radius={[4,4,0,0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}
    </div>
  );
}
