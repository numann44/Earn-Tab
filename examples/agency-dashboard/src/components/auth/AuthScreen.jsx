import { useState } from "react";
import { Building2, Globe, Lock, Mail, UserRound, GraduationCap, KeyRound } from "lucide-react";
import { Button } from "../ui/button";
import { Card, CardContent } from "../ui/card";
import { Input } from "../ui/input";

const copy = {
  tr: {
    welcome: "Welcome back",
    subtitle: "Hesabiniza giris yapin veya yeni hesap olusturun.",
    student: "Ogrenci",
    agency: "Acente",
    signin: "Giris",
    signup: "Kayit",
    email: "E-posta",
    password: "Sifre",
    displayName: "Ad Soyad",
    agencyName: "Acente Adi",
    agencyCode: "Acente Kodu",
    studentHint: "Ogrenci kaydi icin acentenizden aldiginiz kodu girin.",
    signinBtn: "Giris Yap",
    signupBtn: "Hesap Olustur",
    invalid: "E-posta veya sifre hatali.",
    exists: "Bu e-posta zaten kayitli.",
    missing: "Lutfen gerekli alanlari doldurun.",
    mismatch: "Secili hesap tipiyle bu hesap uyusmuyor.",
    badCode: "Acente kodu gecersiz.",
  },
  en: {
    welcome: "Welcome back",
    subtitle: "Sign in to continue or create a new account.",
    student: "Student",
    agency: "Agency",
    signin: "Sign in",
    signup: "Sign up",
    email: "Email",
    password: "Password",
    displayName: "Display Name",
    agencyName: "Agency Name",
    agencyCode: "Agency Code",
    studentHint: "Use the unique code shared by your agency.",
    signinBtn: "Sign In",
    signupBtn: "Create Account",
    invalid: "Invalid email or password.",
    exists: "This email already exists.",
    missing: "Please fill required fields.",
    mismatch: "This account does not match selected account type.",
    badCode: "Invalid agency code.",
  },
};

