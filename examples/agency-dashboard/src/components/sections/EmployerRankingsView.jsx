import { useMemo, useState } from "react";
import { Trophy } from "lucide-react";
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";
import { Badge } from "../ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Select } from "../ui/select";

const copy = {
  tr: {
    title: "İşveren Sıralaması",
    subtitle: "İşverenleri ücret, saat tutarlılığı ve öğrenci ROI skoruna göre karşılaştırın.",
    branchFilter: "Şube Filtresi",
    allBranches: "Tüm Şubeler",
    topList: "Top İşveren Listesi",
    rankCols: ["Sıra", "İşveren", "Öğrenci", "Ort. Saatlik", "Saat Tutarlılığı", "ROI", "Skor"],
  },
  en: {
    title: "Employer Rankings",
    subtitle: "Compare employers by wages, hour consistency, and student ROI score.",
    branchFilter: "Branch Filter",
    allBranches: "All Branches",
    topList: "Top Employer List",
    rankCols: ["Rank", "Employer", "Students", "Avg Hourly", "Hour Consistency", "ROI", "Score"],
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 2,
  }).format(value || 0);
}

function percent(value) {
  return `${(value * 100).toFixed(1)}%`;
}

export default function EmployerRankingsView({ lang = "tr", studentsData = [] }) {
  const t = copy[lang] || copy.tr;
  const students = studentsData;
  const [branch, setBranch] = useState("");

  const branches = useMemo(() => [...new Set(students.map((s) => s.branch))].sort(), [students]);

  const rankings = useMemo(() => {
    const scoped = branch ? students.filter((s) => s.branch === branch) : students;
    const grouped = scoped.reduce((acc, student) => {
      if (!acc[student.employer]) {
        acc[student.employer] = {
          employer: student.employer,
          count: 0,
          pay: 0,
          tips: 0,
          consistency: 0,
          roi: 0,
        };
      }
      acc[student.employer].count += 1;
      acc[student.employer].pay += student.hourlyWage;
      acc[student.employer].tips += student.tipsPerHour;
      acc[student.employer].consistency += student.actualHours / Math.max(student.contractedHours, 1);
      acc[student.employer].roi += student.recoveredFee ? 1 : 0;
      return acc;
    }, {});

    return Object.values(grouped)
      .map((item) => {
        const avgPay = item.pay / item.count;
        const avgTips = item.tips / item.count;
        const consistency = item.consistency / item.count;
        const roi = item.roi / item.count;
        const score = avgPay * 0.34 + avgTips * 0.16 + consistency * 18 + roi * 26;
        return {
          employer: item.employer,
          students: item.count,
          avgHourly: avgPay + avgTips,
          consistency,
          roi,
          score,
        };
      })
      .sort((a, b) => b.score - a.score);
  }, [branch]);

  const chartData = rankings.slice(0, 8).map((row) => ({
    employer: row.employer,
    score: row.score,
  }));

  return (
    <div className="space-y-5">
      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
            <div>
              <p className="mb-1 text-xs font-bold text-slate-500">{t.branchFilter}</p>
              <Select value={branch} onChange={(e) => setBranch(e.target.value)}>
                <option value="">{t.allBranches}</option>
                {branches.map((item) => (
                  <option key={item} value={item}>
                    {item}
                  </option>
                ))}
              </Select>
            </div>
            <Card className="border-none bg-sky-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{lang === "tr" ? "İşveren" : "Employers"}</p>
                <p className="text-2xl font-extrabold text-slate-800">{rankings.length}</p>
              </CardContent>
            </Card>
            <Card className="border-none bg-amber-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{lang === "tr" ? "En Yüksek Skor" : "Top Score"}</p>
                <p className="text-2xl font-extrabold text-slate-800">
                  {rankings.length ? rankings[0].score.toFixed(1) : "0"}
                </p>
              </CardContent>
            </Card>
            <Card className="border-none bg-emerald-100 shadow-none">
              <CardContent className="py-4">
                <p className="text-xs font-bold text-slate-500">{lang === "tr" ? "En İyi ROI" : "Best ROI"}</p>
                <p className="text-2xl font-extrabold text-slate-800">
                  {rankings.length ? percent(rankings[0].roi) : "0%"}
                </p>
              </CardContent>
            </Card>
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t.topList}</CardTitle>
        </CardHeader>
        <CardContent className="grid gap-4 pt-0 xl:grid-cols-12">
          <div className="xl:col-span-5 h-[340px] rounded-2xl border border-slate-200 p-2">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={chartData} layout="vertical" margin={{ left: 10, right: 16, top: 8, bottom: 8 }}>
                <CartesianGrid strokeDasharray="4 4" stroke="#dbe5f0" />
                <XAxis type="number" tick={{ fill: "#64748b", fontSize: 12 }} />
                <YAxis type="category" dataKey="employer" tick={{ fill: "#64748b", fontSize: 11 }} width={120} />
                <Tooltip />
                <Bar dataKey="score" fill="#2563eb" radius={[8, 8, 8, 8]} />
              </BarChart>
            </ResponsiveContainer>
          </div>

          <div className="xl:col-span-7 overflow-x-auto rounded-2xl border border-slate-200">
            <table className="min-w-full text-left text-sm">
              <thead className="bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
                <tr>
                  {t.rankCols.map((label) => (
                    <th key={label} className="px-3 py-2">
                      {label}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {rankings.slice(0, 15).map((row, index) => (
                  <tr key={row.employer} className="border-t border-slate-100 hover:bg-slate-50">
                    <td className="px-3 py-3">
                      <Badge tone={index < 3 ? "warning" : "neutral"}>
                        {index < 3 && <Trophy className="mr-1 h-3 w-3" />}
                        {index + 1}
                      </Badge>
                    </td>
                    <td className="px-3 py-3 font-bold text-slate-800">{row.employer}</td>
                    <td className="px-3 py-3">{row.students}</td>
                    <td className="px-3 py-3">{money(row.avgHourly)}</td>
                    <td className="px-3 py-3">{percent(row.consistency)}</td>
                    <td className="px-3 py-3">{percent(row.roi)}</td>
                    <td className="px-3 py-3 font-bold text-sky-700">{row.score.toFixed(1)}</td>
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
