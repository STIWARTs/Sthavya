import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import {
  Activity,
  Bell,
  CalendarDays,
  ClipboardCheck,
  Flag,
  House,
  LogOut,
  MapPin,
  Menu,
  PanelLeftClose,
  PanelLeftOpen,
  Search,
  UserRound,
  Users,
  X,
} from "lucide-react";
import { motion, MotionConfig } from "motion/react";
import { createDemoAdminApi, createEdgeAdminApi } from "./api";
import { AdminLoginPage } from "./components/AdminLoginPage";
import { BookingsPage } from "./components/BookingsPage";
import { CommandPalette, type NavItem } from "./components/CommandPalette";
import { Toast } from "./components/FeedbackStates";
import { MapPage } from "./components/MapPage";
import { MobileAppCard } from "./components/MobileAppCard";
import { OverviewPage } from "./components/OverviewPage";
import { OwnersPage } from "./components/OwnersPage";
import { ReportsPage } from "./components/ReportsPage";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import { ThemePicker } from "./components/ThemePicker";
import "./components/winter/sthavya-winter.js";
import { ActivityPage } from "./features/demo/ActivityPage";
import {
  isDarkAdminTheme,
  readStoredAdminTheme,
  resolveAdminTheme,
  writeStoredAdminTheme,
  type AdminThemeChoice,
} from "./utils/adminTheme";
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

const navGroups: Array<{
  label: string;
  items: Array<{
    id: NavItem;
    label: string;
    icon: typeof House;
  }>;
}> = [
  {
    label: "Work",
    items: [
      { id: "overview", label: "Overview", icon: House },
      { id: "queue", label: "Review queue", icon: ClipboardCheck },
      { id: "bookings", label: "Bookings", icon: CalendarDays },
      { id: "reports", label: "Reports", icon: Flag },
    ],
  },
  {
    label: "Explore",
    items: [
      { id: "map", label: "Map", icon: MapPin },
      { id: "owners", label: "Owners", icon: Users },
      { id: "activity", label: "Activity", icon: Activity },
    ],
  },
];

