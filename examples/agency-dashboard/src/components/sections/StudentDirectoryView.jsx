import { useMemo, useState } from "react";
import { ArrowUpDown, Download, Search } from "lucide-react";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Select } from "../ui/select";

const copy = {
  tr: {
    title: "Öğrenci Dizini",
    subtitle: "Acenteye, şehre ve job tipine göre öğrenci arayın.",
    search: "Öğrenci ara (ad, ID, şehir)",
    allAgencies: "Tüm Acenteler",
    allJobs: "Tüm Job Tipleri",
    allStates: "Tüm Eyaletler",
    rows: "satır",
    export: "CSV Dışa Aktar",
    cols: ["Öğrenci", "Lokasyon", "Acente", "Job", "Saatlik", "Tip", "OT", "Toplam Kazanç"],
    noRows: "Filtreye uygun öğrenci bulunamadı.",
    activeStudents: "Aktif Öğrenci",
    avgPay: "Ort. Saatlik",
    avgEarnings: "Ort. Sezon Geliri",
  },
  en: {
    title: "Student Directory",
    subtitle: "Search students by agency, state, and job type.",
    search: "Search student (name, ID, city)",
    allAgencies: "All Agencies",
    allJobs: "All Job Types",
    allStates: "All States",
    rows: "rows",
    export: "Export CSV",
    cols: ["Student", "Location", "Agency", "Job", "Hourly", "Tip", "OT", "Total Earnings"],
    noRows: "No students found for selected filters.",
    activeStudents: "Active Students",
    avgPay: "Avg Hourly",
    avgEarnings: "Avg Season Earnings",
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 2,
  }).format(value || 0);
}

function average(rows, getter) {
  if (!rows.length) return 0;
  return rows.reduce((sum, row) => sum + getter(row), 0) / rows.length;
}

