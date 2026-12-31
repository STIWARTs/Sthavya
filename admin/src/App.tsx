import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { motion, MotionConfig } from "motion/react";
import { createDemoAdminApi, createEdgeAdminApi } from "./api";
import { AdminLoginPage } from "./components/AdminLoginPage";
import { BookingsPage } from "./components/BookingsPage";
import { CommandPalette, type NavItem } from "./components/CommandPalette";
import { Toast } from "./components/FeedbackStates";
import { MapPage } from "./components/MapPage";
import { OverviewPage } from "./components/OverviewPage";
import { OwnersPage } from "./components/OwnersPage";
import { ReportsPage } from "./components/ReportsPage";
import { ReviewQueuePage } from "./components/ReviewQueuePage";
import { AppShell } from "./components/shell/AppShell";
import { ActivityPage } from "./features/demo/ActivityPage";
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
import {
  readStoredAdminLayout,
  writeStoredAdminLayout,
  type AdminLayout,
} from "./utils/adminLayout";
import {
  isDarkAdminTheme,
  readStoredAdminTheme,
  resolveAdminTheme,
  writeStoredAdminTheme,
  type AdminThemeChoice,
} from "./utils/adminTheme";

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
  const [layout, setLayout] = useState<AdminLayout>(() =>
    readStoredAdminLayout(),
  );
  const handleLayoutChange = useCallback((next: AdminLayout) => {
    setLayout(next);
    writeStoredAdminLayout(next);
  }, []);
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

  function openQueue(
    filter: ListingStatus | "ALL" = "ALL",
    listingId?: string,
  ) {
    setQueueFilter(filter);
    setSelectedListingId(listingId ?? null);
    setActive("queue");
  }

  function openBookings(bookingId?: string) {
    setSelectedBookingId(bookingId ?? null);
    setActive("bookings");
  }

  function openReports(reportId?: string) {
    setSelectedReportId(reportId ?? null);
    setActive("reports");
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

  const fullBleed = active === "queue" || active === "map";

  return (
    <MotionConfig reducedMotion="user">
      <AppShell
        layout={layout}
        onLayoutChange={handleLayoutChange}
        active={active}
        onNavigate={setActive}
        pendingCount={pendingCount}
        openReportsCount={openReportsCount}
        onOpenPending={() => openQueue("PENDING")}
        onOpenReports={() => openReports()}
        onOpenSearch={() => setCommandOpen(true)}
        themeChoice={themeChoice}
        onThemeChange={handleThemeChange}
        isLive={isLive}
        onSignOut={onSignOut}
        fullBleed={fullBleed}
      >
        <motion.div
          key={active}
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ duration: 0.15, ease: [0.2, 0, 0, 1] }}
          className={fullBleed ? "flex min-h-0 flex-1 flex-col" : ""}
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
      </AppShell>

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
        onSelectLayout={handleLayoutChange}
      />

      <Toast
        message={toastMessage}
        onDismiss={() => setToastMessage(null)}
      />
    </MotionConfig>
  );
}

export default App;