const allNavItems = navGroups.flatMap((group) => group.items);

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
  const [themeChoice, setThemeChoice] = useState<AdminThemeChoice>(() =>
    readStoredAdminTheme(),
  );
  const [systemPrefersDark, setSystemPrefersDark] = useState(() =>
    typeof window !== "undefined" && typeof window.matchMedia === "function"
      ? window.matchMedia("(prefers-color-scheme: dark)").matches
      : false,
  );

  useEffect(() => {
    if (typeof window === "undefined" || typeof window.matchMedia !== "function") {
      return;
    }
    const mq = window.matchMedia("(prefers-color-scheme: dark)");
    const onChange = (e: MediaQueryListEvent) => setSystemPrefersDark(e.matches);
    mq.addEventListener("change", onChange);
    return () => mq.removeEventListener("change", onChange);
  }, []);

  const resolvedTheme = resolveAdminTheme(themeChoice, systemPrefersDark);
  const isDarkTheme = isDarkAdminTheme(resolvedTheme);

  const handleThemeChange = useCallback((next: AdminThemeChoice) => {
    setThemeChoice(next);
    writeStoredAdminTheme(next);
  }, []);

  useLayoutEffect(() => {
    const root = document.documentElement;
    root.dataset.ui = "admin";
    root.dataset.theme = resolvedTheme;
    root.classList.toggle("dark", isDarkTheme);
    return () => {
      delete root.dataset.ui;
      delete root.dataset.theme;
      root.classList.remove("dark");
    };
  }, [resolvedTheme, isDarkTheme]);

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
  const [commandOpen, setCommandOpen] = useState(false);
  const [profileOpen, setProfileOpen] = useState(false);
  const [bellOpen, setBellOpen] = useState(false);
  const profileRef = useRef<HTMLDivElement>(null);
  const bellRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    function onKeyDown(e: KeyboardEvent) {
      const target = e.target as HTMLElement | null;
      const tag = target?.tagName?.toLowerCase();
      const isTyping =
        tag === "input" ||
        tag === "textarea" ||
        tag === "select" ||
        Boolean(target?.isContentEditable);

      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        setCommandOpen((open) => !open);
        return;
      }
      if (!isTyping && e.key === "/") {
        e.preventDefault();
        setCommandOpen(true);
      }
    }
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, []);

  useEffect(() => {
    function onClickOutside(e: MouseEvent) {
      if (
        profileRef.current &&
        !profileRef.current.contains(e.target as Node)
      ) {
        setProfileOpen(false);
      }
      if (bellRef.current && !bellRef.current.contains(e.target as Node)) {
        setBellOpen(false);
      }
    }
    document.addEventListener("mousedown", onClickOutside);
    return () => document.removeEventListener("mousedown", onClickOutside);
  }, []);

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
  const openReportsCount = reports.filter((r) => r.status === "OPEN").length;
  const activeLabel =
    allNavItems.find((item) => item.id === active)?.label ?? "Overview";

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
        className={`flex-1 space-y-5 ${isExpanded ? "w-full" : "flex flex-col items-center space-y-3"}`}
        aria-label="Admin navigation"
      >
        {navGroups.map((group) => (
          <div key={group.label} className={isExpanded ? "space-y-1" : "flex flex-col items-center gap-1"}>
            {isExpanded && (
              <p className="px-3 pb-1 text-[12px] font-medium text-sidebar-muted">
                {group.label}
              </p>
            )}
            {group.items.map((item) => {
              const Icon = item.icon;
              const isActive = active === item.id;
              const count =
                item.id === "queue"
                  ? pendingCount
                  : item.id === "reports"
                    ? openReportsCount
                    : 0;
              return (
                <button
                  key={item.id}
                  type="button"
                  title={item.label}
                  aria-label={item.label}
                  aria-current={isActive ? "page" : undefined}
                  onClick={() => {
                    setActive(item.id);
                    setMobileMenuOpen(false);
                  }}
                  className={`relative flex items-center rounded-[8px] text-[14px] font-medium transition-colors ${
                    isExpanded
                      ? "h-9 w-full justify-between px-3"
                      : "h-10 w-10 justify-center"
                  } ${
                    isActive
                      ? "bg-sidebar-accent text-sidebar-accent-foreground"
                      : "text-sidebar-foreground hover:bg-sidebar-accent/70 hover:text-sidebar-accent-foreground"
                  }`}
                >
                  {isActive && (
                    <motion.span
                      layoutId="sidebar-active-bar"
                      transition={{ duration: 0.2, ease: [0.2, 0, 0, 1] }}
                      aria-hidden="true"
                      className="absolute top-1.5 bottom-1.5 left-0 w-[3px] rounded-full bg-sidebar-accent-foreground"
                    />
                  )}
                  <span className="flex min-w-0 items-center gap-2.5">
                    <Icon className="h-[18px] w-[18px] shrink-0" strokeWidth={1.75} />
                    {isExpanded && <span className="truncate">{item.label}</span>}
                  </span>
                  {isExpanded && count > 0 && (
                    <span className="inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-signal px-1.5 text-[12px] font-semibold text-signal-foreground tabular-nums">
                      {count}
                    </span>
                  )}
                  {!isExpanded && count > 0 && (
                    <span
                      aria-hidden="true"
                      className="absolute top-1 right-1 h-2 w-2 rounded-full bg-signal"
                    />
                  )}
                </button>
              );
            })}
          </div>
        ))}
      </nav>

      <div
        className={`mt-auto space-y-2 border-t border-sidebar-border pt-3 ${
          isExpanded ? "w-full" : "flex flex-col items-center"
        }`}
      >
        <sthavya-winter className={isExpanded ? "w-full" : "w-12"}></sthavya-winter>
        <ThemePicker
          value={themeChoice}
          onChange={handleThemeChange}
          compact={!isExpanded}
        />
        <MobileAppCard compact={!isExpanded} />
      </div>
    </>
  );

  return (
    <MotionConfig reducedMotion="user">
      <div className="flex min-h-screen w-full flex-col bg-background text-foreground lg:flex-row">
        {/* Mobile header (<1024px) */}
        <header className="flex h-14 items-center justify-between border-b border-sidebar-border bg-sidebar px-4 text-sidebar-foreground lg:hidden">
          <div className="flex items-center gap-2.5">
            <img
              src="/Sthavya_Logo_Transparent.png"
              alt="STHAVYA"
              className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
            />
            <span className="font-heading text-base font-bold text-sidebar-foreground">
              STHAVYA
            </span>
          </div>
          <div className="flex items-center gap-2">
            <button
              type="button"
              aria-label="Search (Ctrl K)"
              title="Search (Ctrl K)"
              onClick={() => setCommandOpen(true)}
              className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              <Search className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </button>
            <button
              type="button"
              aria-label={mobileMenuOpen ? "Close menu" : "Open menu"}
              onClick={() => setMobileMenuOpen((v) => !v)}
              className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              {mobileMenuOpen ? (
                <X className="h-[18px] w-[18px]" strokeWidth={1.75} />
              ) : (
                <Menu className="h-[18px] w-[18px]" strokeWidth={1.75} />
              )}
            </button>
          </div>
        </header>

        {/* Mobile menu drawer */}
        {mobileMenuOpen && (
          <div className="flex flex-col gap-4 border-b border-sidebar-border bg-sidebar p-4 text-sidebar-foreground lg:hidden">
            {navContent(true)}
            {onSignOut && (
              <div className="flex flex-col gap-1 border-t border-sidebar-border pt-3">
                <button
                  type="button"
                  onClick={onSignOut}
                  className="flex h-9 w-full items-center gap-2.5 rounded-[8px] px-3 text-sm font-medium text-danger hover:bg-danger-bg"
                >
                  <LogOut className="h-[18px] w-[18px]" strokeWidth={1.75} />
                  Sign out
                </button>
              </div>
            )}
          </div>
        )}

        {/* Desktop Sidebar (>=1024px) */}
        <aside
          className={`admin-sidebar sticky top-0 hidden h-screen shrink-0 flex-col border-r border-sidebar-border bg-sidebar text-sidebar-foreground transition-[width] duration-150 lg:flex ${
            sidebarOpen ? "w-[240px] p-3" : "w-[72px] items-center px-2 py-3"
          }`}
        >
          <div
            className={`mb-4 flex h-10 items-center ${
              sidebarOpen ? "w-full justify-between px-2" : "h-auto flex-col gap-2"
            }`}
          >
            <div className="flex min-w-0 items-center gap-2.5">
              <img
                src="/Sthavya_Logo_Transparent.png"
                alt="STHAVYA"
                className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
              />
              {sidebarOpen && (
                <span className="truncate font-heading text-[16px] font-bold tracking-tight text-sidebar-foreground">
                  STHAVYA
                </span>
              )}
            </div>
            <button
              type="button"
              aria-label={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              title={sidebarOpen ? "Collapse sidebar" : "Expand sidebar"}
              onClick={() => setSidebarOpen((open) => !open)}
              className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-sidebar-muted transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              {sidebarOpen ? (
                <PanelLeftClose className="h-[18px] w-[18px]" strokeWidth={1.75} />
              ) : (
                <PanelLeftOpen className="h-[18px] w-[18px]" strokeWidth={1.75} />
              )}
            </button>
          </div>

          {navContent(sidebarOpen)}
        </aside>

        {/* Right column: 56px Top Bar + Content */}
        <div className="flex min-w-0 flex-1 flex-col">
          <header className="sticky top-0 z-20 flex h-14 shrink-0 items-center justify-between gap-4 border-b border-border bg-card px-4 sm:px-6">
            <h1 className="truncate font-heading text-[24px] font-bold leading-8 tracking-tight text-foreground">
              {activeLabel}
            </h1>

            <div className="flex shrink-0 items-center gap-2">
              <button
                type="button"
                onClick={() => setCommandOpen(true)}
                aria-label="Open search and command palette"
                className="hidden h-9 min-w-[200px] items-center justify-between gap-3 rounded-[8px] border border-border bg-background px-3 text-[13px] text-muted-foreground transition-colors hover:bg-accent sm:flex"
              >
                <span className="flex items-center gap-2">
                  <Search className="h-[16px] w-[16px]" strokeWidth={1.75} />
                  Search...
                </span>
                <kbd className="rounded border border-border bg-card px-1.5 py-0.5 font-mono text-[12px] text-muted-foreground">
                  Ctrl K
                </kbd>
              </button>

              <div className="relative" ref={bellRef}>
                <button
                  type="button"
                  aria-label="Notifications"
                  title="Notifications"
                  onClick={() => {
                    setBellOpen((o) => !o);
                    setProfileOpen(false);
                  }}
                  className="relative inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-border bg-card text-foreground transition-colors hover:bg-accent"
                >
                  <Bell className="h-[18px] w-[18px]" strokeWidth={1.75} />
                  {pendingCount + openReportsCount > 0 && (
                    <span
                      aria-hidden="true"
                      className="absolute top-1.5 right-1.5 h-2 w-2 rounded-full bg-signal"
                    />
                  )}
                </button>
                {bellOpen && (
                  <div className="shadow-float absolute right-0 mt-2 w-72 rounded-[12px] border border-border bg-popover p-3 text-popover-foreground">
                    <div className="mb-2 flex items-center justify-between">
                      <span className="text-[13px] font-semibold">Alerts</span>
                      <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] text-neutral">
                        Live counts
                      </span>
                    </div>
                    <div className="space-y-1.5 text-[13px]">
                      <button
                        type="button"
                        onClick={() => {
                          setBellOpen(false);
                          openQueue("PENDING");
                        }}
                        className="flex w-full items-center justify-between rounded-[8px] px-2.5 py-2 text-left hover:bg-accent"
                      >
                        <span>Pending listings</span>
                        <span className="font-semibold tabular-nums">{pendingCount}</span>
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          setBellOpen(false);
                          openReports();
                        }}
                        className="flex w-full items-center justify-between rounded-[8px] px-2.5 py-2 text-left hover:bg-accent"
                      >
                        <span>Open reports</span>
                        <span className="font-semibold tabular-nums">{openReportsCount}</span>
                      </button>
                    </div>
                  </div>
                )}
              </div>

              <div className="relative" ref={profileRef}>
                <button
                  type="button"
                  aria-label="Operator profile menu"
                  title="Profile"
                  onClick={() => {
                    setProfileOpen((o) => !o);
                    setBellOpen(false);
                  }}
                  className="inline-flex h-9 w-9 items-center justify-center rounded-full border border-border bg-primary-soft text-primary transition-colors hover:bg-accent"
                >
                  <UserRound className="h-[18px] w-[18px]" strokeWidth={1.75} />
                </button>
                {profileOpen && (
                  <div className="shadow-float absolute right-0 mt-2 w-52 rounded-[12px] border border-border bg-popover p-1.5 text-popover-foreground">
                    <div className="px-2.5 py-2">
                      <p className="text-[13px] font-semibold text-foreground">
                        Operator
                      </p>
                      <p className="text-[12px] text-muted-foreground">
                        {isLive ? "Live workspace" : "Demo workspace"}
                      </p>
                    </div>
                    {onSignOut && (
                      <>
                        <div className="my-1 border-t border-border" />
                        <button
                          type="button"
                          onClick={() => {
                            setProfileOpen(false);
                            onSignOut();
                          }}
                          className="flex h-9 w-full items-center gap-2 rounded-[8px] px-2.5 text-left text-[13px] font-medium text-destructive hover:bg-danger-bg"
                        >
                          <LogOut className="h-[16px] w-[16px]" strokeWidth={1.75} />
                          Sign out
                        </button>
                      </>
                    )}
                  </div>
                )}
              </div>
            </div>
          </header>

          <main
            className={`min-w-0 flex-1 ${
              active === "queue" || active === "map"
                ? "flex flex-col p-0"
                : "mx-auto w-full max-w-[1440px] p-4 sm:p-6"
            }`}
          >
            <motion.div
              key={active}
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              transition={{ duration: 0.15, ease: [0.2, 0, 0, 1] }}
              className={
                active === "queue" || active === "map"
                  ? "flex min-h-0 flex-1 flex-col"
                  : ""
              }
            >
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

              {active === "map" && (
                <MapPage listings={listings} onReviewListing={openQueue} />
              )}

              {active === "owners" && (
                <OwnersPage
                  listings={listings}
                  reports={reports}
                  onFilterOwner={(q) => {
                    setGlobalQuery(q);
                    setQueueFilter("ALL");
                    setActive("queue");
                  }}
                />
              )}

              {active === "activity" && (
                <ActivityPage onNotify={setToastMessage} />
              )}
            </motion.div>
          </main>
        </div>

        <CommandPalette
          open={commandOpen}
          onClose={() => setCommandOpen(false)}
          listings={listings}
          bookings={bookings}
          onNavigate={(item) => setActive(item)}
          onOpenListing={(id) => openQueue("ALL", id)}
          onOpenBooking={(id) => openBookings(id)}
          onOpenOwner={(ownerName) => {
            setGlobalQuery(ownerName);
            setQueueFilter("ALL");
            setActive("queue");
          }}
          onSelectTheme={handleThemeChange}
        />

        <Toast
          message={toastMessage}
          onDismiss={() => setToastMessage(null)}
        />
      </div>
    </MotionConfig>
  );
}

export default App;
