import { Crown, LockKeyhole, ShieldCheck } from "lucide-react";
import { Button } from "../ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";

const copy = {
  tr: {
    title: "Plan ve Erisim",
    subtitle:
      "Mevcut planiniz agency scope ile sinirlidir. Premium ile diger acentelerin verisini de gorebilirsiniz.",
    adminTitle: "Admin Erisimi",
    adminDesc: "Admin hesabi oldugunuz icin tum acente verileri zaten acik.",
    currentPlan: "Mevcut Plan",
    basic: "Agency Basic",
    premium: "Agency Premium",
    premiumDesc:
      "Tum acente karsilastirmasi, capraz benchmark ve tam bolgesel gorunum acilir.",
    upgrade: "Plani Yukselt",
    upgraded: "Planiniz premiuma yukseltildi.",
    restriction: "Su an sadece kendi acente verinizi goruyorsunuz.",
    unlocked: "Tum acente verileri acik.",
  },
  en: {
    title: "Plan & Access",
    subtitle:
      "Your current plan is limited to agency scope. Upgrade to view cross-agency data.",
    adminTitle: "Admin Access",
    adminDesc: "You are signed in as admin, so all agency data is already unlocked.",
    currentPlan: "Current Plan",
    basic: "Agency Basic",
    premium: "Agency Premium",
    premiumDesc:
      "Unlock all-agency comparison, cross benchmarks, and full regional visibility.",
    upgrade: "Upgrade Plan",
    upgraded: "Your plan is upgraded to premium.",
    restriction: "You currently see only your agency data.",
    unlocked: "All agency data is unlocked.",
  },
};

export default function PlanAccessView({ lang = "tr", user, onUpgrade }) {
  const t = copy[lang] || copy.tr;

  if (user?.role === "admin") {
    return (
      <Card>
        <CardHeader>
          <CardTitle>{t.adminTitle}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.adminDesc}</p>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="rounded-2xl border border-emerald-200 bg-emerald-50 p-4 text-emerald-800">
            <p className="flex items-center gap-2 font-bold">
              <ShieldCheck className="h-4 w-4" />
              {t.unlocked}
            </p>
          </div>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="space-y-5">
      <Card>
        <CardHeader>
          <CardTitle>{t.title}</CardTitle>
          <p className="mt-1 text-sm text-slate-500">{t.subtitle}</p>
        </CardHeader>
        <CardContent className="pt-0">
          <div className="grid gap-4 md:grid-cols-2">
            <div className="rounded-2xl border border-slate-200 bg-slate-50 p-4">
              <p className="text-xs font-bold uppercase tracking-wide text-slate-500">
                {t.currentPlan}
              </p>
              <p className="mt-2 text-2xl font-extrabold text-slate-800">
                {user?.premium ? t.premium : t.basic}
              </p>
              <p className="mt-2 text-sm text-slate-600">
                {user?.premium ? t.unlocked : t.restriction}
              </p>
            </div>

            <div className="rounded-2xl border border-sky-200 bg-sky-50 p-4">
              <p className="flex items-center gap-2 text-xs font-bold uppercase tracking-wide text-sky-700">
                <Crown className="h-4 w-4" />
                {t.premium}
              </p>
              <p className="mt-2 text-sm text-slate-700">{t.premiumDesc}</p>
              <div className="mt-4">
                {user?.premium ? (
                  <div className="inline-flex items-center gap-2 rounded-full bg-emerald-100 px-3 py-1 text-sm font-bold text-emerald-700">
                    <ShieldCheck className="h-4 w-4" />
                    {t.upgraded}
                  </div>
                ) : (
                  <Button onClick={onUpgrade}>
                    <LockKeyhole className="h-4 w-4" />
                    {t.upgrade}
                  </Button>
                )}
              </div>
            </div>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
