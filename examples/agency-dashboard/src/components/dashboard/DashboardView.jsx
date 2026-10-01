import { useMemo, useState } from "react";
import { ArrowUpDown, Download, Search } from "lucide-react";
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
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Select } from "../ui/select";
import { cn } from "../../lib/utils";

const copy = {
  tr: {
    modes: { region: "Bolge", job: "Job", agency: "Acente" },
    filters: "Global Filtreler",
    allStates: "Tum Eyaletler",
    allCities: "Tum Sehirler",
    allJobs: "Tum Job Tipleri",
    allAgencies: "Tum Acenteler",
    hourlyRange: "Saatlik aralik",
    overtimeRange: "Overtime aralik",
    reset: "Sifirla",
    avgPay: "Ort. Saatlik Kazanc",
    avgTip: "Ort. Tip",
    avgOt: "Ort. Overtime",
    avgExtra: "Ort. Ek Is",
    activeStudents: "Aktif Ogrenci",
    regionTitle: "Bolge Haritasi",
    jobTitle: "Job Karsilastirma",
    agencyTitle: "Acente Karsilastirma",
    searchTitle: "Ogrenci Arama",
    searchPlaceholder: "Ad, ID, sehir veya job ile ara...",
    searchHint: "Tum ogrenciler gizli. Sonuc icin arama yap.",
    noRows: "Sonuc yok.",
    exportCsv: "CSV Disa Aktar",
    rows: "satir",
    table: ["Ogrenci", "Lokasyon", "Acente", "Job", "Saatlik", "OT", "Tip", "Ek Is"],
  },
  en: {
    modes: { region: "Region", job: "Job", agency: "Agency" },
    filters: "Global Filters",
    allStates: "All States",
    allCities: "All Cities",
    allJobs: "All Job Types",
    allAgencies: "All Agencies",
    hourlyRange: "Hourly range",
    overtimeRange: "Overtime range",
    reset: "Reset",
    avgPay: "Avg Hourly Earnings",
    avgTip: "Avg Tip",
    avgOt: "Avg Overtime",
    avgExtra: "Avg Extra Jobs",
    activeStudents: "Active Students",
    regionTitle: "Regional Map",
    jobTitle: "Job Comparison",
    agencyTitle: "Agency Comparison",
    searchTitle: "Student Search",
    searchPlaceholder: "Search by name, ID, city, or job...",
    searchHint: "All students are hidden. Search to reveal results.",
    noRows: "No matches.",
    exportCsv: "Export CSV",
    rows: "rows",
    table: ["Student", "Location", "Agency", "Job", "Hourly", "OT", "Tip", "Extra"],
  },
};

const modes = ["region", "job", "agency"];

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 2,
  }).format(value || 0);
}

function average(rows, fn) {
  if (!rows.length) return 0;
  return rows.reduce((sum, row) => sum + fn(row), 0) / rows.length;
}

function mapColor(value, maxValue) {
  if (!value) return "#dbeafe";
  const ratio = value / Math.max(maxValue, 1);
  if (ratio > 0.8) return "#2563eb";
  if (ratio > 0.6) return "#3b82f6";
  if (ratio > 0.4) return "#60a5fa";
  return "#93c5fd";
}

function exportCsv(rows) {
  const headers = ["ID", "Name", "State", "City", "Agency", "Job", "Hourly", "OT", "Tip", "Extra Jobs"];
  const data = rows.map((row) => [
    row.id,
    row.name,
    row.state,
    row.city,
    row.agency,
    row.jobType,
    row.hourlyWage,
    row.overtimeHours,
    row.tipsPerHour,
    row.extraJobsCount,
  ]);
  const csv = [headers, ...data]
    .map((line) => line.map((value) => `"${String(value).replaceAll("\"", "\"\"")}"`).join(","))
    .join("\n");
  const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = `earntab-dashboard-${new Date().toISOString().slice(0, 10)}.csv`;
  link.click();
  URL.revokeObjectURL(url);
}

