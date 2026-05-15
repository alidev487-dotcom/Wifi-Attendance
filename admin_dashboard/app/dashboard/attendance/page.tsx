"use client";
import { useEffect, useState } from "react";
import {
  collection, query, where, getDocs, doc, updateDoc, Timestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";
import { AttendanceModel } from "@/lib/types";
import { format, parseISO } from "date-fns";
import toast from "react-hot-toast";

const STATUS_COLORS: Record<string, string> = {
  present: "bg-green-100 text-green-700",
  late: "bg-yellow-100 text-yellow-700",
  absent: "bg-red-100 text-red-600",
  earlyOut: "bg-orange-100 text-orange-700",
  onLeave: "bg-purple-100 text-purple-700",
};

export default function AttendancePage() {
  const [date, setDate] = useState(format(new Date(), "yyyy-MM-dd"));
  const [records, setRecords] = useState<AttendanceModel[]>([]);
  const [loading, setLoading] = useState(false);
  const [editRecord, setEditRecord] = useState<AttendanceModel | null>(null);
  const [editNote, setEditNote] = useState("");

  useEffect(() => { load(); }, [date]);

  const load = async () => {
    setLoading(true);
    const snap = await getDocs(
      query(collection(db, "attendance"), where("date", "==", date))
    );
    setRecords(snap.docs.map((d) => {
      const data = d.data();
      return {
        ...data,
        id: d.id,
        checkInTime: data.checkInTime?.toDate(),
        checkOutTime: data.checkOutTime?.toDate(),
      } as AttendanceModel;
    }));
    setLoading(false);
  };

  const saveCorrection = async () => {
    if (!editRecord) return;
    try {
      await updateDoc(doc(db, "attendance", editRecord.id), {
        note: editNote,
        correctedAt: Timestamp.now(),
      });
      toast.success("Attendance note saved");
      setEditRecord(null);
      load();
    } catch {
      toast.error("Failed to save");
    }
  };

  const fmt = (d?: Date) => d ? format(d, "hh:mm a") : "—";

  return (
    <div className="p-6">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-bold text-slate-900">Attendance Monitor</h1>
        <input
          type="date"
          value={date}
          onChange={(e) => setDate(e.target.value)}
          className="border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
        />
      </div>

      {/* Summary pills */}
      {!loading && (
        <div className="flex gap-3 mb-5 flex-wrap">
          {Object.entries(STATUS_COLORS).map(([s, c]) => {
            const count = records.filter((r) => r.status === s).length;
            return (
              <span key={s} className={`px-3 py-1 rounded-full text-xs font-medium capitalize ${c}`}>
                {s}: {count}
              </span>
            );
          })}
          <span className="px-3 py-1 rounded-full text-xs font-medium bg-slate-100 text-slate-600">
            Total: {records.length}
          </span>
        </div>
      )}

      <div className="bg-white rounded-xl shadow-sm border border-slate-100 overflow-x-auto">
        {loading ? (
          <div className="flex justify-center py-16"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary" /></div>
        ) : (
          <table className="w-full text-sm">
            <thead>
              <tr className="text-left text-slate-400 border-b border-slate-100">
                <th className="px-4 py-3 font-medium">Employee</th>
                <th className="px-4 py-3 font-medium">Status</th>
                <th className="px-4 py-3 font-medium">Check In</th>
                <th className="px-4 py-3 font-medium">Check Out</th>
                <th className="px-4 py-3 font-medium">Hours</th>
                <th className="px-4 py-3 font-medium">WiFi</th>
                <th className="px-4 py-3 font-medium">Note</th>
                <th className="px-4 py-3 font-medium">Actions</th>
              </tr>
            </thead>
            <tbody>
              {records.map((r) => (
                <tr key={r.id} className="border-b border-slate-50 hover:bg-slate-50">
                  <td className="px-4 py-3 font-medium text-slate-800">{r.userId}</td>
                  <td className="px-4 py-3">
                    <span className={`px-2 py-0.5 rounded-full text-xs font-medium capitalize ${STATUS_COLORS[r.status] || ""}`}>
                      {r.status}
                    </span>
                  </td>
                  <td className="px-4 py-3 text-slate-600">{fmt(r.checkInTime)}</td>
                  <td className="px-4 py-3 text-slate-600">{fmt(r.checkOutTime)}</td>
                  <td className="px-4 py-3 text-slate-600">{r.workingHours?.toFixed(1) ?? "—"}h</td>
                  <td className="px-4 py-3 text-slate-500 text-xs">{r.wifiSSID || "—"}</td>
                  <td className="px-4 py-3 text-slate-400 text-xs max-w-[120px] truncate">{r.note || "—"}</td>
                  <td className="px-4 py-3">
                    <button
                      onClick={() => { setEditRecord(r); setEditNote(r.note || ""); }}
                      className="text-primary text-xs hover:underline"
                    >
                      Correct
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        {!loading && records.length === 0 && (
          <p className="text-center text-slate-400 py-12">No attendance records for {date}</p>
        )}
      </div>

      {/* Edit Modal */}
      {editRecord && (
        <div className="fixed inset-0 bg-black/40 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 w-full max-w-sm shadow-2xl">
            <h2 className="text-lg font-bold mb-4">Attendance Correction</h2>
            <p className="text-sm text-slate-600 mb-3">Employee: <strong>{editRecord.userId}</strong></p>
            <label className="text-xs font-medium text-slate-600">Correction Note</label>
            <textarea
              value={editNote}
              onChange={(e) => setEditNote(e.target.value)}
              rows={3}
              className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
            />
            <div className="flex gap-3 mt-4">
              <button onClick={() => setEditRecord(null)} className="flex-1 border border-slate-200 py-2 rounded-lg text-sm hover:bg-slate-50">Cancel</button>
              <button onClick={saveCorrection} className="flex-1 bg-primary text-white py-2 rounded-lg text-sm font-medium hover:bg-primary-dark">Save</button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