export default function AuthScreen({ lang = "tr", setLang, onLogin, onRegisterAgency, onRegisterStudent }) {
  const t = copy[lang] || copy.tr;
  const [accountType, setAccountType] = useState("agency");
  const [authMode, setAuthMode] = useState("signin");
  const [error, setError] = useState("");

  const [loginEmail, setLoginEmail] = useState("");
  const [loginPassword, setLoginPassword] = useState("");

  const [name, setName] = useState("");
  const [agencyName, setAgencyName] = useState("");
  const [agencyCode, setAgencyCode] = useState("");
  const [registerEmail, setRegisterEmail] = useState("");
  const [registerPassword, setRegisterPassword] = useState("");

  const mapError = (key) => {
    if (key === "INVALID_CREDENTIALS") return t.invalid;
    if (key === "EMAIL_EXISTS") return t.exists;
    if (key === "MISSING_FIELDS") return t.missing;
    if (key === "ACCOUNT_TYPE_MISMATCH") return t.mismatch;
    if (key === "INVALID_AGENCY_CODE") return t.badCode;
    return key || "";
  };

  const handleSignIn = (e) => {
    e.preventDefault();
    const result = onLogin({
      email: loginEmail,
      password: loginPassword,
      accountType,
    });
    if (!result.ok) {
      setError(mapError(result.error));
      return;
    }
    setError("");
  };

  const handleSignUp = (e) => {
    e.preventDefault();
    const result =
      accountType === "agency"
        ? onRegisterAgency({
            email: registerEmail,
            password: registerPassword,
            agency: agencyName,
            displayName: name,
          })
        : onRegisterStudent({
            email: registerEmail,
            password: registerPassword,
            displayName: name,
            agencyCode,
          });

    if (!result.ok) {
      setError(mapError(result.error));
      return;
    }
    setError("");
  };

  return (
    <div className="min-h-screen bg-[radial-gradient(circle_at_12%_8%,rgba(59,130,246,0.15),transparent_35%),radial-gradient(circle_at_85%_12%,rgba(34,197,94,0.12),transparent_30%),#eef2f8] px-4 py-10 text-slate-800">
      <div className="mx-auto max-w-4xl">
        <div className="mb-5 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="rounded-2xl bg-primary px-3 py-2 text-xl font-bold text-white shadow-sm">ET</div>
            <p className="text-3xl font-extrabold tracking-tight">EarnTab</p>
          </div>
          <Button
            variant="secondary"
            className="h-10 rounded-xl"
            onClick={() => setLang((prev) => (prev === "tr" ? "en" : "tr"))}
          >
            <Globe className="h-4 w-4" />
            {lang.toUpperCase()}
          </Button>
        </div>

        <Card className="mx-auto max-w-xl border border-slate-200 bg-white shadow-panel">
          <CardContent className="space-y-5">
            <div className="text-center">
              <div className="mx-auto mb-2 inline-flex rounded-2xl bg-primary px-4 py-2 text-lg font-bold text-white">
                ET
              </div>
              <h1 className="text-4xl font-extrabold">{t.welcome}</h1>
              <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
            </div>

            <div className="rounded-2xl bg-slate-100 p-1">
              <div className="grid grid-cols-2 gap-1">
                <button
                  className={`rounded-xl px-3 py-2 text-sm font-bold transition ${
                    accountType === "student" ? "bg-white text-slate-800 shadow-sm" : "text-slate-500"
                  }`}
                  onClick={() => setAccountType("student")}
                >
                  <span className="inline-flex items-center gap-2">
                    <GraduationCap className="h-4 w-4" />
                    {t.student}
                  </span>
                </button>
                <button
                  className={`rounded-xl px-3 py-2 text-sm font-bold transition ${
                    accountType === "agency" ? "bg-white text-slate-800 shadow-sm" : "text-slate-500"
                  }`}
                  onClick={() => setAccountType("agency")}
                >
                  <span className="inline-flex items-center gap-2">
                    <Building2 className="h-4 w-4" />
                    {t.agency}
                  </span>
                </button>
              </div>
            </div>

            <div className="flex gap-2">
              <button
                className={`rounded-full px-4 py-2 text-sm font-bold ${authMode === "signin" ? "bg-primary text-white" : "bg-slate-100 text-slate-600"}`}
                onClick={() => setAuthMode("signin")}
              >
                {t.signin}
              </button>
              <button
                className={`rounded-full px-4 py-2 text-sm font-bold ${authMode === "signup" ? "bg-primary text-white" : "bg-slate-100 text-slate-600"}`}
                onClick={() => setAuthMode("signup")}
              >
                {t.signup}
              </button>
            </div>

            {authMode === "signin" ? (
              <form className="space-y-3" onSubmit={handleSignIn}>
                <div className="relative">
                  <Mail className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                  <Input
                    className="pl-9"
                    type="email"
                    placeholder={t.email}
                    value={loginEmail}
                    onChange={(e) => setLoginEmail(e.target.value)}
                  />
                </div>
                <div className="relative">
                  <Lock className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                  <Input
                    className="pl-9"
                    type="password"
                    placeholder={t.password}
                    value={loginPassword}
                    onChange={(e) => setLoginPassword(e.target.value)}
                  />
                </div>
                <Button type="submit" className="w-full rounded-xl py-2.5">
                  {t.signinBtn}
                </Button>
              </form>
            ) : (
              <form className="space-y-3" onSubmit={handleSignUp}>
                <div className="relative">
                  <UserRound className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                  <Input
                    className="pl-9"
                    placeholder={t.displayName}
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                  />
                </div>
                {accountType === "agency" ? (
                  <div className="relative">
                    <Building2 className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                    <Input
                      className="pl-9"
                      placeholder={t.agencyName}
                      value={agencyName}
                      onChange={(e) => setAgencyName(e.target.value)}
                    />
                  </div>
                ) : (
                  <div className="space-y-2">
                    <div className="relative">
                      <KeyRound className="pointer-events-none absolute left-3 top-3.5 h-4 w-4 text-slate-400" />
                      <Input
                        className="pl-9"
                        placeholder={t.agencyCode}
                        value={agencyCode}
                        onChange={(e) => setAgencyCode(e.target.value)}
                      />
                    </div>
                    <p className="text-xs font-semibold text-slate-500">{t.studentHint}</p>
                  </div>
                )}
                <Input
                  type="email"
                  placeholder={t.email}
                  value={registerEmail}
                  onChange={(e) => setRegisterEmail(e.target.value)}
                />
                <Input
                  type="password"
                  placeholder={t.password}
                  value={registerPassword}
                  onChange={(e) => setRegisterPassword(e.target.value)}
                />
                <Button type="submit" className="w-full rounded-xl py-2.5">
                  {t.signupBtn}
                </Button>
              </form>
            )}

            {error ? (
              <div className="rounded-2xl border border-rose-200 bg-rose-50 px-3 py-2 text-sm font-semibold text-rose-700">
                {error}
              </div>
            ) : null}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
