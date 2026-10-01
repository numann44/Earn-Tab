import { useMemo, useState } from "react";
import { Plus, UsersRound } from "lucide-react";
import { createOffer, getOfferDecisions, getOffers } from "../../lib/offerStorage";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Select } from "../ui/select";

const text = {
  tr: {
    title: "Teklif Yonetimi",
    subtitle: "Acenteler ogrencilere yeni teklif acabilir ve kabul durumlarini takip eder.",
    createOffer: "Yeni Teklif Olustur",
    offerTitle: "Pozisyon",
    employer: "Isveren",
    city: "Sehir",
    state: "Eyalet",
    compensation: "Saatlik Ucret (USD)",
    commitment: "Saat/Hafta",
    category: "Kategori",
    allAgencies: "Tum Acenteler",
    agency: "Acente",
    save: "Teklif Ac",
    offers: "Aktif Teklifler",
    cols: ["Pozisyon", "Acente", "Lokasyon", "Ucret", "Bekleyen", "Kabul", "Pas"],
  },
  en: {
    title: "Offer Management",
    subtitle: "Agencies can publish job offers and monitor acceptance decisions.",
    createOffer: "Create Offer",
    offerTitle: "Position",
    employer: "Employer",
    city: "City",
    state: "State",
    compensation: "Hourly Pay (USD)",
    commitment: "Hours/Week",
    category: "Category",
    allAgencies: "All Agencies",
    agency: "Agency",
    save: "Publish Offer",
    offers: "Open Offers",
    cols: ["Position", "Agency", "Location", "Pay", "Pending", "Accepted", "Passed"],
  },
};

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 0,
  }).format(value || 0);
}

