import { useEffect, useMemo, useState } from "react";
import {
  Briefcase,
  CheckCircle2,
  CircleX,
  Clock3,
  FileText,
  Globe,
  LogOut,
  MapPin,
  ReceiptText,
  Search,
  ShieldCheck,
  Star,
  UserRound,
} from "lucide-react";
import { decideOffer, getOfferDecisions, getOffers } from "../../lib/offerStorage";
import { Badge } from "../ui/badge";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Input } from "../ui/input";
import { Select } from "../ui/select";

const text = {
  tr: {
    nav: { jobs: "Jobs", application: "My Application", invoices: "Invoices", documents: "Documents" },
    feedTitle: "Your Job Feed",
    feedDesc: "Acente cohort'unuz icin secilen firsatlar.",
    location: "Lokasyon",
    compensation: "Ucret",
    commitment: "Calisma",
    viewDetails: "Detay",
    accept: "Teklifi Onayla",
    pass: "Bu Teklifi Gec",
    save: "Daha Sonra Degerlendir",
    similar: "Benzer Firsatlar",
    signOut: "Cikis",
    accepted: "Onaylandi",
    passed: "Gecildi",
    pending: "Beklemede",
    saved: "Kaydedildi",
    search: "Pozisyon veya sehir ara...",
    allCities: "Tum Sehirler",
    details: "Position and Job Details",
    advisor: "Danismaniniz",
    appStatus: "Application Durumu",
    docs: "Evrak Durumu",
    invoiceStatus: "Odeme Ozeti",
  },
  en: {
    nav: { jobs: "Jobs", application: "My Application", invoices: "Invoices", documents: "Documents" },
    feedTitle: "Your Job Feed",
    feedDesc: "Exclusive opportunities selected for your cohort.",
    location: "Location",
    compensation: "Compensation",
    commitment: "Commitment",
    viewDetails: "View Details",
    accept: "Accept Offer",
    pass: "Pass This",
    save: "Save For Later",
    similar: "Similar Opportunities You Might Like",
    signOut: "Sign out",
    accepted: "Accepted",
    passed: "Passed",
    pending: "Pending",
    saved: "Saved",
    search: "Search by role or city...",
    allCities: "All Cities",
    details: "Position and Job Details",
    advisor: "Your Advisor",
    appStatus: "Application Status",
    docs: "Document Status",
    invoiceStatus: "Payment Summary",
  },
};

const navItems = ["jobs", "application", "invoices", "documents"];

function money(value) {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 0,
  }).format(value || 0);
}

function statusLabel(t, decision) {
  if (decision === "accepted") return t.accepted;
  if (decision === "passed") return t.passed;
  if (decision === "saved") return t.saved;
  return t.pending;
}

function statusTone(decision) {
  if (decision === "accepted") return "success";
  if (decision === "passed") return "danger";
  if (decision === "saved") return "warning";
  return "neutral";
}

