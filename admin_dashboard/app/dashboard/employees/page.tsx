"use client";
import { useEffect, useRef, useState } from "react";
import {
  collection, getDocs, doc, updateDoc, addDoc, serverTimestamp,
} from "firebase/firestore";
import { ref as storageRef, uploadBytes, getDownloadURL } from "firebase/storage";
import { db, storage } from "@/lib/firebase";
import { UserModel } from "@/lib/types";
import toast from "react-hot-toast";
import Image from "next/image";

type FormState = {
  name: string; email: string; phone: string; department: string;
  designation: string; employeeId: string; role: 'admin' | 'hr' | 'employee';
};

export default function EmployeesPage() {
  const [employees, setEmployees] = useState<UserModel[]>([]);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);
  const [saving, setSaving] = useState(false);
  const [editTarget, setEditTarget] = useState<UserModel | null>(null);
  const [form, setForm] = useState<FormState>({
    name: "", email: "", phone: "", department: "", designation: "", employeeId: "",
    role: "employee",
  });
  const [faceFile, setFaceFile] = useState<File | null>(null);
  const [facePreview, setFacePreview] = useState<string | null>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);

  useEffect(() => { load(); }, []);

  const load = async () => {
    setLoading(true);
    const snap = await getDocs(collection(db, "users"));
    setEmployees(snap.docs.map((d) => ({ id: d.id, ...d.data() } as UserModel)));
    setLoading(false);
  };

  const filtered = employees.filter((e) =>
    e.name.toLowerCase().includes(search.toLowerCase()) ||
    e.email.toLowerCase().includes(search.toLowerCase()) ||
    (e.department || "").toLowerCase().includes(search.toLowerCase())
  );

  const resetFace = () => {
    setFaceFile(null);
    setFacePreview(null);
    if (fileInputRef.current) fileInputRef.current.value = "";
  };

  const openAdd = () => {
    setEditTarget(null);
    setForm({ name: "", email: "", phone: "", department: "", designation: "", employeeId: "", role: "employee" });
    resetFace();
    setShowForm(true);
  };

  const openEdit = (u: UserModel) => {
    setEditTarget(u);
    setForm({
      name: u.name, email: u.email, phone: u.phone || "", department: u.department || "",
      designation: u.designation || "", employeeId: u.employeeId || "",
      role: u.role || "employee",
    });
    setFaceFile(null);
    setFacePreview(u.faceImageUrl ?? null);
    setShowForm(true);
  };

  const onFacePick = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith("image/")) { toast.error("Please select an image file"); return; }
    if (file.size > 5 * 1024 * 1024) { toast.error("Image must be under 5 MB"); return; }
    setFaceFile(file);
    setFacePreview(URL.createObjectURL(file));
  };

  const save = async () => {
    if (!form.name.trim() || !form.email.trim()) {
      toast.error("Name and email are required");
      return;
    }
    setSaving(true);
    try {
      let faceUpdates: Record<string, unknown> = {};

      const uploadFace = async (userId: string) => {
        if (!faceFile) return;
        const path = `faceRegistrations/${userId}/face_${Date.now()}.jpg`;
        const fileRef = storageRef(storage, path);
        await uploadBytes(fileRef, faceFile, { contentType: faceFile.type });
        const url = await getDownloadURL(fileRef);
        faceUpdates = {
          faceRegistered: true,
          faceImageUrl: url,
          faceEmbeddingRef: `faceRegistrations/${userId}/`,
          updatedAt: serverTimestamp(),
        };
      };

      if (editTarget) {
        await uploadFace(editTarget.id);
        await updateDoc(doc(db, "users", editTarget.id), { ...form, ...faceUpdates });
        toast.success("Employee updated");
      } else {
        const docRef = await addDoc(collection(db, "users"), {
          ...form, companyId: "", isActive: true,
          faceRegistered: false, createdAt: serverTimestamp(),
        });
        await uploadFace(docRef.id);
        if (Object.keys(faceUpdates).length > 0) {
          await updateDoc(doc(db, "users", docRef.id), faceUpdates);
        }
        toast.success("Employee added");
      }
      setShowForm(false);
      load();
    } catch (err) {
      console.error(err);
      toast.error("Failed to save");
    } finally {
      setSaving(false);
    }
  };

  const deactivate = async (u: UserModel) => {
    await updateDoc(doc(db, "users", u.id), { isActive: !u.isActive });
    toast.success(u.isActive ? "Employee deactivated" : "Employee reactivated");
    load();
  };

  const roleColor = (role: string) =>
    role === "admin" ? "bg-purple-100 text-purple-700" :
    role === "hr" ? "bg-blue-100 text-blue-700" : "bg-slate-100 text-slate-600";

  return (
    <div className="p-6">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-bold text-slate-900">Employees</h1>
        <button onClick={openAdd} className="bg-primary text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-primary-dark transition-colors">
          + Add Employee
        </button>
      </div>

      <div className="bg-white rounded-xl shadow-sm border border-slate-100">
        <div className="p-4 border-b border-slate-100">
          <input
            value={search} onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by name, email or department…"
            className="w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
          />
        </div>

        {loading ? (
          <div className="flex justify-center py-16"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary" /></div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="text-left text-slate-400 border-b border-slate-100">
                  <th className="px-4 py-3 font-medium">Name</th>
                  <th className="px-4 py-3 font-medium">Department</th>
                  <th className="px-4 py-3 font-medium">Role</th>
                  <th className="px-4 py-3 font-medium">Face</th>
                  <th className="px-4 py-3 font-medium">Status</th>
                  <th className="px-4 py-3 font-medium">Actions</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map((e) => (
                  <tr key={e.id} className="border-b border-slate-50 hover:bg-slate-50">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        {e.faceImageUrl ? (
                          <Image
                            src={e.faceImageUrl} alt={e.name}
                            width={32} height={32}
                            className="w-8 h-8 rounded-full object-cover ring-2 ring-green-200 flex-shrink-0"
                          />
                        ) : (
                          <div className="w-8 h-8 rounded-full bg-slate-100 flex items-center justify-center flex-shrink-0">
                            <svg className="w-4 h-4 text-slate-400" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                              <path strokeLinecap="round" strokeLinejoin="round" d="M15.75 6a3.75 3.75 0 11-7.5 0 3.75 3.75 0 017.5 0zM4.501 20.118a7.5 7.5 0 0114.998 0A17.933 17.933 0 0112 21.75c-2.676 0-5.216-.584-7.499-1.632z" />
                            </svg>
                          </div>
                        )}
                        <div>
                          <p className="font-medium text-slate-800">{e.name}</p>
                          <p className="text-xs text-slate-400">{e.email}</p>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3 text-slate-600">{e.department || "—"}</td>
                    <td className="px-4 py-3">
                      <span className={`px-2 py-0.5 rounded-full text-xs font-medium ${roleColor(e.role)}`}>
                        {e.role === "admin" ? "Admin" : e.role === "hr" ? "HR" : "Employee"}
                      </span>
                    </td>
                    <td className="px-4 py-3">
                      <span className={`px-2 py-0.5 rounded-full text-xs ${e.faceRegistered ? "bg-green-100 text-green-700" : "bg-red-100 text-red-600"}`}>
                        {e.faceRegistered ? "Registered" : "Pending"}
                      </span>
                    </td>
                    <td className="px-4 py-3">
                      <span className={`px-2 py-0.5 rounded-full text-xs ${e.isActive ? "bg-green-100 text-green-700" : "bg-slate-100 text-slate-500"}`}>
                        {e.isActive ? "Active" : "Inactive"}
                      </span>
                    </td>
                    <td className="px-4 py-3 space-x-2">
                      <button onClick={() => openEdit(e)} className="text-primary text-xs hover:underline">Edit</button>
                      <button onClick={() => deactivate(e)} className="text-slate-400 text-xs hover:underline">
                        {e.isActive ? "Deactivate" : "Reactivate"}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {filtered.length === 0 && (
              <p className="text-center text-slate-400 py-12">No employees found</p>
            )}
          </div>
        )}
      </div>

      {/* Add/Edit Modal */}
      {showForm && (
        <div className="fixed inset-0 bg-black/40 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-2xl p-6 w-full max-w-md shadow-2xl max-h-[90vh] overflow-y-auto">
            <h2 className="text-lg font-bold mb-4">{editTarget ? "Edit Employee" : "Add Employee"}</h2>
            <div className="space-y-3">
              {(["name", "email", "phone", "department", "designation", "employeeId"] as const).map((f) => (
                <div key={f}>
                  <label className="text-xs font-medium text-slate-600 capitalize">{f}</label>
                  <input
                    value={form[f]}
                    onChange={(e) => setForm((p) => ({ ...p, [f]: e.target.value }))}
                    className="mt-0.5 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
                  />
                </div>
              ))}
              <div>
                <label className="text-xs font-medium text-slate-600">Role</label>
                <select
                  value={form.role}
                  onChange={(e) => setForm((p) => ({ ...p, role: e.target.value as FormState["role"] }))}
                  className="mt-0.5 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
                >
                  <option value="employee">Employee</option>
                  <option value="hr">HR</option>
                  <option value="admin">Admin</option>
                </select>
              </div>

              {/* Face Photo Upload */}
              <div>
                <label className="text-xs font-medium text-slate-600">Face Photo <span className="text-slate-400 font-normal">(for face recognition)</span></label>
                <div
                  onClick={() => fileInputRef.current?.click()}
                  className="mt-1 relative cursor-pointer group"
                >
                  {facePreview ? (
                    <div className="relative w-full h-44 rounded-xl overflow-hidden border-2 border-primary/40 bg-slate-50">
                      <Image src={facePreview} alt="Face preview" fill className="object-cover" />
                      <div className="absolute inset-0 bg-black/0 group-hover:bg-black/30 transition-colors flex items-center justify-center">
                        <span className="opacity-0 group-hover:opacity-100 text-white text-xs font-medium bg-black/50 px-3 py-1.5 rounded-full transition-opacity">
                          Change photo
                        </span>
                      </div>
                    </div>
                  ) : (
                    <div className="w-full h-36 rounded-xl border-2 border-dashed border-slate-200 bg-slate-50 group-hover:border-primary/50 group-hover:bg-primary/5 transition-colors flex flex-col items-center justify-center gap-2">
                      <div className="w-10 h-10 rounded-full bg-slate-100 group-hover:bg-primary/10 flex items-center justify-center transition-colors">
                        <svg className="w-5 h-5 text-slate-400 group-hover:text-primary transition-colors" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={1.5}>
                          <path strokeLinecap="round" strokeLinejoin="round" d="M6.827 6.175A2.31 2.31 0 015.186 7.23c-.38.054-.757.112-1.134.175C2.999 7.58 2.25 8.507 2.25 9.574V18a2.25 2.25 0 002.25 2.25h15A2.25 2.25 0 0021.75 18V9.574c0-1.067-.75-1.994-1.802-2.169a47.865 47.865 0 00-1.134-.175 2.31 2.31 0 01-1.64-1.055l-.822-1.316a2.192 2.192 0 00-1.736-1.039 48.774 48.774 0 00-5.232 0 2.192 2.192 0 00-1.736 1.039l-.821 1.316z" />
                          <path strokeLinecap="round" strokeLinejoin="round" d="M16.5 12.75a4.5 4.5 0 11-9 0 4.5 4.5 0 019 0zM18.75 10.5h.008v.008h-.008V10.5z" />
                        </svg>
                      </div>
                      <p className="text-xs text-slate-500 font-medium">Click to upload face photo</p>
                      <p className="text-xs text-slate-400">JPG, PNG — max 5 MB · clear frontal shot</p>
                    </div>
                  )}
                </div>
                <input
                  ref={fileInputRef}
                  type="file"
                  accept="image/jpeg,image/png,image/webp"
                  className="hidden"
                  onChange={onFacePick}
                />
                {facePreview && (
                  <button
                    type="button"
                    onClick={(e) => { e.stopPropagation(); resetFace(); }}
                    className="mt-1.5 text-xs text-red-500 hover:text-red-700 font-medium"
                  >
                    Remove photo
                  </button>
                )}
                <p className="mt-1 text-xs text-slate-400">
                  Upload a clear frontal face photo. The mobile app will use it for attendance verification.
                </p>
              </div>
            </div>

            <div className="flex gap-3 mt-5">
              <button
                onClick={() => setShowForm(false)}
                disabled={saving}
                className="flex-1 border border-slate-200 py-2 rounded-lg text-sm hover:bg-slate-50 disabled:opacity-50"
              >
                Cancel
              </button>
              <button
                onClick={save}
                disabled={saving}
                className="flex-1 bg-primary text-white py-2 rounded-lg text-sm font-medium hover:bg-primary-dark disabled:opacity-60 flex items-center justify-center gap-2"
              >
                {saving && <span className="w-4 h-4 border-2 border-white/40 border-t-white rounded-full animate-spin" />}
                {saving ? (faceFile ? "Uploading…" : "Saving…") : "Save"}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