export default function AgencyOfferManagementView({
  lang = "tr",
  currentUser,
  studentsData = [],
  accounts = [],
}) {
  const t = text[lang] || text.tr;
  const [refreshToken, setRefreshToken] = useState(0);
  const [form, setForm] = useState({
    title: "",
    employer: "",
    location: "",
    state: "",
    compensation: 16,
    commitment: 40,
    category: "Hotel",
    agency:
      currentUser?.role === "agency"
        ? currentUser.agency
        : accounts.find((item) => item.role === "agency")?.agency || "",
  });

  const agencies = useMemo(
    () =>
      [...new Set(accounts.filter((item) => item.role === "agency").map((item) => item.agency))].sort(),
    [accounts]
  );

  const offers = useMemo(() => {
    const allOffers = getOffers();
    if (currentUser?.role === "admin") return allOffers;
    return allOffers.filter((offer) => offer.agency === currentUser?.agency);
  }, [currentUser, refreshToken]);

  const decisions = useMemo(() => getOfferDecisions(), [refreshToken]);

  const scopedStudents = useMemo(() => {
    if (currentUser?.role === "admin") return studentsData;
    return studentsData.filter((student) => student.agency === currentUser?.agency);
  }, [currentUser, studentsData]);

  const offerRows = useMemo(() => {
    return offers.map((offer) => {
      const studentPool = scopedStudents.filter((student) => student.agency === offer.agency);
      const relevant = decisions.filter((decision) => decision.offerId === offer.id);
      const accepted = relevant.filter((decision) => decision.decision === "accepted").length;
      const passed = relevant.filter((decision) => decision.decision === "passed").length;
      const pending = Math.max(studentPool.length - accepted - passed, 0);
      return { ...offer, pending, accepted, passed };
    });
  }, [offers, decisions, scopedStudents]);

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!form.title || !form.employer || !form.location || !form.state || !form.agency) return;

    createOffer({
      agency: form.agency,
      title: form.title,
      employer: form.employer,
      location: form.location,
      state: form.state,
      compensation: Number(form.compensation),
      commitment: Number(form.commitment),
      category: form.category,
      housing: true,
      note: "Published from agency panel",
    });
    setForm((prev) => ({
      ...prev,
      title: "",
      employer: "",
      location: "",
      state: "",
    }));
    setRefreshToken((v) => v + 1);
  };

  return (
    <div className="space-y-5">
      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="pt-0">
          <form className="grid gap-3 md:grid-cols-2 xl:grid-cols-4" onSubmit={handleSubmit}>
            <Input
              placeholder={t.offerTitle}
              value={form.title}
              onChange={(e) => setForm((prev) => ({ ...prev, title: e.target.value }))}
            />
            <Input
              placeholder={t.employer}
              value={form.employer}
              onChange={(e) => setForm((prev) => ({ ...prev, employer: e.target.value }))}
            />
            <Input
              placeholder={t.city}
              value={form.location}
              onChange={(e) => setForm((prev) => ({ ...prev, location: e.target.value }))}
            />
            <Input
              placeholder={t.state}
              value={form.state}
              onChange={(e) => setForm((prev) => ({ ...prev, state: e.target.value }))}
            />
            <Input
              type="number"
              placeholder={t.compensation}
              value={form.compensation}
              onChange={(e) => setForm((prev) => ({ ...prev, compensation: Number(e.target.value) }))}
            />
            <Input
              type="number"
              placeholder={t.commitment}
              value={form.commitment}
              onChange={(e) => setForm((prev) => ({ ...prev, commitment: Number(e.target.value) }))}
            />
            <Input
              placeholder={t.category}
              value={form.category}
              onChange={(e) => setForm((prev) => ({ ...prev, category: e.target.value }))}
            />
            {currentUser?.role === "admin" ? (
              <Select
                value={form.agency}
                onChange={(e) => setForm((prev) => ({ ...prev, agency: e.target.value }))}
              >
                <option value="">{t.allAgencies}</option>
                {agencies.map((agency) => (
                  <option key={agency} value={agency}>
                    {agency}
                  </option>
                ))}
              </Select>
            ) : (
              <div className="rounded-2xl border border-slate-200 bg-slate-50 px-3 py-2 text-sm font-semibold text-slate-700">
                {t.agency}: {currentUser?.agency}
              </div>
            )}

            <div className="xl:col-span-4 flex justify-end">
              <Button type="submit">
                <Plus className="h-4 w-4" />
                {t.save}
              </Button>
            </div>
          </form>
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t.offers}</CardTitle>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="scrollbar-thin overflow-x-auto rounded-2xl border border-slate-200">
            <table className="min-w-full text-left text-sm">
              <thead className="bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
                <tr>
                  {t.cols.map((col) => (
                    <th key={col} className="px-3 py-2">
                      {col}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {offerRows.map((row) => (
                  <tr key={row.id} className="border-t border-slate-100 hover:bg-slate-50">
                    <td className="px-3 py-3">
                      <p className="font-bold text-slate-800">{row.title}</p>
                      <p className="text-xs text-slate-500">{row.employer}</p>
                    </td>
                    <td className="px-3 py-3">{row.agency}</td>
                    <td className="px-3 py-3">
                      {row.location}, {row.state}
                    </td>
                    <td className="px-3 py-3">{money(row.compensation)}/hr</td>
                    <td className="px-3 py-3">
                      <Badge tone="neutral">
                        <UsersRound className="mr-1 h-3 w-3" />
                        {row.pending}
                      </Badge>
                    </td>
                    <td className="px-3 py-3">
                      <Badge tone="success">{row.accepted}</Badge>
                    </td>
                    <td className="px-3 py-3">
                      <Badge tone="warning">{row.passed}</Badge>
                    </td>
                  </tr>
                ))}
                {!offerRows.length ? (
                  <tr>
                    <td colSpan={7} className="px-3 py-8 text-center text-slate-500">
                      {lang === "tr" ? "Henuz teklif yok." : "No offers yet."}
                    </td>
                  </tr>
                ) : null}
              </tbody>
            </table>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
