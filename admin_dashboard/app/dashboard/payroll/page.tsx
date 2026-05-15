"use client";
import { useEffect, useState } from "react";
import { collection, query, getDocs, doc, updateDoc, where } from "firebase/firestore";
import { db } from "@/lib/firebase";
import { useAuth } from "@/lib/auth-context";
import { PayrollModel } from "@/lib/types";
import { getFunctions, httpsCallable } from "firebase/functions";
import app from "@/lib/firebase";
import toast from "react-hot-toast";

const functions = getFunctions(app);
const calculatePayrollFn = httpsCallable(functions, "calculatePayroll");

export default function PayrollPage() {
  const { adminUser } = useAuth();
  const [payrolls, setPayrolls] = useState<PayrollModel[]>([]);
  const [loading, setLoading] = useState(true);
  const [generating, setGenerating] = useState(false);
  const [selectedMonth, setSelectedMonth] = useState(new Date().getMonth() + 1);
  const [selectedYear, setSelectedYear] = useState(new Date().getFullYear());

  useEffect(() => { load(); }, [selectedMonth, selectedYear]);

  const load = async () => {
    setLoading(true);
    const snap = await getDocs(
      query(
        collection(db, "payroll"),
        where("month", "==", selectedMonth),
        where("year", "==", selectedYear)
      )
    );
    setPayrolls(snap.docs.map((d) => ({ id: d.id, ...d.data() } as PayrollModel)));
    setLoading(false);
  };

  const generateAll = async () => {
    setGenerating(true);
    try {
      const usersSnap = await getDocs(
        query(collection(db, "users"), where("isActive", "==", true), where("role", "==", "employee"))
      );
      let done = 0;
      for (const u of usersSnap.docs) {
        try {
          await calculatePayrollFn({ userId: u.id, month: selectedMonth, year: selectedYear });
          done++;
        } catch {
          // skip users without salary structure
        }
      }
      toast.success(`Generated payroll for ${done} employees`);
      load();
    } catch {
      toast.error("Failed to generate payroll");
    } finally {
      setGenerating(false);
    }
  };

  const approve = async (p: PayrollModel) => {
    await updateDoc(doc(db, "payroll", p.id), {
      status: "approved",
      approvedBy: adminUser?.id,
    });
    toast.success("Payroll approved");
    load();
  };

  const markPaid = async (p: PayrollModel) => {
    await updateDoc(doc(db, "payroll", p.id), { status: "paid" });
    toast.success("Marked as paid");
    load();
  };

  const statusColor = (s: string) =>
    s === "paid" ? "bg-green-100 text-green-700"
    : s === "approved" ? "bg-blue-100 text-blue-700"
    : "bg-slate-100 text-slate-600";

  const months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"];
  const totalNet = payrolls.reduce((s, p) => s + p.netSalary, 0);

  return (
    <div className="p-6">
      <div className="flex items-center justify-between mb-6 flex-wrap gap-3">
        <h1 className="text-2xl font-bold text-slate-900">Payroll Management</h1>
        <div className="flex gap-2 items-center flex-wrap">
          <select
            value={selectedMonth}
            onChange={(e) => setSelectedMonth(Number(e.target.value))}
            className="border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
          >
            {months.map((m, i) => <option key={m} value={i + 1}>{m}</option>)}
          </select>
          <input
            type="number"
            value={selectedYear}
            onChange={(e) => setSelectedYear(Number(e.target.value))}
            className="border border-slate-200 rounded-lg px-3 py-2 text-sm w-24 focus:outline-none focus:ring-2 focus:ring-primary"
          />
          <button
            onClick={generateAll}
            disabled={generating}
            className="bg-primary text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-primary-dark disabled:opacity-50"
          >
            {generating ? "Generating…" : "Generate All"}
          </button>
        </div>
      </div>

      {/* Summary */}
      <div className="bg-primary rounded-xl p-5 text-white mb-5">
        <p className="text-sm opacity-80">Total Net Payroll — {months[selectedMonth - 1]} {selectedYear}</p>
        <p className="text-3xl font-bold mt-1">PKR {totalNet.toLocaleString()}</p>
        <p className="text-xs opacity-60 mt-1">{payrolls.length} employees</p>
      </div>

      <div className="bg-white rounded-xl shadow-sm border border-slate-100 overflow-x-auto">
        {loading ? (
          <div className="flex justify-center py-16"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary" /></div>
        ) : (
          <table className="w-full text-sm">
            <thead>
              <tr className="text-left text-slate-400 border-b border-slate-100">
                <th className="px-4 py-3 font-medium">Employee</th>
                <th className="px-4 py-3 font-medium">Basic</th>
                <th className="px-4 py-3 font-medium">Allowances</th>
                <th className="px-4 py-3 font-medium">Deductions</th>
                <th className="px-4 py-3 font-medium">Overtime</th>
                <th className="px-4 py-3 font-medium">Net</th>
                <th className="px-4 py-3 font-medium">Days P/A/L</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 font-medium">Actions</th>
              </tr>
            </thead>
            <tbody>
              {payrolls.map((p) => (
                <tr key={p.id} className="border-b border-slate-50 hover:bg-slate-50">
                  <td className="px-4 py-3 font-medium text-slate-800">{p.employeeName}</td>
                  <td className="px-4 py-3 text-slate-600">{p.earnedBasic.toLocaleString()}</td>
                  <td className="px-4 py-3 text-green-600">+{p.totalAllowances.toLocaleString()}</td>
                  <td className="px-4 py-3 text-red-500">-{(p.totalDeductions + p.latePenalty).toLocaleString()}</td>
                  <td className="px-4 py-3 text-blue-600">+{p.overtimePay.toFixed(0)}</td>
                  <td className="px-4 py-3 font-bold text-slate-900">{p.netSalary.toLocaleString()}</td>
                  <td className="px-4 py-3 text-slate-500">{p.presentDays}/{p.absentDays}/{p.leaveDays}</td>
                  <td className="px-4 py-3">
                    <span className={`px-2 py-0.5 rounded-full text-xs font-medium capitalize ${statusColor(p.status)}`}>{p.status}</span>
                  </td>
                  <td className="px-4 py-3 space-x-2">
                    {p.status === "draft" && (
                      <button onClick={() => approve(p)} className="text-primary text-xs hover:underline">Approve</button>
                    )}
                    {p.status === "approved" && (
                      <button onClick={() => markPaid(p)} className="text-green-600 text-xs hover:underline">Mark Paid</button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        {!loading && payrolls.length === 0 && (
          <p className="text-center text-slate-400 py-12">No payroll records. Click &quot;Generate All&quot; to create.</p>
        )}
      </div>
    </div>
  );
}
