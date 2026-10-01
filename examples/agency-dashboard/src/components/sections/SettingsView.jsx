import { useMemo, useState } from "react";
import { Bell, Globe, ShieldCheck, SlidersHorizontal, Users } from "lucide-react";
import { Badge } from "../ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Select } from "../ui/select";

const copy = {
  tr: {
    title: "Ayarlar",
    subtitle: "Acente bazlı görünüm ve panel davranışlarını burada yönetebilirsiniz.",
    agencyScope: "Acente Kapsamı",
    allAgencies: "Tüm Acenteler",
    language: "Arayüz Dili",
    theme: "Tema",
    notifications: "Bildirimler",
    anomalyAlerts: "Anomali Uyarıları",
    employerAlerts: "İşveren Performans Uyarıları",
    dataAccess: "Veri Erişim Politikası",
    scopedUsers: "Kapsamdaki Öğrenci",
    avgPay: "Ort. Saatlik",
    roi: "ROI",
    enabled: "Açık",
    disabled: "Kapalı",
    themes: ["Açık Kurumsal", "Koyu Kurumsal"],
  },
  en: {
    title: "Settings",
    subtitle: "Manage agency-level scope and panel behavior from this screen.",
    agencyScope: "Agency Scope",
    allAgencies: "All Agencies",
    language: "Interface Language",
    theme: "Theme",
    notifications: "Notifications",
    anomalyAlerts: "Anomaly Alerts",
    employerAlerts: "Employer Performance Alerts",
    dataAccess: "Data Access Policy",
    scopedUsers: "Scoped Students",
    avgPay: "Avg Hourly",
    roi: "ROI",
    enabled: "Enabled",
    disabled: "Disabled",
    themes: ["Light Enterprise", "Dark Enterprise"],
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 2,
  }).format(value || 0);
}