function exportCsv(rows) {
  const headers = [
    "Student ID",
    "Name",
    "State",
    "City",
    "Agency",
    "Branch",
    "Job Type",
    "Hourly Wage",
    "Tips Per Hour",
    "Overtime Hours",
    "Total Earnings",
  ];
  const data = rows.map((row) => [
    row.id,
    row.name,
    row.state,
    row.city,
    row.agency,
    row.branch,
    row.jobType,
    row.hourlyWage,
    row.tipsPerHour,
    row.overtimeHours,
    row.totalEarnings,
  ]);
  const csv = [headers, ...data]
    .map((line) => line.map((value) => `"${String(value).replaceAll("\"", "\"\"")}"`).join(","))
    .join("\n");

  const blob = new Blob([csv], { type: "text/csv;charset=utf-8;" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = `earntab-students-${new Date().toISOString().slice(0, 10)}.csv`;
  link.click();
  URL.revokeObjectURL(url);
}

export default function StudentDirectoryView({ lang = "tr", studentsData = [] }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [query, setQuery] = useState("");
  const [agencyFilter, setAgencyFilter] = useState("");
  const [jobFilter, setJobFilter] = useState("");
  const [stateFilter, setStateFilter] = useState("");
  const [sortBy, setSortBy] = useState("name");
  const [sortDirection, setSortDirection] = useState("asc");

  const agencies = useMemo(() => [...new Set(students.map((s) => s.agency))].sort(), [students]);
  const jobs = useMemo(() => [...new Set(students.map((s) => s.jobType))].sort(), [students]);
  const states = useMemo(() => [...new Set(students.map((s) => s.state))].sort(), [students]);

  const filteredRows = useMemo(() => {
    const term = query.trim().toLowerCase();
    return students
      .filter((s) => {
        if (agencyFilter && s.agency !== agencyFilter) return false;
        if (jobFilter && s.jobType !== jobFilter) return false;
        if (stateFilter && s.state !== stateFilter) return false;
        if (!term) return true;
        return (
          s.name.toLowerCase().includes(term) ||
          s.id.toLowerCase().includes(term) ||
          s.city.toLowerCase().includes(term)
        );
      })
      .sort((a, b) => {
        const aVal = a[sortBy];
        const bVal = b[sortBy];
        if (typeof aVal === "number" && typeof bVal === "number") {
          return sortDirection === "asc" ? aVal - bVal : bVal - aVal;
        }
        const compared = String(aVal).localeCompare(String(bVal));
        return sortDirection === "asc" ? compared : -compared;
      });
  }, [query, agencyFilter, jobFilter, stateFilter, sortBy, sortDirection]);

  const stats = useMemo(
    () => ({
      activeStudents: filteredRows.length,
      avgPay: average(filteredRows, (s) => s.hourlyWage + s.tipsPerHour),
      avgEarnings: average(filteredRows, (s) => s.totalEarnings),
    }),
    [filteredRows]
  );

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
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="space-y-3 pt-0">
          <div className="grid gap-3 md:grid-cols-2 xl:grid-cols-4">
            <div className="relative xl:col-span-2">
              <Search className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
              <Input
                className="pl-9"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={t.search}
              />
            </div>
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
          <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
            <Select value={stateFilter} onChange={(e) => setStateFilter(e.target.value)}>
              <option value="">{t.allStates}</option>
              {states.map((state) => (
                <option key={state} value={state}>
                  {state}
                </option>
              ))}
            </Select>
            <Card className="border-none bg-sky-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{t.activeStudents}</p>
                <p className="text-2xl font-extrabold text-slate-800">{stats.activeStudents}</p>
              </CardContent>
            </Card>
            <Card className="border-none bg-amber-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{t.avgPay}</p>
                <p className="text-2xl font-extrabold text-slate-800">{money(stats.avgPay)}</p>
              </CardContent>
            </Card>
            <Card className="border-none bg-emerald-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{t.avgEarnings}</p>
                <p className="text-2xl font-extrabold text-slate-800">{money(stats.avgEarnings)}</p>
              </CardContent>
            </Card>
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <CardTitle>{t.title}</CardTitle>
            <div className="flex items-center gap-2">
              <Badge tone="neutral">
                {filteredRows.length} {t.rows}
              </Badge>
              <Button variant="secondary" onClick={() => exportCsv(filteredRows)} disabled={!filteredRows.length}>
                <Download className="h-4 w-4" />
                {t.export}
              </Button>
            </div>
          </div>
        </CardHeader>
        <CardContent className="pt-0">
          {filteredRows.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-slate-300 bg-slate-50 p-8 text-center text-slate-500">
              {t.noRows}
            </div>
          ) : (
            <div className="scrollbar-thin overflow-x-auto rounded-2xl border border-slate-200">
              <table className="min-w-full text-left text-sm">
                <thead className="bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
                  <tr>
                    {[
                      ["name", t.cols[0]],
                      ["city", t.cols[1]],
                      ["agency", t.cols[2]],
                      ["jobType", t.cols[3]],
                      ["hourlyWage", t.cols[4]],
                      ["tipsPerHour", t.cols[5]],
                      ["overtimeHours", t.cols[6]],
                      ["totalEarnings", t.cols[7]],
                    ].map(([key, label]) => (
                      <th key={key} className="px-3 py-2">
                        <button className="inline-flex items-center gap-1 font-bold" onClick={() => toggleSort(key)}>
                          {label}
                          <ArrowUpDown className="h-3 w-3" />
                        </button>
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {filteredRows.slice(0, 150).map((student) => (
                    <tr key={student.id} className="border-t border-slate-100 hover:bg-slate-50">
                      <td className="px-3 py-3">
                        <p className="font-bold text-slate-800">{student.name}</p>
                        <p className="text-xs text-slate-500">{student.id}</p>
                      </td>
                      <td className="px-3 py-3">
                        {student.city}, {student.state}
                      </td>
                      <td className="px-3 py-3">{student.agency}</td>
                      <td className="px-3 py-3">{student.jobType}</td>
                      <td className="px-3 py-3">{money(student.hourlyWage)}</td>
                      <td className="px-3 py-3">{money(student.tipsPerHour)}</td>
                      <td className="px-3 py-3">{student.overtimeHours.toFixed(1)} h</td>
                      <td className="px-3 py-3 font-bold text-emerald-700">
                        {money(student.totalEarnings)}
                      </td>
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
