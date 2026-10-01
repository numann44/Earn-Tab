import { cn } from "../../lib/utils";

const variants = {
  default: "bg-primary text-primary-foreground hover:bg-primary/90 shadow-sm",
  ghost: "bg-transparent text-foreground hover:bg-muted",
  secondary: "bg-muted text-foreground hover:bg-slate-200",
};

export function Button({ className, variant = "default", type = "button", ...props }) {
  return (
    <button
      type={type}
      className={cn(
        "inline-flex items-center justify-center gap-2 rounded-2xl px-3 py-2.5 text-sm font-bold transition focus:outline-none focus:ring-2 focus:ring-primary/30 disabled:opacity-60",
        variants[variant],
        className
      )}
      {...props}
    />
  );
}