export default function SettingsView({ lang = "tr", studentsData = [], currentUser }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [agencyScope, setAgencyScope] = useState("");
  const [themeChoice, setThemeChoice] = useState(t.themes[0]);
  const [anomalyAlerts, setAnomalyAlerts] = useState(true);
  const [employerAlerts, setEmployerAlerts] = useState(true);

  const agencies = useMemo(() => [...new Set(students.map((s) => s.agency))].sort(), [students]);

  const scoped = useMemo(
    () => (agencyScope ? students.filter((s) => s.agency === agencyScope) : students),
    [agencyScope, students]
  );

  const scopedStats = useMemo(() => {
    if (!scoped.length) {
      return { count: 0, avgPay: 0, roi: 0 };
    }
    const avgPay =
      scoped.reduce((sum, item) => sum + item.hourlyWage + item.tipsPerHour, 0) / scoped.length;
    const roi = scoped.filter((item) => item.recoveredFee).length / scoped.length;
    return { count: scoped.length, avgPay, roi };
  }, [scoped]);

  const switchClass = (enabled) =>
    `inline-flex h-7 w-12 items-center rounded-full p-1 transition ${
      enabled ? "bg-emerald-400" : "bg-slate-300"
    }`;

  const knobClass = (enabled) =>
    `h-5 w-5 rounded-full bg-white shadow transition ${enabled ? "translate-x-5" : "translate-x-0"}`;

  return (
    <div className="space-y-5">
      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="grid gap-4 pt-0 xl:grid-cols-12">
          <div className="xl:col-span-4 space-y-2">
            <p className="flex items-center gap-2 text-xs font-bold uppercase tracking-wide text-slate-500">
              <Users className="h-4 w-4" />
              {t.agencyScope}
            </p>
            <Select value={agencyScope} onChange={(e) => setAgencyScope(e.target.value)}>
              <option value="">{t.allAgencies}</option>
              {agencies.map((agency) => (
                <option key={agency} value={agency}>
                  {agency}
                </option>
              ))}
            </Select>
          </div>

          <div className="xl:col-span-4 space-y-2">
            <p className="flex items-center gap-2 text-xs font-bold uppercase tracking-wide text-slate-500">
              <Globe className="h-4 w-4" />
              {t.language}
            </p>
            <div className="rounded-2xl border border-slate-200 bg-slate-50 px-3 py-2 text-sm font-semibold text-slate-700">
              {lang.toUpperCase()}
            </div>
          </div>

          <div className="xl:col-span-4 space-y-2">
            <p className="flex items-center gap-2 text-xs font-bold uppercase tracking-wide text-slate-500">
              <SlidersHorizontal className="h-4 w-4" />
              {t.theme}
            </p>
            <Select value={themeChoice} onChange={(e) => setThemeChoice(e.target.value)}>
              {t.themes.map((theme) => (
                <option key={theme} value={theme}>
                  {theme}
                </option>
              ))}
            </Select>
          </div>
          <div className="xl:col-span-12 rounded-2xl border border-sky-200 bg-sky-50 px-4 py-3">
            <p className="text-xs font-bold uppercase tracking-wide text-sky-700">Agency Code</p>
            <p className="text-sm font-bold text-sky-800">{currentUser?.agencyCode || "-"}</p>
          </div>
        </CardContent>
      </Card>

      <div className="grid gap-4 xl:grid-cols-12">
        <Card className="xl:col-span-6">
          <CardHeader>
            <CardTitle>{t.notifications}</CardTitle>
          </CardHeader>
          <CardContent className="space-y-3 pt-0">
            <div className="flex items-center justify-between rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3">
              <p className="flex items-center gap-2 font-semibold text-slate-700">
                <Bell className="h-4 w-4" />
                {t.anomalyAlerts}
              </p>
              <button className={switchClass(anomalyAlerts)} onClick={() => setAnomalyAlerts((prev) => !prev)}>
                <span className={knobClass(anomalyAlerts)} />
              </button>
            </div>
            <div className="flex items-center justify-between rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3">
              <p className="flex items-center gap-2 font-semibold text-slate-700">
                <Bell className="h-4 w-4" />
                {t.employerAlerts}
              </p>
              <button className={switchClass(employerAlerts)} onClick={() => setEmployerAlerts((prev) => !prev)}>
                <span className={knobClass(employerAlerts)} />
              </button>
            </div>
            <div className="grid grid-cols-2 gap-3">
              <Badge tone={anomalyAlerts ? "success" : "neutral"}>
                {t.anomalyAlerts}: {anomalyAlerts ? t.enabled : t.disabled}
              </Badge>
              <Badge tone={employerAlerts ? "success" : "neutral"}>
                {t.employerAlerts}: {employerAlerts ? t.enabled : t.disabled}
              </Badge>
            </div>
          </CardContent>
        </Card>

        <Card className="xl:col-span-6">
          <CardHeader>
            <CardTitle>{t.dataAccess}</CardTitle>
          </CardHeader>
          <CardContent className="space-y-3 pt-0">
            <div className="rounded-2xl border border-sky-200 bg-sky-50 p-4">
              <p className="text-xs font-bold text-sky-700">{t.scopedUsers}</p>
              <p className="text-2xl font-extrabold text-sky-800">{scopedStats.count}</p>
            </div>
            <div className="rounded-2xl border border-amber-200 bg-amber-50 p-4">
              <p className="text-xs font-bold text-amber-700">{t.avgPay}</p>
              <p className="text-2xl font-extrabold text-amber-800">{money(scopedStats.avgPay)}</p>
            </div>
            <div className="rounded-2xl border border-emerald-200 bg-emerald-50 p-4">
              <p className="flex items-center gap-2 text-xs font-bold text-emerald-700">
                <ShieldCheck className="h-4 w-4" />
                {t.roi}
              </p>
              <p className="text-2xl font-extrabold text-emerald-800">
                {(scopedStats.roi * 100).toFixed(1)}%
              </p>
            </div>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
