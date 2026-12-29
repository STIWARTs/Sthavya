import { useState } from "react";
import {
  BarChart3,
  CalendarDays,
  ClipboardCheck,
  Flag,
  Menu,
  X,
} from "lucide-react";
import { MotionConfig } from "motion/react";
import { createDemoAdminApi } from "./api";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import type { AdminApi } from "./types";

type NavItem = "queue" | "bookings" | "reports" | "overview";

const navItems: Array<{ id: NavItem; label: string; icon: typeof ClipboardCheck }> =
  [
    { id: "queue", label: "Review queue", icon: ClipboardCheck },
    { id: "bookings", label: "Bookings", icon: CalendarDays },
    { id: "reports", label: "Reports", icon: Flag },
    { id: "overview", label: "Overview", icon: BarChart3 },
  ];

const defaultApi = createDemoAdminApi();

export function App({ api = defaultApi }: { api?: AdminApi }) {
  const [active, setActive] = useState<NavItem>("queue");
  const [menuOpen, setMenuOpen] = useState(false);

  return (
    <MotionConfig reducedMotion="user">
      <div className="flex min-h-screen bg-background text-ink">
        {/* Desktop Sidebar */}
        <aside className="hidden w-60 shrink-0 flex-col border-r border-border bg-surface lg:flex">
          <div className="flex items-center gap-2.5 border-b border-border px-5 py-4">
            <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-primary text-sm font-extrabold text-white">
              P
            </div>
            <div>
              <div className="font-heading text-sm font-bold text-ink">
                STHAVYA
              </div>
              <div className="text-[11px] font-medium text-ink-muted">
                Admin console
              </div>
            </div>
          </div>
          <nav className="flex-1 space-y-1 p-3" aria-label="Admin navigation">
            {navItems.map((item) => {
              const Icon = item.icon;
              const isActive = active === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setActive(item.id)}
                  className={`flex w-full items-center gap-2.5 rounded-xl px-3 py-2.5 text-sm font-semibold transition ${
                    isActive
                      ? "bg-primary-soft text-primary"
                      : "text-ink-secondary hover:bg-surface-muted hover:text-ink"
                  }`}
                >
                  <Icon className="h-4 w-4" />
                  {item.label}
                </button>
              );
            })}
          </nav>
        </aside>

        {/* Mobile Header & Drawer */}
        <div className="flex flex-1 flex-col min-w-0">
          <header className="flex items-center justify-between border-b border-border bg-surface px-4 py-3 lg:hidden">
            <span className="font-heading text-base font-bold text-ink">
              STHAVYA Admin
            </span>
            <button
              type="button"
              aria-label="Toggle menu"
              onClick={() => setMenuOpen((v) => !v)}
              className="rounded-lg border border-border p-2 text-ink"
            >
              {menuOpen ? <X className="h-4 w-4" /> : <Menu className="h-4 w-4" />}
            </button>
          </header>

          {menuOpen && (
            <nav className="border-b border-border bg-surface p-3 space-y-1 lg:hidden">
              {navItems.map((item) => {
                const Icon = item.icon;
                const isActive = active === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => {
                      setActive(item.id);
                      setMenuOpen(false);
                    }}
                    className={`flex w-full items-center gap-2.5 rounded-xl px-3 py-2 text-sm font-semibold ${
                      isActive
                        ? "bg-primary-soft text-primary"
                        : "text-ink-secondary"
                    }`}
                  >
                    <Icon className="h-4 w-4" />
                    {item.label}
                  </button>
                );
              })}
            </nav>
          )}

          <main className="mx-auto w-full max-w-7xl flex-1 p-5 lg:p-8">
            {active === "queue" ? (
              <ReviewQueuePage api={api} />
            ) : (
              <div className="rounded-2xl border border-border bg-surface p-8 text-center">
                <h1 className="text-xl font-bold text-ink">
                  {navItems.find((n) => n.id === active)?.label}
                </h1>
                <p className="mt-2 text-sm text-ink-secondary">
                  Operational overview, bookings and reports are implemented in
                  M13.
                </p>
              </div>
            )}
          </main>
        </div>
      </div>
    </MotionConfig>
  );
}
export default App;
