import { useMemo, useState } from "react";
import { Globe, LogOut, Menu, UserCircle2 } from "lucide-react";
import DashboardView from "./components/dashboard/DashboardView";
import StudentDirectoryView from "./components/sections/StudentDirectoryView";
import EmployerRankingsView from "./components/sections/EmployerRankingsView";
import RegionalAnalyticsView from "./components/sections/RegionalAnalyticsView";
import AIInsightsView from "./components/sections/AIInsightsView";
import SettingsView from "./components/sections/SettingsView";
import PlanAccessView from "./components/sections/PlanAccessView";
import AgencyOfferManagementView from "./components/sections/AgencyOfferManagementView";
import StudentPortal from "./components/student/StudentPortal";
import AuthScreen from "./components/auth/AuthScreen";
import { SidebarNav } from "./components/dashboard/SidebarNav";
import { Button } from "./components/ui/button";
import { Card, CardContent } from "./components/ui/card";
import { students as mockStudents, navigationItems } from "./data/mockData";
import {
  bootstrapAuthStorage,
  clearSessionUser,
  getAllAccounts,
  getSessionUser,
  loginUser,
  registerAgency,
  registerStudent,
  upgradeAgencyPlan,
} from "./lib/authStorage";
import { bootstrapOfferStorage } from "./lib/offerStorage";

const bootAccounts = bootstrapAuthStorage();
bootstrapOfferStorage(bootAccounts);

const i18n = {
  tr: {
    appTitle: "EarnTab",
    sectionTitle: {
      Dashboard: "Acente Analiz Paneli",
      "Student Directory": "Ogrenci Dizini",
      "Offer Management": "Teklif Yonetimi",
      "Employer Rankings": "Isveren Siralamasi",
      "Regional Analytics": "Bolgesel Analiz",
      "AI Insights": "AI Icgoruler",
      Settings: "Ayarlar",
      "Plan & Access": "Plan ve Erisim",
    },
    sectionDesc: {
      Dashboard: "Ogrenci kazanc, is performansi ve bolgesel firsatlari tek ekranda izleyin.",
      "Student Directory": "Sentetik ogrenci verileriyle detayli arama ve filtreleme yapin.",
      "Offer Management": "Ogrencilere teklif yayinlayin, kabul ve red oranlarini takip edin.",
      "Employer Rankings": "Isverenleri kazanc ve performans skoruna gore kiyasin.",
      "Regional Analytics": "Eyalet ve sehir bazinda saatlik kazanc dagilimini inceleyin.",
      "AI Insights": "Riskleri ve basari hikayelerini AI panelinden takip edin.",
      Settings: "Acente kodu, kapsam, uyarilar ve panel tercihlerini yonetin.",
      "Plan & Access": "Planinizi yukseltip tum acente verilerini acin.",
    },
    season: "Sezon: Yaz 2026",
    logout: "Cikis",
    limitedScope: "Su an sadece kendi acente verinizi goruyorsunuz.",
    upgradePrompt: "Diger acenteleri gormek icin planinizi yukseltebilirsiniz.",
    upgradeGo: "Plana Git",
    nav: {
      Dashboard: "Dashboard",
      "Student Directory": "Ogrenci Dizini",
      "Offer Management": "Teklif Yonetimi",
      "Employer Rankings": "Isveren Siralamasi",
      "Regional Analytics": "Bolgesel Analiz",
      "AI Insights": "AI Icgoruler",
      Settings: "Ayarlar",
      "Plan & Access": "Plan ve Erisim",
    },
  },
  en: {
    appTitle: "EarnTab",
    sectionTitle: {
      Dashboard: "Agency Analytics Panel",
      "Student Directory": "Student Directory",
      "Offer Management": "Offer Management",
      "Employer Rankings": "Employer Rankings",
      "Regional Analytics": "Regional Analytics",
      "AI Insights": "AI Insights",
      Settings: "Settings",
      "Plan & Access": "Plan & Access",
    },
    sectionDesc: {
      Dashboard: "Track student earnings, job performance, and regional opportunities in one view.",
      "Student Directory": "Search and filter synthetic student profiles in detail.",
      "Offer Management": "Publish offers and monitor student decisions in real time.",
      "Employer Rankings": "Compare employers by earnings and performance score.",
      "Regional Analytics": "Inspect hourly earning patterns by state and city.",
      "AI Insights": "Track risk cases and success stories from the AI panel.",
      Settings: "Manage agency code, data scope, alerts, and panel behavior.",
      "Plan & Access": "Upgrade your plan to unlock all-agency visibility.",
    },
    season: "Season: Summer 2026",
    logout: "Logout",
    limitedScope: "You are currently seeing only your agency data.",
    upgradePrompt: "Upgrade to access all-agency comparisons.",
    upgradeGo: "Go To Plan",
    nav: {
      Dashboard: "Dashboard",
      "Student Directory": "Student Directory",
      "Offer Management": "Offer Management",
      "Employer Rankings": "Employer Rankings",
      "Regional Analytics": "Regional Analytics",
      "AI Insights": "AI Insights",
      Settings: "Settings",
      "Plan & Access": "Plan & Access",
    },
  },
};

