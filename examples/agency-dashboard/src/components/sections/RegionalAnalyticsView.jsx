import { useMemo, useState } from "react";
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";
import { ComposableMap, Geographies, Geography } from "react-simple-maps";
import usGeoData from "us-atlas/states-10m.json";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Select } from "../ui/select";

const copy = {
  tr: {
    title: "Bölgesel Analiz",
    subtitle: "Eyalet ve şehir bazında kazanç, tip ve overtime kıyaslaması.",
    allAgencies: "Tüm Acenteler",
    allJobs: "Tüm Job Tipleri",
    stateTable: ["Eyalet", "Öğrenci", "Ort. Saatlik", "Ort. Tip", "Ort. OT"],
    cityChart: "Seçili Eyalette Şehir Karşılaştırması",
  },
  en: {
    title: "Regional Analytics",
    subtitle: "Compare earnings, tips, and overtime by state and city.",
    allAgencies: "All Agencies",
    allJobs: "All Job Types",
    stateTable: ["State", "Students", "Avg Hourly", "Avg Tip", "Avg OT"],
    cityChart: "City Comparison In Selected State",
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 2,
  }).format(value || 0);
}

function densityColor(value, maxValue) {
  if (!value) return "#dbeafe";
  const ratio = value / Math.max(maxValue, 1);
  if (ratio > 0.8) return "#2563eb";
  if (ratio > 0.6) return "#3b82f6";
  if (ratio > 0.4) return "#60a5fa";
  return "#93c5fd";
}

export default function RegionalAnalyticsView({ lang = "tr", studentsData = [] }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [selectedState, setSelectedState] = useState("");
  const [agencyFilter, setAgencyFilter] = useState("");
  const [jobFilter, setJobFilter] = useState("");

  const agencies = useMemo(() => [...new Set(students.map((s) => s.agency))].sort(), [students]);
  const jobs = useMemo(() => [...new Set(students.map((s) => s.jobType))].sort(), [students]);

  const scoped = useMemo(
    () =>
      students.filter((s) => {
        if (agencyFilter && s.agency !== agencyFilter) return false;
        if (jobFilter && s.jobType !== jobFilter) return false;
        return true;
      }),
    [agencyFilter, jobFilter]
  );

  const stateRows = useMemo(() => {
    const grouped = scoped.reduce((acc, student) => {
      if (!acc[student.state]) {
        acc[student.state] = {
          state: student.state,
          count: 0,
          hourly: 0,
          tips: 0,
          overtime: 0,
        };
      }
      acc[student.state].count += 1;
      acc[student.state].hourly += student.hourlyWage;
      acc[student.state].tips += student.tipsPerHour;
      acc[student.state].overtime += student.overtimeHours;
      return acc;
    }, {});

    return Object.values(grouped)
      .map((row) => ({
        state: row.state,
        students: row.count,
        avgHourly: row.hourly / row.count,
        avgTips: row.tips / row.count,
        avgOvertime: row.overtime / row.count,
      }))
      .sort((a, b) => b.students - a.students);
  }, [scoped]);

  const stateMap = useMemo(() => new Map(stateRows.map((s) => [s.state, s])), [stateRows]);
  const maxState = Math.max(...stateRows.map((s) => s.students), 1);

  const cityRows = useMemo(() => {
    const rows = selectedState ? scoped.filter((s) => s.state === selectedState) : [];
    const grouped = rows.reduce((acc, student) => {
      if (!acc[student.city]) {
        acc[student.city] = { city: student.city, count: 0, avgPay: 0 };
      }
      acc[student.city].count += 1;
      acc[student.city].avgPay += student.hourlyWage + student.tipsPerHour;
      return acc;
    }, {});
    return Object.values(grouped)
      .map((item) => ({
        city: item.city,
        avgPay: item.avgPay / item.count,
      }))
      .sort((a, b) => b.avgPay - a.avgPay);
  }, [scoped, selectedState]);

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
            <Select value={jobFilter} onChange={(e) => setJobFilter(e.target.value)}>
              <option value="">{t.allJobs}</option>
              {jobs.map((job) => (
                <option key={job} value={job}>
                  {job}
                </option>
              ))}
            </Select>
          </div>
        </CardContent>
      </Card>

      <div className="grid gap-4 xl:grid-cols-12">
        <Card className="xl:col-span-7">
          <CardHeader>
            <CardTitle>{t.title}</CardTitle>
          </CardHeader>
          <CardContent className="pt-0">
            <div className="overflow-hidden rounded-2xl border border-slate-200 bg-slate-50 p-2">
              <ComposableMap projection="geoAlbersUsa" width={900} height={520}>
                <Geographies geography={usGeoData}>
                  {({ geographies }) =>
                    geographies.map((geo) => {
                      const name = geo.properties.name;
                      const row = stateMap.get(name);
                      return (
                        <Geography
                          key={geo.rsmKey}
                          geography={geo}
                          onClick={() => setSelectedState((prev) => (prev === name ? "" : name))}
                          style={{
                            default: {
                              fill: densityColor(row?.students, maxState),
                              stroke: selectedState === name ? "#1d4ed8" : "#ffffff",
                              strokeWidth: selectedState === name ? 2.5 : 1.1,
                            },
                            hover: {
                              fill: "#60a5fa",
                              stroke: "#1d4ed8",
                              strokeWidth: 1.5,
                            },
                            pressed: { outline: "none" },
                          }}
                        />
                      );
                    })
                  }
                </Geographies>
              </ComposableMap>
            </div>
          </CardContent>
        </Card>

        <Card className="xl:col-span-5">
          <CardHeader>
            <CardTitle>{t.cityChart}</CardTitle>
          </CardHeader>
          <CardContent className="h-[360px] pt-0">
            {selectedState ? (
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={cityRows}>
                  <CartesianGrid strokeDasharray="4 4" stroke="#dbe5f0" />
                  <XAxis dataKey="city" tick={{ fill: "#64748b", fontSize: 11 }} />
                  <YAxis tick={{ fill: "#64748b", fontSize: 11 }} />
                  <Tooltip />
                  <Bar dataKey="avgPay" fill="#2563eb" radius={[8, 8, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            ) : (
              <div className="flex h-full items-center justify-center rounded-2xl border border-dashed border-slate-300 bg-slate-50 text-slate-500">
                {lang === "tr" ? "Şehir grafiği için haritadan eyalet seçin." : "Select a state on the map to view city chart."}
              </div>
            )}
          </CardContent>
        </Card>
      </div>

      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="scrollbar-thin overflow-x-auto rounded-2xl border border-slate-200">
            <table className="min-w-full text-left text-sm">
              <thead className="bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
                <tr>
                  {t.stateTable.map((header) => (
                    <th key={header} className="px-3 py-2">
                      {header}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {stateRows.map((row) => (
                  <tr key={row.state} className="border-t border-slate-100 hover:bg-slate-50">
                    <td className="px-3 py-3 font-bold text-slate-800">{row.state}</td>
                    <td className="px-3 py-3">{row.students}</td>
                    <td className="px-3 py-3">{money(row.avgHourly)}</td>
                    <td className="px-3 py-3">{money(row.avgTips)}</td>
                    <td className="px-3 py-3">{row.avgOvertime.toFixed(1)} h</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
