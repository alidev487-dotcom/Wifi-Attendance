"use client";
import { useEffect, useState } from "react";
import {
  collection, doc, getDocs, addDoc, updateDoc, deleteDoc, serverTimestamp,
} from "firebase/firestore";
import { db } from "@/lib/firebase";
import { WifiNetworkModel, CompanySettings } from "@/lib/types";
import toast from "react-hot-toast";

export default function SettingsPage() {
  const [wifiNetworks, setWifiNetworks] = useState<WifiNetworkModel[]>([]);
  const [settings, setSettings] = useState<CompanySettings>({
    workStartTime: "09:00",
    workEndTime: "18:00",
    lateGracePeriodMinutes: 15,
    geofenceEnabled: false,
    geofenceLat: 0,
    geofenceLng: 0,
    geofenceRadiusMeters: 100,
    autoCheckoutEnabled: true,
  });
  const [newWifi, setNewWifi] = useState({ name: "", ssid: "", bssid: "" });
  const [saving, setSaving] = useState(false);

  useEffect(() => { load(); }, []);

  const load = async () => {
    const wifiSnap = await getDocs(collection(db, "wifiNetworks"));
    setWifiNetworks(wifiSnap.docs.map((d) => ({ id: d.id, ...d.data() } as WifiNetworkModel)));

    const settingsSnap = await getDocs(collection(db, "settings"));
    if (!settingsSnap.empty) {
      setSettings(settingsSnap.docs[0].data() as CompanySettings);
    }
  };

  const saveSettings = async () => {
    setSaving(true);
    try {
      const settingsSnap = await getDocs(collection(db, "settings"));
      if (settingsSnap.empty) {
        await addDoc(collection(db, "settings"), { ...settings, updatedAt: serverTimestamp() });
      } else {
        await updateDoc(settingsSnap.docs[0].ref, { ...settings, updatedAt: serverTimestamp() });
      }
      toast.success("Settings saved");
    } catch {
      toast.error("Failed to save");
    } finally {
      setSaving(false);
    }
  };

  const addWifi = async () => {
    if (!newWifi.ssid) return;
    await addDoc(collection(db, "wifiNetworks"), {
      ...newWifi, companyId: "", isActive: true, createdAt: serverTimestamp(),
    });
    setNewWifi({ name: "", ssid: "", bssid: "" });
    toast.success("WiFi network added");
    load();
  };

  const removeWifi = async (id: string) => {
    await deleteDoc(doc(db, "wifiNetworks", id));
    toast.success("WiFi network removed");
    load();
  };

  const toggleWifi = async (n: WifiNetworkModel) => {
    await updateDoc(doc(db, "wifiNetworks", n.id), { isActive: !n.isActive });
    load();
  };

  return (
    <div className="p-6 space-y-6 max-w-2xl">
      <h1 className="text-2xl font-bold text-slate-900">Settings</h1>

      {/* Work Hours */}
      <div className="bg-white rounded-xl p-6 shadow-sm border border-slate-100">
        <h2 className="text-base font-semibold mb-4">Work Hours & Rules</h2>
        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="text-xs font-medium text-slate-600">Work Start Time</label>
            <input type="time" value={settings.workStartTime}
              onChange={(e) => setSettings((p) => ({ ...p, workStartTime: e.target.value }))}
              className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
          </div>
          <div>
            <label className="text-xs font-medium text-slate-600">Work End Time</label>
            <input type="time" value={settings.workEndTime}
              onChange={(e) => setSettings((p) => ({ ...p, workEndTime: e.target.value }))}
              className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
          </div>
          <div>
            <label className="text-xs font-medium text-slate-600">Late Grace Period (min)</label>
            <input type="number" value={settings.lateGracePeriodMinutes}
              onChange={(e) => setSettings((p) => ({ ...p, lateGracePeriodMinutes: Number(e.target.value) }))}
              className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
          </div>
          <div className="flex items-center gap-3 mt-5">
            <input type="checkbox" id="autoCheckout" checked={settings.autoCheckoutEnabled}
              onChange={(e) => setSettings((p) => ({ ...p, autoCheckoutEnabled: e.target.checked }))} />
            <label htmlFor="autoCheckout" className="text-sm text-slate-700">Auto Checkout at End of Day</label>
          </div>
        </div>

        {/* Geofence */}
        <div className="mt-4 pt-4 border-t border-slate-100">
          <div className="flex items-center gap-3 mb-3">
            <input type="checkbox" id="geofence" checked={settings.geofenceEnabled}
              onChange={(e) => setSettings((p) => ({ ...p, geofenceEnabled: e.target.checked }))} />
            <label htmlFor="geofence" className="text-sm font-medium text-slate-700">Enable Geofence</label>
          </div>
          {settings.geofenceEnabled && (
            <div className="grid grid-cols-3 gap-3">
              <div>
                <label className="text-xs font-medium text-slate-600">Latitude</label>
                <input type="number" step="any" value={settings.geofenceLat}
                  onChange={(e) => setSettings((p) => ({ ...p, geofenceLat: Number(e.target.value) }))}
                  className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
              </div>
              <div>
                <label className="text-xs font-medium text-slate-600">Longitude</label>
                <input type="number" step="any" value={settings.geofenceLng}
                  onChange={(e) => setSettings((p) => ({ ...p, geofenceLng: Number(e.target.value) }))}
                  className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
              </div>
              <div>
                <label className="text-xs font-medium text-slate-600">Radius (m)</label>
                <input type="number" value={settings.geofenceRadiusMeters}
                  onChange={(e) => setSettings((p) => ({ ...p, geofenceRadiusMeters: Number(e.target.value) }))}
                  className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary" />
              </div>
            </div>
          )}
        </div>

        <button onClick={saveSettings} disabled={saving}
          className="mt-5 bg-primary text-white px-5 py-2 rounded-lg text-sm font-medium hover:bg-primary-dark disabled:opacity-50">
          {saving ? "Saving…" : "Save Settings"}
        </button>
      </div>

      {/* WiFi Networks */}
      <div className="bg-white rounded-xl p-6 shadow-sm border border-slate-100">
        <h2 className="text-base font-semibold mb-4">Approved WiFi Networks</h2>

        <div className="space-y-2 mb-4">
          {wifiNetworks.map((n) => (
            <div key={n.id} className="flex items-center justify-between py-2 px-3 bg-slate-50 rounded-lg">
              <div>
                <p className="text-sm font-medium text-slate-800">{n.name || n.ssid}</p>
                <p className="text-xs text-slate-400">SSID: {n.ssid} | BSSID: {n.bssid || "—"}</p>
              </div>
              <div className="flex items-center gap-3">
                <button
                  onClick={() => toggleWifi(n)}
                  className={`relative inline-flex h-5 w-9 rounded-full transition-colors ${n.isActive ? "bg-primary" : "bg-slate-300"}`}
                >
                  <span className={`inline-block h-4 w-4 rounded-full bg-white shadow transform transition-transform mt-0.5 ${n.isActive ? "translate-x-4" : "translate-x-0.5"}`} />
                </button>
                <button onClick={() => removeWifi(n.id)} className="text-red-400 text-xs hover:underline">Remove</button>
              </div>
            </div>
          ))}
          {wifiNetworks.length === 0 && (
            <p className="text-sm text-slate-400 py-2">No WiFi networks configured</p>
          )}
        </div>

        {/* Add new */}
        <div className="grid grid-cols-3 gap-3 pt-4 border-t border-slate-100">
          {(["name", "ssid", "bssid"] as const).map((f) => (
            <div key={f}>
              <label className="text-xs font-medium text-slate-600 uppercase">{f}</label>
              <input
                value={newWifi[f]}
                onChange={(e) => setNewWifi((p) => ({ ...p, [f]: e.target.value }))}
                placeholder={f === "name" ? "Office WiFi" : f === "ssid" ? "OfficeNet" : "aa:bb:cc:dd:ee:ff"}
                className="mt-1 w-full border border-slate-200 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-primary"
              />
            </div>
          ))}
        </div>
        <button onClick={addWifi} disabled={!newWifi.ssid}
          className="mt-3 bg-primary text-white px-4 py-2 rounded-lg text-sm font-medium hover:bg-primary-dark disabled:opacity-50">
          + Add Network
        </button>
      </div>
    </div>
  );
}