export default function StudentPortal({ lang = "tr", currentUser, onLogout, setLang }) {
  const t = text[lang] || text.en;
  const [activeTab, setActiveTab] = useState("jobs");
  const [refreshToken, setRefreshToken] = useState(0);
  const [selectedOfferId, setSelectedOfferId] = useState("");
  const [search, setSearch] = useState("");
  const [cityFilter, setCityFilter] = useState("");
  const [detailVisible, setDetailVisible] = useState(true);

  const offers = useMemo(() => {
    const scoped = getOffers()
      .filter((offer) => offer.status === "open")
      .filter((offer) => offer.agency === currentUser?.agency);
    return scoped;
  }, [currentUser, refreshToken]);

  const cities = useMemo(() => [...new Set(offers.map((offer) => offer.location))].sort(), [offers]);
  const decisions = useMemo(() => getOfferDecisions(), [refreshToken]);

  const myDecisions = useMemo(
    () => decisions.filter((decision) => decision.studentEmail === currentUser?.email?.toLowerCase()),
    [decisions, currentUser]
  );

  const decisionMap = useMemo(() => {
    const map = new Map();
    myDecisions.forEach((item) => map.set(item.offerId, item.decision));
    return map;
  }, [myDecisions]);

  const filteredOffers = useMemo(() => {
    const term = search.trim().toLowerCase();
    return offers.filter((offer) => {
      if (cityFilter && offer.location !== cityFilter) return false;
      if (!term) return true;
      return (
        offer.title.toLowerCase().includes(term) ||
        offer.location.toLowerCase().includes(term) ||
        offer.employer.toLowerCase().includes(term)
      );
    });
  }, [offers, search, cityFilter]);

  const selectedOffer = useMemo(() => {
    if (!filteredOffers.length) return null;
    if (!selectedOfferId) return filteredOffers[0];
    return filteredOffers.find((offer) => offer.id === selectedOfferId) || filteredOffers[0];
  }, [filteredOffers, selectedOfferId]);

  useEffect(() => {
    setDetailVisible(false);
    const timer = setTimeout(() => setDetailVisible(true), 120);
    return () => clearTimeout(timer);
  }, [selectedOffer?.id]);

  const similarOffers = useMemo(() => {
    if (!selectedOffer) return [];
    return offers
      .filter((offer) => offer.id !== selectedOffer.id)
      .filter((offer) => offer.category === selectedOffer.category || offer.state === selectedOffer.state)
      .slice(0, 3);
  }, [offers, selectedOffer]);

  const stats = useMemo(() => {
    const accepted = myDecisions.filter((d) => d.decision === "accepted").length;
    const passed = myDecisions.filter((d) => d.decision === "passed").length;
    const saved = myDecisions.filter((d) => d.decision === "saved").length;
    return { accepted, passed, saved };
  }, [myDecisions]);

  const handleDecision = (offerId, decision) => {
    decideOffer({ offerId, studentEmail: currentUser.email, decision });
    setRefreshToken((v) => v + 1);
  };

  const renderJobs = () => (
    <div className="space-y-4">
      <div>
        <h1 className="text-5xl font-extrabold tracking-tight">{t.feedTitle}</h1>
        <p className="mt-1 text-lg text-slate-500">{t.feedDesc}</p>
      </div>

      <div className="grid gap-4 xl:grid-cols-12">
        <Card className="xl:col-span-5 border border-slate-200 bg-white shadow-none">
          <CardContent className="space-y-3">
            <div className="grid gap-2 sm:grid-cols-2">
              <div className="relative">
                <Search className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                <Input className="pl-9" placeholder={t.search} value={search} onChange={(e) => setSearch(e.target.value)} />
              </div>
              <Select value={cityFilter} onChange={(e) => setCityFilter(e.target.value)}>
                <option value="">{t.allCities}</option>
                {cities.map((city) => (
                  <option key={city} value={city}>
                    {city}
                  </option>
                ))}
              </Select>
            </div>

            <div className="max-h-[620px] space-y-2 overflow-y-auto pr-1">
              {filteredOffers.map((offer) => {
                const decision = decisionMap.get(offer.id);
                const selected = selectedOffer?.id === offer.id;
                return (
                  <button
                    key={offer.id}
                    className={`w-full rounded-2xl border p-3 text-left transition ${
                      selected
                        ? "border-primary bg-blue-50 shadow-sm"
                        : "border-slate-200 bg-white hover:border-slate-300"
                    }`}
                    onClick={() => setSelectedOfferId(offer.id)}
                  >
                    <div className="mb-2 flex items-center justify-between gap-2">
                      <span className="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-bold uppercase text-slate-500">
                        {offer.category}
                      </span>
                      <Badge tone={statusTone(decision)}>{statusLabel(t, decision)}</Badge>
                    </div>
                    <p className="text-xl font-extrabold text-slate-800">{offer.title}</p>
                    <p className="mt-1 text-sm text-slate-500">{offer.employer}</p>
                    <div className="mt-3 grid grid-cols-3 gap-2 text-xs">
                      <div>
                        <p className="text-slate-400">{t.location}</p>
                        <p className="font-bold text-slate-700">{offer.location}</p>
                      </div>
                      <div>
                        <p className="text-slate-400">{t.compensation}</p>
                        <p className="font-bold text-emerald-700">{money(offer.compensation)}/hr</p>
                      </div>
                      <div>
                        <p className="text-slate-400">{t.commitment}</p>
                        <p className="font-bold text-slate-700">{offer.commitment}h/wk</p>
                      </div>
                    </div>
                  </button>
                );
              })}
            </div>
          </CardContent>
        </Card>

        <div className="xl:col-span-7 space-y-4">
          {selectedOffer ? (
            <Card
              key={selectedOffer.id}
              className={`border border-slate-200 bg-white shadow-none transition-all duration-250 ${
                detailVisible ? "translate-y-0 opacity-100" : "translate-y-2 opacity-40"
              }`}
            >
              <CardContent className="space-y-4">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <p className="text-xs font-bold uppercase tracking-wide text-slate-400">{t.details}</p>
                    <h2 className="mt-1 text-4xl font-extrabold">{selectedOffer.title}</h2>
                    <p className="text-sm font-semibold text-slate-500">
                      {selectedOffer.employer} • {selectedOffer.location}, {selectedOffer.state}
                    </p>
                  </div>
                  <div className="rounded-xl bg-rose-100 px-3 py-2 text-xs font-bold text-rose-700">
                    Deadline: {selectedOffer.deadline}
                  </div>
                </div>

                <div className="grid gap-2 sm:grid-cols-2 xl:grid-cols-4">
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-3">
                    <p className="text-xs text-slate-400">Position Code</p>
                    <p className="font-bold text-slate-700">{selectedOffer.positionCode}</p>
                  </div>
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-3">
                    <p className="text-xs text-slate-400">Interview</p>
                    <p className="font-bold text-slate-700">{selectedOffer.interviewType}</p>
                  </div>
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-3">
                    <p className="text-xs text-slate-400">Start Date</p>
                    <p className="font-bold text-slate-700">{selectedOffer.startDate}</p>
                  </div>
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-3">
                    <p className="text-xs text-slate-400">End Date</p>
                    <p className="font-bold text-slate-700">{selectedOffer.endDate}</p>
                  </div>
                </div>

                <div className="grid gap-3 md:grid-cols-2">
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-4">
                    <p className="font-bold text-slate-700">Position Description</p>
                    <p className="mt-1 text-sm text-slate-600">{selectedOffer.description}</p>
                  </div>
                  <div className="rounded-2xl border border-slate-200 bg-slate-50 p-4">
                    <p className="font-bold text-slate-700">Requirements</p>
                    <p className="mt-1 text-sm text-slate-600">{selectedOffer.requirements}</p>
                  </div>
                </div>

                <div className="rounded-2xl border border-slate-200 bg-slate-50 p-4">
                  <p className="font-bold text-slate-700">Benefits</p>
                  <p className="mt-1 text-sm text-slate-600">{selectedOffer.benefits}</p>
                </div>

                <div className="grid gap-2 sm:grid-cols-3">
                  <Button onClick={() => handleDecision(selectedOffer.id, "accepted")} className="rounded-xl">
                    <CheckCircle2 className="h-4 w-4" />
                    {t.accept}
                  </Button>
                  <Button variant="secondary" onClick={() => handleDecision(selectedOffer.id, "saved")} className="rounded-xl">
                    <Star className="h-4 w-4" />
                    {t.save}
                  </Button>
                  <Button variant="secondary" onClick={() => handleDecision(selectedOffer.id, "passed")} className="rounded-xl">
                    <CircleX className="h-4 w-4" />
                    {t.pass}
                  </Button>
                </div>
              </CardContent>
            </Card>
          ) : null}

          <Card className="border border-slate-200 bg-white shadow-none">
            <CardHeader>
              <CardTitle>{t.similar}</CardTitle>
            </CardHeader>
            <CardContent className="grid gap-3 pt-0 sm:grid-cols-2 xl:grid-cols-3">
              {similarOffers.map((offer) => (
                <button
                  key={offer.id}
                  className="rounded-2xl border border-slate-200 bg-slate-50 p-3 text-left transition hover:bg-slate-100"
                  onClick={() => setSelectedOfferId(offer.id)}
                >
                  <p className="text-xs font-bold uppercase tracking-wide text-slate-500">{offer.category}</p>
                  <p className="mt-1 text-lg font-extrabold text-slate-800">{offer.title}</p>
                  <p className="text-xs text-slate-500">{offer.employer}</p>
                  <p className="mt-2 text-xs font-bold text-emerald-700">{money(offer.compensation)}/hr</p>
                </button>
              ))}
            </CardContent>
          </Card>
        </div>
      </div>
    </div>
  );

  const renderApplication = () => (
    <div className="grid gap-4 xl:grid-cols-12">
      <Card className="xl:col-span-8 border border-slate-200 bg-white shadow-none">
        <CardHeader>
          <CardTitle>{t.appStatus}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4 pt-0">
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="rounded-2xl bg-emerald-100 p-3">
              <p className="text-xs text-emerald-700">Accepted</p>
              <p className="text-2xl font-extrabold text-emerald-800">{stats.accepted}</p>
            </div>
            <div className="rounded-2xl bg-amber-100 p-3">
              <p className="text-xs text-amber-700">Saved</p>
              <p className="text-2xl font-extrabold text-amber-800">{stats.saved}</p>
            </div>
            <div className="rounded-2xl bg-rose-100 p-3">
              <p className="text-xs text-rose-700">Passed</p>
              <p className="text-2xl font-extrabold text-rose-800">{stats.passed}</p>
            </div>
          </div>
          <div className="space-y-2 rounded-2xl border border-slate-200 bg-slate-50 p-4">
            {[
              "Application form submitted",
              "DS-160 requirement prepared",
              "Visa interview planning",
              "Flight information confirmation",
            ].map((step, idx) => (
              <div key={step} className="flex items-center gap-3">
                <span className={`inline-flex h-6 w-6 items-center justify-center rounded-full text-xs font-bold ${idx <= 1 ? "bg-emerald-200 text-emerald-700" : "bg-slate-200 text-slate-500"}`}>
                  {idx + 1}
                </span>
                <p className="text-sm font-semibold text-slate-700">{step}</p>
              </div>
            ))}
          </div>
        </CardContent>
      </Card>
      <Card className="xl:col-span-4 border border-slate-200 bg-white shadow-none">
        <CardHeader>
          <CardTitle>{t.advisor}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-2 pt-0">
          <div className="rounded-2xl bg-violet-100 p-4 text-violet-900">
            <p className="text-lg font-extrabold">Aylin C.</p>
            <p className="text-sm font-semibold">advisor@earntab.com</p>
            <p className="text-sm font-semibold">+1 (212) 555-1108</p>
          </div>
          <div className="rounded-2xl bg-slate-100 p-4 text-sm text-slate-600">
            Your advisor reviews accepted offers and helps with visa preparation.
          </div>
        </CardContent>
      </Card>
    </div>
  );

  const renderInvoices = () => (
    <div className="grid gap-4 xl:grid-cols-12">
      <Card className="xl:col-span-8 border border-slate-200 bg-white shadow-none">
        <CardHeader>
          <CardTitle>{t.invoiceStatus}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3 pt-0">
          {[
            ["Program Fee", 3320, "paid"],
            ["SEVIS / Embassy", 430, "pending"],
            ["Flight Reservation", 680, "pending"],
          ].map(([label, amount, state]) => (
            <div key={label} className="flex items-center justify-between rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3">
              <div>
                <p className="font-bold text-slate-700">{label}</p>
                <p className="text-xs text-slate-500">{state === "paid" ? "Completed" : "Waiting"}</p>
              </div>
              <p className="font-extrabold text-slate-800">{money(amount)}</p>
            </div>
          ))}
        </CardContent>
      </Card>
      <Card className="xl:col-span-4 border border-slate-200 bg-white shadow-none">
        <CardHeader>
          <CardTitle>Wallet Summary</CardTitle>
        </CardHeader>
        <CardContent className="space-y-2 pt-0">
          <div className="rounded-2xl bg-emerald-100 p-3">
            <p className="text-xs text-emerald-700">Paid</p>
            <p className="text-2xl font-extrabold text-emerald-800">{money(3320)}</p>
          </div>
          <div className="rounded-2xl bg-amber-100 p-3">
            <p className="text-xs text-amber-700">Remaining</p>
            <p className="text-2xl font-extrabold text-amber-800">{money(1110)}</p>
          </div>
        </CardContent>
      </Card>
    </div>
  );

  const renderDocuments = () => (
    <Card className="border border-slate-200 bg-white shadow-none">
      <CardHeader>
        <CardTitle>{t.docs}</CardTitle>
      </CardHeader>
      <CardContent className="grid gap-3 pt-0 sm:grid-cols-2 xl:grid-cols-4">
        {[
          ["Passport Copy", "Uploaded"],
          ["DS-160 Confirmation", "Pending"],
          ["CV / Resume", "Uploaded"],
          ["Contract Signature", "Pending"],
        ].map(([name, status]) => (
          <div key={name} className="rounded-2xl border border-slate-200 bg-slate-50 p-3">
            <p className="font-bold text-slate-700">{name}</p>
            <p className={`mt-2 text-xs font-bold ${status === "Uploaded" ? "text-emerald-700" : "text-amber-700"}`}>
              {status}
            </p>
          </div>
        ))}
      </CardContent>
    </Card>
  );

  return (
    <div className="min-h-screen bg-[#f3f5fb] px-4 py-5 text-slate-800 sm:px-8">
      <div className="mx-auto max-w-[1250px] space-y-4">
        <div className="rounded-2xl border border-slate-200 bg-white">
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-100 px-4 py-3">
            <div className="flex items-center gap-2">
              <div className="rounded-xl bg-primary px-3 py-2 text-sm font-bold text-white">ET</div>
              <p className="text-xl font-extrabold">EarnTab</p>
            </div>
            <div className="flex flex-wrap items-center gap-2 text-sm">
              <span className="rounded-full bg-slate-100 px-3 py-1 font-semibold">{currentUser.email}</span>
              <span className="rounded-full bg-sky-100 px-3 py-1 font-semibold text-sky-700">
                Code: {currentUser.agencyCode}
              </span>
              <Button variant="secondary" className="h-9 rounded-xl" onClick={() => setLang((v) => (v === "tr" ? "en" : "tr"))}>
                <Globe className="h-4 w-4" />
                {lang.toUpperCase()}
              </Button>
              <Button variant="secondary" className="h-9 rounded-xl" onClick={onLogout}>
                <LogOut className="h-4 w-4" />
                {t.signOut}
              </Button>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-1 px-2 py-2 sm:grid-cols-4">
            {navItems.map((item) => (
              <button
                key={item}
                className={`rounded-xl px-3 py-2 text-sm font-bold transition ${
                  activeTab === item
                    ? "bg-primary text-white shadow-sm"
                    : "text-slate-600 hover:bg-slate-100"
                }`}
                onClick={() => setActiveTab(item)}
              >
                {t.nav[item]}
              </button>
            ))}
          </div>
        </div>

        {activeTab === "jobs" ? renderJobs() : null}
        {activeTab === "application" ? renderApplication() : null}
        {activeTab === "invoices" ? renderInvoices() : null}
        {activeTab === "documents" ? renderDocuments() : null}
      </div>
    </div>
  );
}
