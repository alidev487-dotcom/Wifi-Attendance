"use client";
import { useState, FormEvent } from "react";
import { useRouter } from "next/navigation";
import { useAuth } from "@/lib/auth-context";
import { doc, setDoc, serverTimestamp } from "firebase/firestore";
import { db } from "@/lib/firebase";
import toast from "react-hot-toast";

export default function LoginPage() {
  const { login, firebaseUser, adminUser, loading: authLoading } = useAuth();
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loading, setLoading] = useState(false);
  const [showSetup, setShowSetup] = useState(false);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setLoading(true);
    try {
      await login(email, password);
      // auth context will reload — redirect happens via useEffect below
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Login failed";
      toast.error(msg);
    } finally {
      setLoading(false);
    }
  };

  // After auth state resolves, redirect or show setup
  if (!authLoading && firebaseUser) {
    if (adminUser) {
      router.replace("/dashboard");
      return null;
    }
    // Logged in but no admin doc — show setup option
    if (!showSetup) setShowSetup(true);
  }

  const claimAdmin = async () => {
    if (!firebaseUser) return;
    setLoading(true);
    try {
      await setDoc(doc(db, "users", firebaseUser.uid), {
        id: firebaseUser.uid,
        companyId: "",
        name: firebaseUser.displayName || email.split("@")[0] || "Admin",
        email: firebaseUser.email ?? "",
        phone: "",
        role: "admin",
        department: "Management",
        designation: "System Administrator",
        employeeId: "ADM001",
        isActive: true,
        faceRegistered: false,
        faceImageUrl: "",
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
      toast.success("Admin account created! Redirecting…");
      window.location.href = "/dashboard";
    } catch (err) {
      console.error(err);
      toast.error("Failed to create admin account: " + (err instanceof Error ? err.message : String(err)));
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-primary to-primary-dark flex items-center justify-center p-4">
      <div className="bg-white rounded-2xl shadow-xl p-8 w-full max-w-sm">
        <div className="text-center mb-8">
          <div className="w-16 h-16 bg-primary rounded-2xl flex items-center justify-center mx-auto mb-4">
            <svg className="w-8 h-8 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2}
                d="M8.111 16.404a5.5 5.5 0 017.778 0M12 20h.01m-7.08-7.071c3.904-3.905 10.236-3.905 14.141 0M1.394 9.393c5.857-5.857 15.355-5.857 21.213 0" />
            </svg>
          </div>
          <h1 className="text-2xl font-bold text-slate-900">WiFi Attendance</h1>
          <p className="text-slate-500 text-sm mt-1">Admin Dashboard</p>
        </div>

        {showSetup ? (
          <div className="text-center space-y-4">
            <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
              <p className="text-sm text-amber-800 font-medium">No admin profile found</p>
              <p className="text-xs text-amber-600 mt-1">
                Logged in as <strong>{firebaseUser?.email}</strong>.<br />
                Click below to claim admin access (only works once).
              </p>
            </div>
            <button
              onClick={claimAdmin}
              disabled={loading}
              className="w-full bg-primary hover:bg-primary-dark text-white font-semibold py-2.5 rounded-lg transition-colors disabled:opacity-50"
            >
              {loading ? "Setting up…" : "Initialize Admin Account"}
            </button>
            <button
              onClick={() => { setShowSetup(false); }}
              className="w-full text-slate-500 text-sm hover:underline"
            >
              ← Back to login
            </button>
          </div>
        ) : (
          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-1">Email</label>
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full border border-slate-300 rounded-lg px-3 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary focus:border-transparent"
                placeholder="admin@company.com"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-1">Password</label>
              <input
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full border border-slate-300 rounded-lg px-3 py-2.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary focus:border-transparent"
                placeholder="••••••••"
              />
            </div>
            <button
              type="submit"
              disabled={loading}
              className="w-full bg-primary hover:bg-primary-dark text-white font-semibold py-2.5 rounded-lg transition-colors disabled:opacity-50"
            >
              {loading ? "Signing in…" : "Sign In"}
            </button>
          </form>
        )}
      </div>
    </div>
  );
}
