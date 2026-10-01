import { useMemo, useState } from "react";
import { AlertTriangle, Sparkles } from "lucide-react";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Select } from "../ui/select";

const copy = {
  tr: {
    title: "AI İçgörüler",
    subtitle: "Sentetik veri üzerinde riskli durumları ve fırsatları otomatik işaretler.",
    allAgencies: "Tüm Acenteler",
    allStates: "Tüm Eyaletler",
    redFlags: "Kırmızı Bayraklar",
    successStories: "Başarı Hikayeleri",
    opportunities: "Önerilen Fırsatlar",
    noRisk: "Bu filtrelerde kritik risk görünmüyor.",
  },
  en: {
    title: "AI Insights",
    subtitle: "Automatically flags risk cases and opportunities on synthetic data.",
    allAgencies: "All Agencies",
    allStates: "All States",
    redFlags: "Red Flags",
    successStories: "Success Stories",
    opportunities: "Suggested Opportunities",
    noRisk: "No critical risk found for these filters.",
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 0,
  }).format(value || 0);
}

export default function AIInsightsView({ lang = "tr", studentsData = [] }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [agencyFilter, setAgencyFilter] = useState("");
  const [stateFilter, setStateFilter] = useState("");

  const agencies = useMemo(() => [...new Set(students.map((s) => s.agency))].sort(), [students]);
  const states = useMemo(() => [...new Set(students.map((s) => s.state))].sort(), [students]);

  const scoped = useMemo(
    () =>
      students.filter((student) => {
        if (agencyFilter && student.agency !== agencyFilter) return false;
        if (stateFilter && student.state !== stateFilter) return false;
        return true;
      }),
    [agencyFilter, stateFilter]
  );

  const redFlags = useMemo(
    () =>
      scoped
        .filter(
          (s) =>
            s.weeklyHours < 25 ||
            s.actualHours < s.contractedHours * 0.72 ||
            (s.totalEarnings < s.programFee * 0.4 && s.weeklyHours < 30)
        )
        .sort(
          (a, b) =>
            a.actualHours / Math.max(a.contractedHours, 1) -
            b.actualHours / Math.max(b.contractedHours, 1)
        )
        .slice(0, 8),
    [scoped]
  );

  const successStories = useMemo(
    () => [...scoped].sort((a, b) => b.totalEarnings - a.totalEarnings).slice(0, 8),
    [scoped]
  );

  const opportunities = useMemo(() => {
    const grouped = scoped.reduce((acc, student) => {
      if (!acc[student.jobType]) {
        acc[student.jobType] = {
          jobType: student.jobType,
          count: 0,
          pay: 0,
          tips: 0,
          overtime: 0,
        };
      }
      acc[student.jobType].count += 1;
      acc[student.jobType].pay += student.hourlyWage;
      acc[student.jobType].tips += student.tipsPerHour;
      acc[student.jobType].overtime += student.overtimeHours;
      return acc;
    }, {});

    return Object.values(grouped)
      .map((item) => ({
        jobType: item.jobType,
        avgPay: (item.pay + item.tips) / item.count,
        avgOvertime: item.overtime / item.count,
      }))
      .sort((a, b) => b.avgPay - a.avgPay)
      .slice(0, 5);
  }, [scoped]);

  return (
    <div className="space-y-5">
      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="grid gap-3 sm:grid-cols-2">
            <Select value={agencyFilter} onChange={(e) => setAgencyFilter(e.target.value)}>
              <option value="">{t.allAgencies}</option>
              {agencies.map((agency) => (
                <option key={agency} value={agency}>
                  {agency}
                </option>
              ))}
            </Select>
            <Select value={stateFilter} onChange={(e) => setStateFilter(e.target.value)}>
              <option value="">{t.allStates}</option>
              {states.map((state) => (
                <option key={state} value={state}>
                  {state}
                </option>
              ))}
            </Select>
          </div>
        </CardContent>
      </Card>

      <div className="grid gap-4 xl:grid-cols-12">
        <Card className="xl:col-span-6">
          <CardHeader>
            <CardTitle>{t.redFlags}</CardTitle>
          </CardHeader>
          <CardContent className="space-y-2 pt-0">
            {redFlags.length ? (
              redFlags.map((student) => (
                <div key={student.id} className="rounded-2xl border border-rose-200 bg-rose-50 p-3">
                  <p className="flex items-center gap-2 font-bold text-rose-700">
                    <AlertTriangle className="h-4 w-4" />
                    {student.name}
                  </p>
                  <p className="text-xs text-slate-600">
                    {student.city}, {student.state} • {student.jobType} •{" "}
                    {student.actualHours.toFixed(1)} / {student.contractedHours.toFixed(1)} h
                  </p>
                </div>
              ))
            ) : (
              <div className="rounded-2xl border border-dashed border-slate-300 bg-slate-50 p-8 text-center text-slate-500">
                {t.noRisk}
              </div>
            )}
          </CardContent>
        </Card>

        <Card className="xl:col-span-6">
          <CardHeader>
            <CardTitle>{t.successStories}</CardTitle>
          </CardHeader>
          <CardContent className="space-y-2 pt-0">
            {successStories.map((student) => (
              <div key={student.id} className="rounded-2xl border border-emerald-200 bg-emerald-50 p-3">
                <p className="flex items-center gap-2 font-bold text-emerald-700">
                  <Sparkles className="h-4 w-4" />
                  {student.name}
                </p>
                <p className="text-xs text-slate-600">
                  {student.city}, {student.state} • {student.jobType} • {money(student.totalEarnings)}
                </p>
              </div>
            ))}
          </CardContent>
        </Card>
      </div>

      <Card>
        <CardHeader>
          <CardTitle>{t.opportunities}</CardTitle>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-5">
            {opportunities.map((item) => (
              <Card key={item.jobType} className="border-none bg-sky-100 shadow-none">
                <CardContent className="py-4">
                  <p className="text-xs font-bold text-slate-500">{item.jobType}</p>
                  <p className="text-2xl font-extrabold text-slate-800">{money(item.avgPay)}</p>
                  <p className="text-xs font-semibold text-slate-600">
                    {lang === "tr" ? "Ort. OT" : "Avg OT"}: {item.avgOvertime.toFixed(1)} h
                  </p>
                </CardContent>
              </Card>
            ))}
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
