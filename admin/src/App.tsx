import { useCallback, useEffect, useMemo, useState } from "react";
import {
  CalendarDays,
  ClipboardCheck,
  Flag,
  House,
  LogOut,
  Menu,
  Moon,
  PanelLeftClose,
  PanelLeftOpen,
  Sun,
  X,
} from "lucide-react";
import { MotionConfig } from "motion/react";
import { createDemoAdminApi, createEdgeAdminApi } from "./api";
import { BookingsPage } from "./components/BookingsPage";
import { Toast } from "./components/FeedbackStates";
import { OverviewPage } from "./components/OverviewPage";
import { ReportsPage } from "./components/ReportsPage";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import {
  initialDemoBookings,
  initialDemoReports,
} from "./data/demoRecords";
import {
  isSupabaseConfigured,
  supabaseClient,
  supabaseUrl,
} from "./supabaseClient";
import type {
  AdminApi,
  AdminListing,
  DemoReport,
  ListingStatus,
} from "./types";

type NavItem = "overview" | "queue" | "bookings" | "reports";

const primaryNav: Array<{
  id: NavItem;
  label: string;
  icon: typeof House;
}> = [
  { id: "overview", label: "Overview", icon: House },
  { id: "queue", label: "Review queue", icon: ClipboardCheck },
  { id: "bookings", label: "Bookings", icon: CalendarDays },
  { id: "reports", label: "Reports", icon: Flag },
];

const demoFallbackApi = createDemoAdminApi();

function AdminSignIn({
  onSignedIn,
}: {
  onSignedIn: () => void;
}) {
  const [email, setEmail] = useState("admin@sthavya.local");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (!supabaseClient) return;
    setSubmitting(true);
    setError(null);
    try {
      const { error: signInError } =
        await supabaseClient.auth.signInWithPassword({
          email: email.trim(),
          password,
        });
      if (signInError) {
        setError(signInError.message);
        return;
      }
      onSignedIn();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Sign in failed.");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-ground p-6 text-ink-900">
      <div className="w-full max-w-sm rounded-xl border border-line bg-surface p-6">
        <div className="mb-6 flex items-center gap-2.5">
          <img
            src="/Sthavya_Logo_Transparent.png"
            alt="STHAVYA"
            className="h-8 w-8 shrink-0 object-contain"
          />
          <div>
            <h1 className="font-heading text-xl font-bold leading-6 text-ink-900">
              STHAVYA Admin
            </h1>
            <p className="text-xs text-ink-500">
              Sign in with your administrator account
            </p>
          </div>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label
              htmlFor="admin-email"
              className="mb-1.5 block text-[13px] font-medium text-ink-700"
            >
              Email
            </label>
            <input
              id="admin-email"
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="h-9 w-full rounded-[8px] border border-control-border bg-surface px-3 text-sm text-ink-900"
            />
          </div>

          <div>
            <label
              htmlFor="admin-password"
              className="mb-1.5 block text-[13px] font-medium text-ink-700"
            >
              Password
            </label>
            <input
              id="admin-password"
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="h-9 w-full rounded-[8px] border border-control-border bg-surface px-3 text-sm text-ink-900"
            />
          </div>

          {error && (
            <p role="alert" className="text-xs font-medium text-danger-fg">
              {error}
            </p>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="inline-flex h-9 w-full items-center justify-center rounded-[8px] bg-blue-600 px-4 text-sm font-medium text-surface transition hover:bg-blue-700 disabled:opacity-50"
          >
            {submitting ? "Signing in..." : "Sign in"}
          </button>
        </form>
      </div>
    </div>
  );
}

export function App({ api: injectedApi }: { api?: AdminApi }) {
  const useLiveAuth = !injectedApi && isSupabaseConfigured && supabaseClient !== null;
  const [authReady, setAuthReady] = useState(!useLiveAuth);
  const [hasSession, setHasSession] = useState(!useLiveAuth);

  useEffect(() => {
    if (!useLiveAuth || !supabaseClient) return;
    let active = true;
    void supabaseClient.auth.getSession().then(({ data }) => {
      if (!active) return;
      setHasSession(data.session !== null);
      setAuthReady(true);
    });
    const {
      data: { subscription },
    } = supabaseClient.auth.onAuthStateChange((_event, session) => {
      if (!active) return;
      setHasSession(session !== null);
      setAuthReady(true);
    });
    return () => {
      active = false;
      subscription.unsubscribe();
    };
  }, [useLiveAuth]);

  const api = useMemo<AdminApi>(() => {
    if (injectedApi) return injectedApi;
    if (useLiveAuth && supabaseClient) {
      const client = supabaseClient;
      return createEdgeAdminApi(supabaseUrl, async () => {
        const { data } = await client.auth.getSession();
        return data.session?.access_token ?? null;
      });
    }
    return demoFallbackApi;
  }, [injectedApi, useLiveAuth]);

  if (useLiveAuth && !authReady) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-ground text-sm text-ink-700">
        Loading admin console...
      </div>
    );
  }

  if (useLiveAuth && !hasSession) {
    return <AdminSignIn onSignedIn={() => setHasSession(true)} />;
  }

  return (
    <AdminConsole
      api={api}
      isLive={useLiveAuth}
      onSignOut={
        useLiveAuth && supabaseClient
          ? async () => {
              await supabaseClient?.auth.signOut();
              setHasSession(false);
            }
          : undefined
      }
    />
  );
}

