import { useState } from "react";
import {
  CalendarDays,
  ClipboardCheck,
  Flag,
  Home,
  PanelLeftClose,
  PanelLeftOpen,
} from "lucide-react";
import { MotionConfig } from "motion/react";
import { createDemoAdminApi } from "./api";
import { BookingsPage } from "./components/BookingsPage";
import { OverviewPage } from "./components/OverviewPage";
import { ReportsPage } from "./components/ReportsPage";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import type { AdminApi } from "./types";

type NavItem = "overview" | "queue" | "bookings" | "reports";

const primaryNav: Array<{
  id: NavItem;
  label: string;
  icon: typeof Home;
}> = [
  { id: "overview", label: "Home", icon: Home },
  { id: "queue", label: "Review queue", icon: ClipboardCheck },
  { id: "bookings", label: "Bookings", icon: CalendarDays },
  { id: "reports", label: "Reports", icon: Flag },
];

const defaultApi = createDemoAdminApi();

export function App({ api = defaultApi }: { api?: AdminApi }) {
  const [active, setActive] = useState<NavItem>("overview");
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [globalQuery, setGlobalQuery] = useState("");

  function handleQuickSearch(q: string) {
    setGlobalQuery(q);
    setActive("queue");
  }

  return (
    <MotionConfig reducedMotion="user">
      <div className="flex min-h-screen w-full bg-white text-ink">
        {/* Minimal Light Flat Sidebar (expands or collapses to icon rail) */}
        <aside
          className={`sticky top-0 flex h-screen shrink-0 flex-col border-r border-border bg-sidebar transition-[width] duration-200 ${
            sidebarOpen ? "w-[236px] p-3" : "w-[64px] items-center px-2 py-3"
          }`}
        >
          <div
            className={`mb-4 flex items-center py-1 ${
              sidebarOpen
                ? "w-full justify-between px-2"
                : "flex-col gap-2"
            }`}
          >
            <div className="flex min-w-0 items-center gap-2.5">
              <img
                src="/Sthavya_Logo_Transparent.png"
                alt="STHAVYA"
                className="h-7 w-7 shrink-0 object-contain"
              />
              {sidebarOpen && (
                <span className="truncate font-heading text-sm font-bold tracking-tight text-ink">
                  STHAVYA
                </span>
              )}
            </div>
            <button
              type="button"
              aria-label={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              title={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              onClick={() => setSidebarOpen((open) => !open)}
              className="rounded-md p-1.5 text-ink-muted transition hover:bg-sidebar-active hover:text-ink"
            >
              {sidebarOpen ? (
                <PanelLeftClose className="h-4 w-4" strokeWidth={1.75} />
              ) : (
                <PanelLeftOpen className="h-4 w-4" strokeWidth={1.75} />
              )}
            </button>
          </div>

          <nav
            className={`flex-1 space-y-1 ${sidebarOpen ? "w-full" : "flex flex-col items-center"}`}
            aria-label="Admin navigation"
          >
            {primaryNav.map((item) => {
              const Icon = item.icon;
              const isActive = active === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  title={item.label}
                  aria-label={item.label}
                  onClick={() => setActive(item.id)}
                  className={`flex items-center rounded-lg text-sm font-medium transition ${
                    sidebarOpen
                      ? "w-full gap-2.5 px-2.5 py-2"
                      : "h-10 w-10 justify-center"
                  } ${
                    isActive
                      ? "bg-sidebar-active font-semibold text-ink"
                      : "text-ink-secondary hover:bg-sidebar-active/60 hover:text-ink"
                  }`}
                >
                  <Icon className="h-4 w-4 shrink-0" strokeWidth={1.75} />
                  {sidebarOpen && item.label}
                </button>
              );
            })}
          </nav>

          {sidebarOpen && (
            <div className="px-2.5 py-2 text-[11px] font-medium text-ink-muted">
              DEMO · Raipur · No real payments
            </div>
          )}
        </aside>

        {/* Pure White Main Canvas */}
        <main className="relative flex min-h-screen flex-1 flex-col bg-white px-6 py-7 lg:px-10 min-w-0">

          {active === "overview" ? (
            <OverviewPage
              onOpenQueue={() => setActive("queue")}
              onSearchSubmit={handleQuickSearch}
            />
          ) : active === "queue" ? (
            <ReviewQueuePage api={api} externalQuery={globalQuery} />
          ) : active === "bookings" ? (
            <BookingsPage />
          ) : (
            <ReportsPage />
          )}
        </main>
      </div>
    </MotionConfig>
  );
}

export default App;