export default function DashboardView({ lang = "tr", studentsData = [] }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [mode, setMode] = useState("region");
  const [stateFilter, setStateFilter] = useState("");
  const [cityFilter, setCityFilter] = useState("");
  const [jobFilter, setJobFilter] = useState("");
  const [agencyFilter, setAgencyFilter] = useState("");
  const [minPay, setMinPay] = useState(9);
  const [maxPay, setMaxPay] = useState(35);
  const [minOt, setMinOt] = useState(0);
  const [maxOt, setMaxOt] = useState(12);
  const [query, setQuery] = useState("");
  const [sortBy, setSortBy] = useState("name");
  const [sortDirection, setSortDirection] = useState("asc");

  const states = useMemo(() => [...new Set(students.map((s) => s.state))].sort(), [students]);
  const cities = useMemo(() => {
    const list = stateFilter ? students.filter((s) => s.state === stateFilter) : students;
    return [...new Set(list.map((s) => s.city))].sort();
  }, [students, stateFilter]);
  const jobs = useMemo(() => [...new Set(students.map((s) => s.jobType))].sort(), [students]);
  const agencies = useMemo(() => [...new Set(students.map((s) => s.agency))].sort(), [students]);

  const filtered = useMemo(
    () =>
      students.filter((student) => {
        if (stateFilter && student.state !== stateFilter) return false;
        if (cityFilter && student.city !== cityFilter) return false;
        if (jobFilter && student.jobType !== jobFilter) return false;
        if (agencyFilter && student.agency !== agencyFilter) return false;
        if (student.hourlyWage < minPay || student.hourlyWage > maxPay) return false;
        if (student.overtimeHours < minOt || student.overtimeHours > maxOt) return false;
        return true;
      }),
    [students, stateFilter, cityFilter, jobFilter, agencyFilter, minPay, maxPay, minOt, maxOt]
  );

  const stats = useMemo(
    () => ({
      avgPay: average(filtered, (s) => s.hourlyWage + s.tipsPerHour),
      avgTip: average(filtered, (s) => s.tipsPerHour),
      avgOt: average(filtered, (s) => s.overtimeHours),
      avgExtra: average(filtered, (s) => s.extraJobsCount),
      count: filtered.length,
    }),
    [filtered]
  );

  const stateCounts = useMemo(() => {
    const grouped = {};
    filtered.forEach((student) => {
      grouped[student.state] = (grouped[student.state] || 0) + 1;
    });
    return grouped;
  }, [filtered]);
  const maxStateCount = Math.max(...Object.values(stateCounts), 1);

  const chartData = useMemo(() => {
    const groupKey = mode === "agency" ? "agency" : "jobType";
    const grouped = {};
    filtered.forEach((student) => {
      const key = student[groupKey];
      if (!grouped[key]) grouped[key] = { key, pay: 0, tip: 0, ot: 0, count: 0 };
      grouped[key].pay += student.hourlyWage;
      grouped[key].tip += student.tipsPerHour;
      grouped[key].ot += student.overtimeHours;
      grouped[key].count += 1;
    });
    return Object.values(grouped).map((row) => ({
      key: row.key,
      pay: row.pay / row.count,
      tip: row.tip / row.count,
      ot: row.ot / row.count,
    }));
  }, [filtered, mode]);

  const searchedRows = useMemo(() => {
    const term = query.trim().toLowerCase();
    if (!term) return [];

    return filtered
      .filter(
        (student) =>
          student.name.toLowerCase().includes(term) ||
          student.id.toLowerCase().includes(term) ||
          student.city.toLowerCase().includes(term) ||
          student.jobType.toLowerCase().includes(term)
      )
      .sort((a, b) => {
        const aValue = a[sortBy];
        const bValue = b[sortBy];
        if (typeof aValue === "number" && typeof bValue === "number") {
          return sortDirection === "asc" ? aValue - bValue : bValue - aValue;
        }
        const compared = String(aValue).localeCompare(String(bValue));
        return sortDirection === "asc" ? compared : -compared;
      });
  }, [filtered, query, sortBy, sortDirection]);

  const reset = () => {
    setStateFilter("");
    setCityFilter("");
    setJobFilter("");
    setAgencyFilter("");
    setMinPay(9);
    setMaxPay(35);
    setMinOt(0);
    setMaxOt(12);
    setQuery("");
  };

  const toggleSort = (field) => {
    if (sortBy === field) {
      setSortDirection((prev) => (prev === "asc" ? "desc" : "asc"));
      return;
    }
    setSortBy(field);
    setSortDirection("asc");
  };

  return (
    <div className="space-y-5">
      <Card>
        <CardContent className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 className="text-lg font-extrabold">{t.filters}</h2>
            <Button variant="secondary" onClick={reset}>
              {t.reset}
            </Button>
          </div>

          <div className="flex flex-wrap gap-2">
            {modes.map((modeItem) => (
              <button
                key={modeItem}
                className={cn(
                  "rounded-full px-4 py-2 text-sm font-bold",
                  mode === modeItem ? "bg-primary text-white" : "bg-slate-100 text-slate-600"
                )}
                onClick={() => setMode(modeItem)}
              >
                {t.modes[modeItem]}
              </button>
            ))}
          </div>

          <div className="grid gap-3 md:grid-cols-2 xl:grid-cols-4">
            <Select value={stateFilter} onChange={(e) => { setStateFilter(e.target.value); setCityFilter(""); }}>
              <option value="">{t.allStates}</option>
              {states.map((state) => (
                <option key={state} value={state}>
                  {state}
                </option>
              ))}
            </Select>
            <Select value={cityFilter} onChange={(e) => setCityFilter(e.target.value)}>
              <option value="">{t.allCities}</option>
              {cities.map((city) => (
                <option key={city} value={city}>
                  {city}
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
            <Select value={agencyFilter} onChange={(e) => setAgencyFilter(e.target.value)}>
              <option value="">{t.allAgencies}</option>
              {agencies.map((agency) => (
                <option key={agency} value={agency}>
                  {agency}
                </option>
              ))}
            </Select>
          </div>

          <div className="grid gap-3 md:grid-cols-2">
            <div className="flex items-center gap-2">
              <span className="w-32 text-xs font-bold text-slate-500">{t.hourlyRange}</span>
              <Input type="number" value={minPay} onChange={(e) => setMinPay(Number(e.target.value))} />
              <Input type="number" value={maxPay} onChange={(e) => setMaxPay(Number(e.target.value))} />
            </div>
            <div className="flex items-center gap-2">
              <span className="w-32 text-xs font-bold text-slate-500">{t.overtimeRange}</span>
              <Input type="number" value={minOt} onChange={(e) => setMinOt(Number(e.target.value))} />
              <Input type="number" value={maxOt} onChange={(e) => setMaxOt(Number(e.target.value))} />
            </div>
          </div>
        </CardContent>
      </Card>

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-5">
        <Card className="border-none bg-sky-100 shadow-none"><CardContent><p className="text-xs font-bold text-slate-500">{t.avgPay}</p><p className="text-2xl font-extrabold">{money(stats.avgPay)}</p></CardContent></Card>
        <Card className="border-none bg-amber-100 shadow-none"><CardContent><p className="text-xs font-bold text-slate-500">{t.avgTip}</p><p className="text-2xl font-extrabold">{money(stats.avgTip)}</p></CardContent></Card>
        <Card className="border-none bg-indigo-100 shadow-none"><CardContent><p className="text-xs font-bold text-slate-500">{t.avgOt}</p><p className="text-2xl font-extrabold">{stats.avgOt.toFixed(1)} h</p></CardContent></Card>
        <Card className="border-none bg-emerald-100 shadow-none"><CardContent><p className="text-xs font-bold text-slate-500">{t.avgExtra}</p><p className="text-2xl font-extrabold">{stats.avgExtra.toFixed(1)}</p></CardContent></Card>
        <Card><CardContent><p className="text-xs font-bold text-slate-500">{t.activeStudents}</p><p className="text-2xl font-extrabold">{stats.count}</p></CardContent></Card>
      </div>

      {mode === "region" && (
        <Card>
          <CardHeader><CardTitle>{t.regionTitle}</CardTitle></CardHeader>
          <CardContent className="pt-0">
            <div className="overflow-hidden rounded-2xl border border-slate-200 bg-slate-50 p-2">
              <ComposableMap projection="geoAlbersUsa" width={900} height={500}>
                <Geographies geography={usGeoData}>
                  {({ geographies }) =>
                    geographies.map((geo) => {
                      const name = geo.properties.name;
                      return (
                        <Geography
                          key={geo.rsmKey}
                          geography={geo}
                          onClick={() => { setStateFilter((prev) => (prev === name ? "" : name)); setCityFilter(""); }}
                          style={{
                            default: { fill: mapColor(stateCounts[name], maxStateCount), stroke: "#fff", strokeWidth: stateFilter === name ? 2.5 : 1 },
                            hover: { fill: "#60a5fa", stroke: "#1d4ed8", strokeWidth: 1.4 },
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
      )}

      {(mode === "job" || mode === "agency") && (
        <Card>
          <CardHeader><CardTitle>{mode === "job" ? t.jobTitle : t.agencyTitle}</CardTitle></CardHeader>
          <CardContent className="h-[350px] pt-0">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={chartData}>
                <CartesianGrid strokeDasharray="4 4" stroke="#dbe5f0" />
                <XAxis dataKey="key" tick={{ fill: "#64748b", fontSize: 12 }} />
                <YAxis tick={{ fill: "#64748b", fontSize: 12 }} />
                <Tooltip />
                <Bar dataKey="pay" fill="#1d88e5" radius={[8, 8, 0, 0]} />
                <Bar dataKey="tip" fill="#22c55e" radius={[8, 8, 0, 0]} />
                <Bar dataKey="ot" fill="#8b5cf6" radius={[8, 8, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>
      )}

      <Card>
        <CardHeader className="space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <CardTitle>{t.searchTitle}</CardTitle>
            <div className="flex items-center gap-2">
              <Badge tone="neutral">{searchedRows.length} {t.rows}</Badge>
              <Button variant="secondary" onClick={() => exportCsv(searchedRows)} disabled={!searchedRows.length}>
                <Download className="h-4 w-4" />
                {t.exportCsv}
              </Button>
            </div>
          </div>
          <div className="flex gap-2">
            <Input value={query} onChange={(e) => setQuery(e.target.value)} placeholder={t.searchPlaceholder} />
            <Button><Search className="h-4 w-4" /></Button>
          </div>
          <p className="text-xs font-semibold text-slate-500">{t.searchHint}</p>
        </CardHeader>
        <CardContent className="pt-0">
          {!query.trim() ? (
            <div className="rounded-2xl border border-dashed border-slate-300 bg-slate-50 p-8 text-center text-slate-500">
              {t.searchHint}
            </div>
          ) : searchedRows.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-slate-300 bg-slate-50 p-8 text-center text-slate-500">
              {t.noRows}
            </div>
          ) : (
            <div className="scrollbar-thin overflow-x-auto rounded-2xl border border-slate-200">
              <table className="min-w-full text-left text-sm">
                <thead className="bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
                  <tr>
                    {[
                      ["name", t.table[0]],
                      ["city", t.table[1]],
                      ["agency", t.table[2]],
                      ["jobType", t.table[3]],
                      ["hourlyWage", t.table[4]],
                      ["overtimeHours", t.table[5]],
                      ["tipsPerHour", t.table[6]],
                      ["extraJobsCount", t.table[7]],
                    ].map(([field, label]) => (
                      <th key={field} className="px-3 py-2">
                        <button className="inline-flex items-center gap-1 font-bold" onClick={() => toggleSort(field)}>
                          {label}
                          <ArrowUpDown className="h-3 w-3" />
                        </button>
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {searchedRows.slice(0, 120).map((student) => (
                    <tr key={student.id} className="border-t border-slate-100 hover:bg-slate-50">
                      <td className="px-3 py-3"><p className="font-bold text-slate-800">{student.name}</p><p className="text-xs text-slate-500">{student.id}</p></td>
                      <td className="px-3 py-3">{student.city}, {student.state}</td>
                      <td className="px-3 py-3">{student.agency}</td>
                      <td className="px-3 py-3">{student.jobType}</td>
                      <td className="px-3 py-3">{money(student.hourlyWage)}</td>
                      <td className="px-3 py-3">{student.overtimeHours.toFixed(1)} h</td>
                      <td className="px-3 py-3">{money(student.tipsPerHour)}</td>
                      <td className="px-3 py-3">{student.extraJobsCount}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