function AdminConsole({
  api,
  isLive,
  onSignOut,
}: {
  api: AdminApi;
  isLive: boolean;
  onSignOut?: () => void;
}) {
  const [active, setActive] = useState<NavItem>("overview");
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [isDark, setIsDark] = useState(false);

  useEffect(() => {
    document.documentElement.classList.toggle("dark", isDark);
  }, [isDark]);

  const [listings, setListings] = useState<AdminListing[]>([]);
  const [loadingListings, setLoadingListings] = useState(true);
  const [listingsError, setListingsError] = useState<string | null>(null);

  const [bookings] = useState(initialDemoBookings);
  const [reports, setReports] = useState<DemoReport[]>(initialDemoReports);

  const [globalQuery, setGlobalQuery] = useState("");
  const [queueFilter, setQueueFilter] = useState<ListingStatus | "ALL">("ALL");
  const [selectedListingId, setSelectedListingId] = useState<string | null>(
    null,
  );
  const [selectedBookingId, setSelectedBookingId] = useState<string | null>(
    null,
  );
  const [selectedReportId, setSelectedReportId] = useState<string | null>(null);

  const [toastMessage, setToastMessage] = useState<string | null>(null);

  const loadListings = useCallback(async () => {
    setLoadingListings(true);
    setListingsError(null);
    try {
      const data = await api.listListings();
      setListings(data);
    } catch (err) {
      setListingsError(
        err instanceof Error ? err.message : "Failed to load listings.",
      );
    } finally {
      setLoadingListings(false);
    }
  }, [api]);

  useEffect(() => {
    void loadListings();
  }, [loadListings]);

  const pendingCount = listings.filter((l) => l.status === "PENDING").length;

  function openQueue(
    filter: ListingStatus | "ALL" = "ALL",
    listingId?: string,
  ) {
    setQueueFilter(filter);
    setSelectedListingId(listingId ?? null);
    setActive("queue");
    setMobileMenuOpen(false);
  }

  function openBookings(bookingId?: string) {
    setSelectedBookingId(bookingId ?? null);
    setActive("bookings");
    setMobileMenuOpen(false);
  }

  function openReports(reportId?: string) {
    setSelectedReportId(reportId ?? null);
    setActive("reports");
    setMobileMenuOpen(false);
  }

  function handleSearchSubmit(query: string) {
    setGlobalQuery(query);
    setQueueFilter("ALL");
    setActive("queue");
  }

  function handleResolveReport(id: string, note: string) {
    setReports((prev) =>
      prev.map((r) =>
        r.id === id ? { ...r, status: "RESOLVED", resolution_note: note } : r,
      ),
    );
  }

  const navContent = (isExpanded: boolean) => (
    <>
      <nav
        className={`flex-1 space-y-1 ${isExpanded ? "w-full" : "flex flex-col items-center"}`}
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
              onClick={() => {
                setActive(item.id);
                setMobileMenuOpen(false);
              }}
              className={`relative flex items-center rounded-[12px] text-[15px] font-medium transition ${
                isExpanded
                  ? "h-10 w-full justify-between px-3"
                  : "h-10 w-10 justify-center"
              } ${
                isActive
                  ? "bg-blue-50 font-semibold text-ink-900"
                  : "text-ink-700 hover:bg-ground hover:text-ink-900"
              }`}
            >
              {isActive && isExpanded && (
                <span
                  aria-hidden="true"
                  className="absolute top-1/2 left-0 h-5 w-[3px] -translate-y-1/2 rounded-full bg-marking"
                />
              )}
              <span className="flex items-center gap-2.5">
                <Icon className="h-[18px] w-[18px] shrink-0" strokeWidth={1.75} />
                {isExpanded && <span>{item.label}</span>}
              </span>
              {isExpanded && item.id === "queue" && pendingCount > 0 && (
                <span className="inline-flex h-5 min-w-5 items-center justify-center rounded-[6px] bg-pending-bg px-1.5 text-xs font-semibold text-pending-fg tabular-nums">
                  {pendingCount}
                </span>
              )}
            </button>
          );
        })}
      </nav>

      {isExpanded && (
        <div className="mt-4 space-y-2 border-t border-line pt-3">
          <button
            type="button"
            onClick={() => setIsDark((d) => !d)}
            className="flex h-9 w-full items-center gap-2 rounded-[12px] px-3 text-sm font-medium text-ink-700 hover:bg-ground hover:text-ink-900"
          >
            {isDark ? (
              <Sun className="h-4 w-4" strokeWidth={1.75} />
            ) : (
              <Moon className="h-4 w-4" strokeWidth={1.75} />
            )}
            {isDark ? "Light mode" : "Dark mode"}
          </button>
          <span className="demo-stamp">
            {isLive ? "LIVE LOCAL" : "DEMO DATA"}
          </span>
          {onSignOut && (
            <button
              type="button"
              onClick={onSignOut}
              className="flex h-9 w-full items-center gap-2 rounded-[12px] px-3 text-sm font-medium text-danger-fg hover:bg-danger-bg"
            >
              <LogOut className="h-4 w-4" strokeWidth={1.75} />
              Sign out
            </button>
          )}
        </div>
      )}
    </>
  );

  return (
    <MotionConfig reducedMotion="user">
      <div className="flex min-h-screen w-full flex-col bg-ground text-ink-900 lg:flex-row">
        {/* Mobile header (<1024px) */}
        <header className="flex items-center justify-between border-b border-line bg-surface px-4 py-3 lg:hidden">
          <div className="flex items-center gap-2.5">
            <img
              src="/Sthavya_Logo_Transparent.png"
              alt="STHAVYA"
              className="h-7 w-7 shrink-0 object-contain"
            />
            <span className="font-heading text-base font-bold text-ink-900">
              STHAVYA
            </span>
          </div>
          <button
            type="button"
            aria-label={mobileMenuOpen ? "Close menu" : "Open menu"}
            onClick={() => setMobileMenuOpen((v) => !v)}
            className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-line bg-surface text-ink-900"
          >
            {mobileMenuOpen ? (
              <X className="h-4 w-4" strokeWidth={1.75} />
            ) : (
              <Menu className="h-4 w-4" strokeWidth={1.75} />
            )}
          </button>
        </header>

        {/* Mobile menu drawer */}
        {mobileMenuOpen && (
          <div className="flex flex-col border-b border-line bg-surface p-4 lg:hidden">
            {navContent(true)}
          </div>
        )}

        {/* Desktop Sidebar (>=1024px) */}
        <aside
          className={`sticky top-0 hidden h-screen shrink-0 flex-col border-r border-line bg-surface transition-[width] duration-150 lg:flex ${
            sidebarOpen ? "w-[240px] p-4" : "w-[64px] items-center px-2 py-4"
          }`}
        >
          <div
            className={`mb-5 flex items-center ${
              sidebarOpen ? "w-full justify-between px-1" : "flex-col gap-3"
            }`}
          >
            <div className="flex min-w-0 items-center gap-2.5">
              <img
                src="/Sthavya_Logo_Transparent.png"
                alt="STHAVYA"
                className="h-7 w-7 shrink-0 object-contain"
              />
              {sidebarOpen && (
                <span className="truncate font-heading text-base font-bold tracking-tight text-ink-900">
                  STHAVYA
                </span>
              )}
            </div>
            <button
              type="button"
              aria-label={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              title={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              onClick={() => setSidebarOpen((open) => !open)}
              className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-ink-500 transition hover:bg-ground hover:text-ink-900"
            >
              {sidebarOpen ? (
                <PanelLeftClose className="h-4 w-4" strokeWidth={1.75} />
              ) : (
                <PanelLeftOpen className="h-4 w-4" strokeWidth={1.75} />
              )}
            </button>
          </div>

          {navContent(sidebarOpen)}
        </aside>

        {/* Main Canvas */}
        <main className="min-w-0 flex-1 bg-ground p-4 sm:p-6 lg:p-8">
          {active === "overview" && (
            <OverviewPage
              listings={listings}
              bookings={bookings}
              reports={reports}
              loading={loadingListings}
              error={listingsError}
              onRetry={loadListings}
              searchQuery={globalQuery}
              onSearchChange={setGlobalQuery}
              onSearchSubmit={handleSearchSubmit}
              onOpenQueue={openQueue}
              onOpenBookings={openBookings}
              onOpenReports={openReports}
            />
          )}

          {active === "queue" && (
            <ReviewQueuePage
              api={api}
              listings={listings}
              onListingsChange={setListings}
              externalQuery={globalQuery}
              onExternalQueryChange={setGlobalQuery}
              initialFilter={queueFilter}
              initialSelectedId={selectedListingId}
              onNotify={setToastMessage}
            />
          )}

          {active === "bookings" && (
            <BookingsPage
              bookings={bookings}
              initialSelectedId={selectedBookingId}
              onNotify={setToastMessage}
            />
          )}

          {active === "reports" && (
            <ReportsPage
              reports={reports}
              onResolveReport={handleResolveReport}
              initialSelectedId={selectedReportId}
              onNotify={setToastMessage}
            />
          )}
        </main>

        <Toast
          message={toastMessage}
          onDismiss={() => setToastMessage(null)}
        />
      </div>
    </MotionConfig>
  );
}

export default App;
