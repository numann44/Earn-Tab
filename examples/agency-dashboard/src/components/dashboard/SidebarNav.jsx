import {
  Bot,
  BriefcaseBusiness,
  Cog,
  Crown,
  LayoutDashboard,
  MapPinned,
  Trophy,
  UsersRound,
} from "lucide-react";
import { cn } from "../../lib/utils";

const navIconMap = {
  Dashboard: LayoutDashboard,
  "Student Directory": UsersRound,
  "Offer Management": BriefcaseBusiness,
  "Employer Rankings": Trophy,
  "Regional Analytics": MapPinned,
  "AI Insights": Bot,
  Settings: Cog,
  "Plan & Access": Crown,
};

export function SidebarNav({ items, activeItem, onSelect }) {
  return (
    <aside className="hidden w-72 shrink-0 border-r border-border/80 bg-slate-100/70 px-5 py-6 lg:block">
      <div className="mb-8 rounded-3xl border border-border bg-card p-4">
        <p className="text-xs uppercase tracking-[0.22em] text-primary">EarnTab</p>
        <h1 className="mt-2 text-xl font-semibold">Agency Intelligence Hub</h1>
        <p className="mt-1 text-sm text-muted-foreground">
          Work & Travel student analytics.
        </p>
      </div>
      <nav className="space-y-1.5">
        {items.map((item) => {
          const Icon = navIconMap[item.key];
          return (
            <button
              key={item.key}
              className={cn(
                "flex w-full items-center gap-3 rounded-2xl px-3 py-2.5 text-sm font-semibold transition",
                activeItem === item.key
                  ? "bg-primary/15 text-primary ring-1 ring-primary/25"
                  : "text-muted-foreground hover:bg-muted hover:text-foreground"
              )}
              onClick={() => onSelect(item.key)}
            >
              <Icon className="h-4 w-4" />
              {item.label}
            </button>
          );
        })}
      </nav>
    </aside>
  );
}