export default function App() {
  const [lang, setLang] = useState("tr");
  const [activeSection, setActiveSection] = useState("Dashboard");
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const [currentUser, setCurrentUser] = useState(() => getSessionUser());
  const [accounts, setAccounts] = useState(() => getAllAccounts());
  const copy = i18n[lang];

  const canViewAllAgencies =
    currentUser?.role === "admin" || (currentUser?.role === "agency" && currentUser?.premium);

  const scopedStudents = useMemo(() => {
    if (!currentUser) return [];
    if (canViewAllAgencies) return mockStudents;
    return mockStudents.filter((student) => student.agency === currentUser.agency);
  }, [currentUser, canViewAllAgencies]);

  const navItems = useMemo(
    () =>
      navigationItems.map((key) => ({
        key,
        label: copy.nav[key] || key,
      })),
    [copy.nav]
  );

  const refreshAccounts = () => setAccounts(getAllAccounts());

  const onLogin = ({ email, password, accountType }) => {
    const result = loginUser({ email, password, accountType });
    if (result.ok) {
      setCurrentUser(result.user);
      refreshAccounts();
    }
    return result;
  };

  const onRegisterAgency = (payload) => {
    const result = registerAgency(payload);
    if (result.ok) {
      setCurrentUser(result.user);
      refreshAccounts();
      bootstrapOfferStorage(getAllAccounts());
    }
    return result;
  };

  const onRegisterStudent = (payload) => {
    const result = registerStudent(payload);
    if (result.ok) {
      setCurrentUser(result.user);
      refreshAccounts();
    }
    return result;
  };

  const onLogout = () => {
    clearSessionUser();
    setCurrentUser(null);
    setActiveSection("Dashboard");
  };

  const onUpgrade = () => {
    if (!currentUser) return;
    const nextSession = upgradeAgencyPlan(currentUser.email);
    if (nextSession) {
      setCurrentUser(nextSession);
      refreshAccounts();
    }
  };

  if (!currentUser) {
    return (
      <AuthScreen
        lang={lang}
        setLang={setLang}
        onLogin={onLogin}
        onRegisterAgency={onRegisterAgency}
        onRegisterStudent={onRegisterStudent}
      />
    );
  }

  if (currentUser.role === "student") {
    return (
      <StudentPortal
        lang={lang}
        currentUser={currentUser}
        onLogout={onLogout}
        setLang={setLang}
      />
    );
  }

  const sections = {
    Dashboard: <DashboardView lang={lang} studentsData={scopedStudents} />,
    "Student Directory": <StudentDirectoryView lang={lang} studentsData={scopedStudents} />,
    "Offer Management": (
      <AgencyOfferManagementView
        lang={lang}
        currentUser={currentUser}
        studentsData={scopedStudents}
        accounts={accounts}
      />
    ),
    "Employer Rankings": <EmployerRankingsView lang={lang} studentsData={scopedStudents} />,
    "Regional Analytics": <RegionalAnalyticsView lang={lang} studentsData={scopedStudents} />,
    "AI Insights": <AIInsightsView lang={lang} studentsData={scopedStudents} />,
    Settings: <SettingsView lang={lang} studentsData={scopedStudents} currentUser={currentUser} />,
    "Plan & Access": <PlanAccessView lang={lang} user={currentUser} onUpgrade={onUpgrade} />,
  };

  return (
    <div className="min-h-screen text-foreground">
      <div className="flex min-h-screen">
        <SidebarNav items={navItems} activeItem={activeSection} onSelect={setActiveSection} />

        <main className="flex-1 px-3 py-4 sm:px-5 sm:py-5 lg:px-8">
          <header className="mb-5 rounded-[30px] border border-slate-200 bg-slate-100/90 px-4 py-4 sm:px-5">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <Button
                  variant="secondary"
                  className="px-2 lg:hidden"
                  onClick={() => setMobileNavOpen((state) => !state)}
                >
                  <Menu className="h-4 w-4" />
                </Button>
                <div>
                  <h1 className="text-4xl font-extrabold leading-none tracking-tight">
                    {copy.appTitle}
                  </h1>
                  <p className="mt-1 text-sm font-semibold text-slate-700">
                    {copy.sectionTitle[activeSection]}
                  </p>
                </div>
              </div>

              <div className="flex items-center gap-2">
                <Button
                  variant="secondary"
                  className="h-12 gap-1.5 rounded-2xl px-4 text-base"
                  onClick={() => setLang((prev) => (prev === "tr" ? "en" : "tr"))}
                >
                  <Globe className="h-5 w-5 text-slate-600" />
                  {lang.toUpperCase()}
                </Button>
                <div className="inline-flex h-12 items-center gap-2 rounded-full bg-slate-300/80 px-3 text-slate-600">
                  <UserCircle2 className="h-6 w-6" />
                  <span className="text-xs font-bold">{currentUser.displayName}</span>
                </div>
                <Button variant="secondary" onClick={onLogout}>
                  <LogOut className="h-4 w-4" />
                  {copy.logout}
                </Button>
              </div>
            </div>

            <div className="mt-3 flex flex-wrap items-center justify-between gap-2 text-sm">
              <p className="max-w-2xl text-slate-600">{copy.sectionDesc[activeSection]}</p>
              <div className="flex items-center gap-2">
                <span className="rounded-2xl bg-white px-3 py-1 font-semibold text-slate-600 shadow-sm">
                  Code: {currentUser.agencyCode}
                </span>
                <span className="rounded-2xl bg-white px-3 py-1 font-semibold text-slate-600 shadow-sm">
                  {copy.season}
                </span>
              </div>
            </div>

            {currentUser.role === "agency" && !currentUser.premium ? (
              <Card className="mt-3 border border-amber-200 bg-amber-50 shadow-none">
                <CardContent className="flex flex-wrap items-center justify-between gap-2 py-3">
                  <div>
                    <p className="text-sm font-bold text-amber-700">{copy.limitedScope}</p>
                    <p className="text-xs text-amber-700/90">{copy.upgradePrompt}</p>
                  </div>
                  <Button onClick={() => setActiveSection("Plan & Access")}>{copy.upgradeGo}</Button>
                </CardContent>
              </Card>
            ) : null}

            {mobileNavOpen && (
              <div className="mt-4 grid gap-2 sm:grid-cols-2">
                {navItems.map((item) => (
                  <Button
                    key={item.key}
                    variant={item.key === activeSection ? "default" : "secondary"}
                    className="justify-start"
                    onClick={() => {
                      setActiveSection(item.key);
                      setMobileNavOpen(false);
                    }}
                  >
                    {item.label}
                  </Button>
                ))}
              </div>
            )}
          </header>

          {sections[activeSection]}
        </main>
      </div>
    </div>
  );
}
