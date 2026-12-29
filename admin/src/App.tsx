import { useState } from "react";
import {
  BarChart3,
  CalendarDays,
  ClipboardCheck,
  Flag,
  Search,
  X,
} from "lucide-react";
import { AnimatePresence, MotionConfig, motion } from "motion/react";
import { createDemoAdminApi } from "./api";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import type { AdminApi } from "./types";

type NavItem = "queue" | "bookings" | "reports" | "overview";

const navItems: Array<{
  id: NavItem;
  label: string;
  icon: typeof ClipboardCheck;
}> = [
  { id: "queue", label: "Review queue", icon: ClipboardCheck },
  { id: "bookings", label: "Bookings", icon: CalendarDays },
  { id: "reports", label: "Reports", icon: Flag },
  { id: "overview", label: "Overview", icon: BarChart3 },
];

const defaultApi = createDemoAdminApi();

export function App({ api = defaultApi }: { api?: AdminApi }) {
  const [active, setActive] = useState<NavItem>("queue");
  const [searchOpen, setSearchOpen] = useState(false);
  const [globalQuery, setGlobalQuery] = useState("");

  const activeItem =
    navItems.find((item) => item.id === active) ?? navItems[0];

  return (
    <MotionConfig reducedMotion="user">
      <div className="flex min-h-screen w-full flex-col px-4 py-4 sm:px-6 sm:py-5 lg:px-8 lg:py-6">
        {/* Top Row: Brand Icon + Centered Floating Pill Bar (synced 1:1 with left rail) */}
        <header className="mb-5 grid w-full grid-cols-[1fr] items-center gap-4 lg:grid-cols-[54px_1fr_54px]">
          <div className="hidden lg:flex items-center justify-center">
            <div
              title="STHAVYA"
              className="flex h-[52px] w-[52px] items-center justify-center overflow-hidden rounded-full border border-white/70 bg-white/90 p-1.5 shadow-md"
            >
              <img
                src="/Sthavya_Logo_Transparent.png"
                alt="STHAVYA logo"
                className="h-full w-full object-contain"
              />
            </div>
          </div>

          <div className="flex justify-center min-w-0">
            <div className="spatial-pill flex max-w-full flex-nowrap items-center gap-1 rounded-full p-1.5">
              {navItems.map((item) => {
                const selected = active === item.id;
                const TabIcon = item.icon;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => setActive(item.id)}
                    className={`relative flex h-10 shrink-0 items-center gap-2 whitespace-nowrap rounded-full px-4 text-xs font-semibold transition sm:text-sm ${
                      selected
                        ? "text-ink"
                        : "text-white/90 hover:text-white"
                    }`}
                  >
                    {selected && (
                      <motion.span
                        layoutId="top-pill-active"
                        transition={{
                          type: "spring",
                          stiffness: 420,
                          damping: 32,
                        }}
                        className="absolute inset-0 rounded-full bg-white shadow-sm"
                      />
                    )}
                    <TabIcon className="relative z-10 h-4 w-4" />
                    <span className="relative z-10">{item.label}</span>
                  </button>
                );
              })}

              <button
                type="button"
                aria-label={searchOpen ? "Close search" : "Search queue"}
                onClick={() => {
                  setSearchOpen((v) => !v);
                  if (searchOpen) setGlobalQuery("");
                }}
                className="ml-1 flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-white/18 text-white transition hover:bg-white/28"
              >
                {searchOpen ? (
                  <X className="h-4 w-4" />
                ) : (
                  <Search className="h-4 w-4" />
                )}
              </button>
            </div>
          </div>

          <div className="hidden lg:flex items-center justify-center">
            <div
              title="Admin profile"
              aria-label="Admin profile"
              className="flex h-[52px] w-[52px] items-center justify-center overflow-hidden rounded-full border-2 border-white/80 bg-primary-soft shadow-md"
            >
              <svg
                viewBox="0 0 64 64"
                className="h-full w-full"
                fill="none"
                role="img"
                aria-label="Admin avatar"
              >
                <rect width="64" height="64" fill="#EFF4FF" />
                <circle cx="32" cy="32" r="30" fill="#DBEAFE" fillOpacity="0.6" />
                {/* Hair back */}
                <path
                  d="M17 30C17 20.6 23.7 13 32 13C40.3 13 47 20.6 47 30V41C47 43.2 45.2 45 43 45H21C18.8 45 17 43.2 17 41V30Z"
                  fill="#1E293B"
                />
                {/* Shoulders / top */}
                <path
                  d="M14 64C15.5 52.5 22.8 46 32 46C41.2 46 48.5 52.5 50 64H14Z"
                  fill="#175CD3"
                />
                {/* Collar accent */}
                <path
                  d="M27 46L32 52L37 46"
                  stroke="#FFFFFF"
                  strokeWidth="2.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
                {/* Neck */}
                <rect x="28" y="39" width="8" height="9" rx="4" fill="#F1C2A6" />
                {/* Face */}
                <ellipse cx="32" cy="31" rx="10.5" ry="11.5" fill="#F6CEB4" />
                {/* Hair bangs */}
                <path
                  d="M21 28C23 21.5 28 19 34 19C38.5 19 41.5 21 43 25C39.5 23.5 35 23 30 24.5C26 25.7 23.2 26.8 21 28Z"
                  fill="#0F172A"
                />
                {/* Eyes */}
                <circle cx="28" cy="31.5" r="1.4" fill="#0F172A" />
                <circle cx="36" cy="31.5" r="1.4" fill="#0F172A" />
                {/* Subtle blush */}
                <ellipse cx="25.5" cy="34.5" rx="2" ry="1" fill="#F8A5A5" fillOpacity="0.55" />
                <ellipse cx="38.5" cy="34.5" rx="2" ry="1" fill="#F8A5A5" fillOpacity="0.55" />
                {/* Smile */}
                <path
                  d="M28.5 36.2C29.5 37.6 31 38.2 32 38.2C33 38.2 34.5 37.6 35.5 36.2"
                  stroke="#9A5B47"
                  strokeWidth="1.6"
                  strokeLinecap="round"
                />
              </svg>
            </div>
          </div>
        </header>

        {/* Expandable floating search input */}
        <AnimatePresence>
          {searchOpen && (
            <motion.div
              initial={{ opacity: 0, y: -8, scale: 0.98 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, y: -8, scale: 0.98 }}
              transition={{ duration: 0.16 }}
              className="mx-auto mb-5 w-full max-w-lg"
            >
              <div className="relative">
                <Search className="pointer-events-none absolute left-4 top-1/2 h-4 w-4 -translate-y-1/2 text-ink-muted" />
                <input
                  type="text"
                  autoFocus
                  aria-label="Search review queue"
                  value={globalQuery}
                  onChange={(e) => {
                    setGlobalQuery(e.target.value);
                    if (active !== "queue") setActive("queue");
                  }}
                  placeholder="Search title, locality, or owner..."
                  className="spatial-tile w-full rounded-full py-2.5 pl-11 pr-4 text-sm text-ink outline-none placeholder:text-ink-muted focus:border-primary"
                />
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {/* Main Spatial Layout: Matching Left Rail + Full-Screen Glass Frame */}
        <div className="flex w-full flex-1 items-start gap-5 lg:gap-6">
          {/* Detached Left Vertical Icon Rail (exact same 4 items synced with top bar) */}
          <nav
            aria-label="Admin navigation"
            className="spatial-pill sticky top-6 hidden w-[54px] shrink-0 flex-col items-center gap-1.5 rounded-full p-1.5 lg:flex"
          >
            {navItems.map((item) => {
              const Icon = item.icon;
              const isActive = active === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  title={item.label}
                  aria-label={item.label}
                  onClick={() => setActive(item.id)}
                  className={`relative flex h-10 w-10 items-center justify-center rounded-full transition ${
                    isActive
                      ? "text-ink"
                      : "text-white/85 hover:bg-white/15 hover:text-white"
                  }`}
                >
                  {isActive && (
                    <motion.span
                      layoutId="rail-pill-active"
                      transition={{
                        type: "spring",
                        stiffness: 420,
                        damping: 32,
                      }}
                      className="absolute inset-0 rounded-full bg-white shadow-sm"
                    />
                  )}
                  <Icon className="relative z-10 h-[18px] w-[18px]" />
                </button>
              );
            })}
          </nav>

          {/* Main Frosted Full-Screen Window */}
          <main className="spatial-frame flex min-h-[calc(100vh-116px)] w-full flex-1 flex-col rounded-[36px] p-6 sm:p-8 lg:p-10 min-w-0">
            {active === "queue" ? (
              <ReviewQueuePage api={api} externalQuery={globalQuery} />
            ) : (
              <div className="spatial-tile flex flex-1 flex-col items-center justify-center rounded-[28px] p-10 text-center">
                <h1 className="font-heading text-3xl font-bold text-ink">
                  {activeItem.label}
                </h1>
                <p className="mt-2 max-w-md text-sm text-ink-secondary">
                  Operational views for bookings, reports, and overview arrive
                  in M13.
                </p>
              </div>
            )}
          </main>
        </div>

        {/* Mobile bottom floating rail */}
        <nav
          aria-label="Mobile admin navigation"
          className="spatial-pill fixed bottom-4 left-1/2 z-30 flex -translate-x-1/2 items-center gap-1.5 rounded-full p-1.5 lg:hidden"
        >
          {navItems.map((item) => {
            const Icon = item.icon;
            const isActive = active === item.id;
            return (
              <button
                key={item.id}
                type="button"
                aria-label={item.label}
                onClick={() => setActive(item.id)}
                className={`flex h-10 w-10 items-center justify-center rounded-full transition ${
                  isActive ? "bg-white text-ink shadow-sm" : "text-white/85"
                }`}
              >
                <Icon className="h-[18px] w-[18px]" />
              </button>
            );
          })}
        </nav>
      </div>
    </MotionConfig>
  );
}

export default App;
