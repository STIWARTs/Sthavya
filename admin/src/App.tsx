import { useCallback, useEffect, useMemo, useRef, useState } from "react";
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
import { AdminLoginPage } from "./components/AdminLoginPage";
import { BookingsPage } from "./components/BookingsPage";
import { Toast } from "./components/FeedbackStates";
import { MobileAppCard } from "./components/MobileAppCard";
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

export function App({ api: injectedApi }: { api?: AdminApi }) {
  const useLiveAuth = !injectedApi && isSupabaseConfigured && supabaseClient !== null;
  const [authReady, setAuthReady] = useState(!useLiveAuth);
  const [hasSession, setHasSession] = useState(!useLiveAuth);
  const deferAuthRedirectRef = useRef(false);

  useEffect(() => {
    if (!useLiveAuth || !supabaseClient) return;
    let active = true;
    void supabaseClient.auth.getSession().then(({ data }) => {
      if (!active) return;
      if (!deferAuthRedirectRef.current) {
        setHasSession(data.session !== null);
      }
      setAuthReady(true);
    });
    const {
      data: { subscription },
    } = supabaseClient.auth.onAuthStateChange((_event, session) => {
      if (!active) return;
      if (session === null) {
        deferAuthRedirectRef.current = false;
        setHasSession(false);
      } else if (!deferAuthRedirectRef.current) {
        setHasSession(true);
      }
      setAuthReady(true);
    });
    return () => {
      active = false;
      subscription.unsubscribe();
    };
  }, [useLiveAuth]);

  const handleSignIn = useCallback(
    async (email: string, password: string): Promise<boolean> => {
      if (!supabaseClient) return false;
      deferAuthRedirectRef.current = true;
      try {
        const { error: signInError } =
          await supabaseClient.auth.signInWithPassword({
            email: email.trim(),
            password,
          });
        if (signInError) {
          deferAuthRedirectRef.current = false;
          return false;
        }
        return true;
      } catch (err) {
        deferAuthRedirectRef.current = false;
        throw err;
      }
    },
    [],
  );

  const handleSignedIn = useCallback(() => {
    deferAuthRedirectRef.current = false;
    setHasSession(true);
  }, []);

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
    return (
      <AdminLoginPage
        signIn={handleSignIn}
        onSuccess={handleSignedIn}
        lobbyClient={supabaseClient}
      />
    );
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
    document.documentElement.dataset.ui = "admin";
    return () => {
      delete document.documentElement.dataset.ui;
    };
  }, []);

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
  const activeLabel =
    primaryNav.find((item) => item.id === active)?.label ?? "Overview";
  const today = new Intl.DateTimeFormat("en-GB", {
    day: "numeric",
    month: "long",
    year: "numeric",
    timeZone: "Asia/Kolkata",
  }).format(new Date());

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
        className={`admin-nav flex-1 space-y-1 ${isExpanded ? "w-full" : "flex flex-col items-center"}`}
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
              className={`admin-nav-item relative flex items-center rounded-[12px] text-[15px] font-medium transition ${
                isExpanded
                  ? "h-10 w-full justify-between px-3"
                  : "h-10 w-10 justify-center"
              } ${
                isActive
                  ? "is-active font-semibold"
                  : ""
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
                <span className="admin-nav-count inline-flex h-5 min-w-5 items-center justify-center rounded-[6px] px-1.5 text-xs font-semibold tabular-nums">
                  {pendingCount}
                </span>
              )}
            </button>
          );
        })}
      </nav>

      {isExpanded ? (
        <div className="mt-auto">
          <MobileAppCard />
          <div className="mt-3 space-y-2 border-t border-line pt-3">
            <button
              type="button"
              onClick={() => setIsDark((d) => !d)}
              className="admin-sidebar-action flex h-9 w-full items-center gap-2 rounded-[12px] px-3 text-sm font-medium"
            >
              {isDark ? (
                <Sun className="h-4 w-4" strokeWidth={1.75} />
              ) : (
                <Moon className="h-4 w-4" strokeWidth={1.75} />
              )}
              {isDark ? "Light mode" : "Dark mode"}
            </button>
            {onSignOut && (
              <button
                type="button"
                onClick={onSignOut}
                className="admin-sidebar-signout flex h-9 w-full items-center gap-2 rounded-[12px] px-3 text-sm font-medium"
              >
                <LogOut className="h-4 w-4" strokeWidth={1.75} />
                Sign out
              </button>
            )}
          </div>
        </div>
      ) : (
        <div className="mt-auto flex flex-col items-center gap-2">
          <MobileAppCard compact />
          {onSignOut && (
            <button
              type="button"
              aria-label="Sign out"
              title="Sign out"
              onClick={onSignOut}
              className="admin-sidebar-signout inline-flex h-10 w-10 items-center justify-center rounded-[8px]"
            >
              <LogOut className="h-4 w-4" strokeWidth={1.75} />
            </button>
          )}
        </div>
      )}
    </>
  );

  return (
    <MotionConfig reducedMotion="user">
      <div className="admin-shell flex min-h-screen w-full flex-col bg-ground text-ink-900 lg:flex-row">
        {/* Mobile header (<1024px) */}
        <header className="admin-mobile-header flex items-center justify-between border-b border-line px-4 py-3 lg:hidden">
          <div className="flex items-center gap-2.5">
            <img
              src="/Sthavya_Logo_Transparent.png"
              alt="STHAVYA"
              className="h-7 w-7 shrink-0 object-contain"
            />
            <span className="font-heading text-base font-bold">
              STHAVYA
            </span>
          </div>
          <button
            type="button"
            aria-label={mobileMenuOpen ? "Close menu" : "Open menu"}
            onClick={() => setMobileMenuOpen((v) => !v)}
            className="admin-mobile-menu inline-flex h-10 w-10 items-center justify-center rounded-[10px] border border-line"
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
          <div className="admin-mobile-drawer flex flex-col border-b border-line p-4 lg:hidden">
            {navContent(true)}
          </div>
        )}

        {/* Desktop Sidebar (>=1024px) */}
        <aside
          className={`admin-sidebar sticky top-0 hidden h-screen shrink-0 flex-col border-r transition-[width] duration-150 lg:flex ${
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
                className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
              />
              {sidebarOpen && (
                <span className="truncate font-heading text-base font-bold tracking-tight">
                  STHAVYA
                </span>
              )}
            </div>
            <button
              type="button"
              aria-label={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              title={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              onClick={() => setSidebarOpen((open) => !open)}
              className="admin-sidebar-toggle inline-flex h-8 w-8 items-center justify-center rounded-[8px] transition"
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
        <main className="admin-main min-w-0 flex-1 p-4 sm:p-6 lg:px-9 lg:py-7">
          <div className="admin-topbar mb-7 flex flex-wrap items-center justify-between gap-4">
            <div>
              <p className="text-[13px] font-semibold text-ink-700">
                Workspace <span className="mx-1.5 text-ink-500">/</span>
                <span className="text-ink-900">{activeLabel}</span>
              </p>
              <p className="mt-1 text-xs text-ink-500">
                Raipur pilot <span aria-hidden="true">·</span> {today}
              </p>
            </div>
          </div>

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
