import { useEffect, useState, type ReactNode } from "react";
import {
  Download,
  Menu,
  PanelLeftClose,
  PanelLeftOpen,
  X,
} from "lucide-react";
import { motion } from "motion/react";
import type { AdminLayout } from "../../utils/adminLayout";
import type { AdminThemeChoice } from "../../utils/adminTheme";
import type { NavItem } from "../CommandPalette";
import { LATEST_RELEASE_URL, MobileAppCard } from "../MobileAppCard";
import { ThemePicker } from "../ThemePicker";
import "../winter/sthavya-winter.js";
import { ALL_NAV_ITEMS, getNavBadgeCount, NAV_GROUPS } from "./navConfig";
import { ProfileMenu } from "./ShellControls";

export type { AdminLayout };

function useMediaQuery(query: string): boolean {
  const [matches, setMatches] = useState(() =>
    typeof window !== "undefined" && typeof window.matchMedia === "function"
      ? window.matchMedia(query).matches
      : true,
  );

  useEffect(() => {
    if (typeof window === "undefined" || typeof window.matchMedia !== "function") {
      return;
    }
    const mq = window.matchMedia(query);
    const onChange = (e: MediaQueryListEvent) => setMatches(e.matches);
    mq.addEventListener("change", onChange);
    return () => mq.removeEventListener("change", onChange);
  }, [query]);

  return matches;
}

export function AppShell({
  layout = "sidebar",
  onLayoutChange,
  active,
  onNavigate,
  pendingCount,
  openReportsCount,
  onOpenPending,
  onOpenReports,
  onOpenSearch,
  themeChoice,
  onThemeChange,
  isLive,
  onSignOut,
  fullBleed = false,
  children,
}: {
  layout?: AdminLayout;
  onLayoutChange?: (layout: AdminLayout) => void;
  active: NavItem;
  onNavigate: (item: NavItem) => void;
  pendingCount: number;
  openReportsCount: number;
  onOpenPending: () => void;
  onOpenReports: () => void;
  onOpenSearch: () => void;
  themeChoice: AdminThemeChoice;
  onThemeChange: (choice: AdminThemeChoice) => void;
  isLive: boolean;
  onSignOut?: () => void;
  fullBleed?: boolean;
  children: ReactNode;
}) {
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const isDesktop = useMediaQuery("(min-width: 900px)");

  function handleNav(item: NavItem) {
    onNavigate(item);
    setMobileMenuOpen(false);
  }

  function renderNavList(isExpanded: boolean) {
    return (
      <nav
        className={`min-h-0 flex-1 overflow-y-auto ${
          isExpanded
            ? "w-full space-y-5 pr-0.5"
            : "flex w-full flex-col items-center space-y-3"
        }`}
        aria-label="Admin navigation"
      >
        {NAV_GROUPS.map((group) => (
          <div
            key={group.label}
            className={
              isExpanded ? "space-y-1" : "flex flex-col items-center gap-1"
            }
          >
            {isExpanded && (
              <p className="px-3 pb-1 text-[12px] font-medium text-sidebar-muted">
                {group.label}
              </p>
            )}
            {group.items.map((item) => {
              const Icon = item.icon;
              const isActive = active === item.id;
              const count = getNavBadgeCount(
                item.id,
                pendingCount,
                openReportsCount,
              );
              return (
                <button
                  key={item.id}
                  type="button"
                  title={item.label}
                  aria-label={item.label}
                  aria-current={isActive ? "page" : undefined}
                  onClick={() => handleNav(item.id)}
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
                    <Icon
                      className="h-[18px] w-[18px] shrink-0"
                      strokeWidth={1.75}
                    />
                    {isExpanded && (
                      <span className="truncate">{item.label}</span>
                    )}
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
    );
  }

  function renderSidebarBottom(isExpanded: boolean) {
    return (
      <div
        className={`mt-auto shrink-0 space-y-2 border-t border-sidebar-border pt-3 ${
          isExpanded ? "w-full" : "flex w-full flex-col items-center"
        }`}
      >
        <sthavya-winter
          className={isExpanded ? "w-full" : "w-12"}
        ></sthavya-winter>

        <ThemePicker
          value={themeChoice}
          onChange={onThemeChange}
          compact={!isExpanded}
        />

        <MobileAppCard compact={!isExpanded} />

        {/* Profile row: avatar, name (opens ProfileMenu upwards) */}
        <div
          className={`flex items-center border-t border-sidebar-border pt-2 ${
            isExpanded ? "w-full" : "flex-col"
          }`}
        >
          <ProfileMenu
            isLive={isLive}
            onSignOut={onSignOut}
            showName={isExpanded}
            direction="up"
            align="left"
            layout={layout}
            onLayoutChange={onLayoutChange}
            showLayoutOption={isDesktop}
          />
        </div>
      </div>
    );
  }

  return (
    <div
      data-layout={layout}
      className={`shell flex min-h-dvh w-full bg-background text-foreground ${
        layout === "sidebar" ? "flex-col min-[900px]:flex-row" : "flex-col"
      }`}
    >
      {/* Mobile slim header (<900px): menu button, logo */}
      <header className="sticky top-0 z-30 flex h-14 shrink-0 items-center justify-between border-b border-sidebar-border bg-sidebar px-3 text-sidebar-foreground min-[900px]:hidden">
        <div className="flex items-center gap-2.5">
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
          <img
            src="/Sthavya_Logo_Transparent.png"
            alt="STHAVYA"
            className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
          />
          <span className="font-heading text-base font-bold text-sidebar-foreground">
            STHAVYA
          </span>
        </div>
      </header>

      {/* Mobile drawer (<900px) — mounts <sthavya-winter> only when open on mobile */}
      {!isDesktop && mobileMenuOpen && (
        <div className="fixed inset-0 z-40 flex min-[900px]:hidden">
          <div
            className="fixed inset-0 bg-foreground/30"
            onClick={() => setMobileMenuOpen(false)}
            aria-hidden="true"
          />
          <aside className="admin-sidebar relative z-10 flex h-dvh w-[260px] flex-col gap-3 border-r border-sidebar-border bg-sidebar p-3 text-sidebar-foreground">
            <div className="flex h-10 items-center justify-between px-1">
              <div className="flex items-center gap-2.5">
                <img
                  src="/Sthavya_Logo_Transparent.png"
                  alt="STHAVYA"
                  className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
                />
                <span className="font-heading text-[16px] font-bold text-sidebar-foreground">
                  STHAVYA
                </span>
              </div>
              <button
                type="button"
                aria-label="Close menu"
                onClick={() => setMobileMenuOpen(false)}
                className="inline-flex h-8 w-8 items-center justify-center rounded-[8px] text-sidebar-muted hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
              >
                <X className="h-[18px] w-[18px]" strokeWidth={1.75} />
              </button>
            </div>
            {renderNavList(true)}
            {renderSidebarBottom(true)}
          </aside>
        </div>
      )}

      {/* Desktop Layout A: Sidebar (>=900px), no top bar */}
      {isDesktop && layout === "sidebar" && (
        <aside
          className={`admin-sidebar sticky top-0 hidden h-dvh shrink-0 flex-col gap-3 border-r border-sidebar-border bg-sidebar text-sidebar-foreground transition-[width] duration-150 min-[900px]:flex ${
            sidebarOpen ? "w-[240px] p-3" : "w-[72px] items-center px-2 py-3"
          }`}
        >
          {/* 1. Logo and collapse button */}
          <div
            className={`flex shrink-0 items-center ${
              sidebarOpen
                ? "h-10 w-full justify-between px-1.5"
                : "h-auto flex-col gap-2"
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
              className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-[8px] text-sidebar-muted transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              {sidebarOpen ? (
                <PanelLeftClose className="h-[18px] w-[18px]" strokeWidth={1.75} />
              ) : (
                <PanelLeftOpen className="h-[18px] w-[18px]" strokeWidth={1.75} />
              )}
            </button>
          </div>

          {/* 2. Scrollable nav items in Work and Explore groups */}
          {renderNavList(sidebarOpen)}

          {/* 4 & 5. Bottom pinned: snow globe, Theme, Get Android app, Profile row */}
          {renderSidebarBottom(sidebarOpen)}
        </aside>
      )}

      {/* Desktop Layout C: One 60px Top Bar (>=900px), all tabs in one line */}
      {isDesktop && layout === "topbar" && (
        <header className="sticky top-0 z-30 flex h-[60px] shrink-0 items-center justify-between gap-4 border-b border-sidebar-border bg-sidebar px-4 text-sidebar-foreground lg:px-6">
          {/* Left: logo + all nav tabs in one line */}
          <div className="flex h-full min-w-0 flex-1 items-center gap-5">
            <div className="flex shrink-0 items-center gap-2.5">
              <img
                src="/Sthavya_Logo_Transparent.png"
                alt="STHAVYA"
                className="admin-sidebar-logo h-7 w-7 shrink-0 object-contain"
              />
              <span className="font-heading text-[16px] font-bold tracking-tight text-sidebar-foreground">
                STHAVYA
              </span>
            </div>

            <nav
              aria-label="Admin navigation"
              className="flex h-full min-w-0 items-center gap-0.5 overflow-x-auto"
            >
              {ALL_NAV_ITEMS.map((item) => {
                const isActive = active === item.id;
                const count = getNavBadgeCount(
                  item.id,
                  pendingCount,
                  openReportsCount,
                );
                return (
                  <button
                    key={item.id}
                    type="button"
                    aria-current={isActive ? "page" : undefined}
                    onClick={() => handleNav(item.id)}
                    className={`relative flex h-full shrink-0 items-center gap-1.5 px-3 text-[14px] whitespace-nowrap transition-colors ${
                      isActive
                        ? "font-bold text-sidebar-foreground"
                        : "font-medium text-sidebar-muted hover:text-sidebar-foreground"
                    }`}
                  >
                    <span>{item.label}</span>
                    {count > 0 && (
                      <span className="inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-signal px-1.5 text-[12px] font-semibold text-signal-foreground tabular-nums">
                        {count}
                      </span>
                    )}
                    {isActive && (
                      <motion.span
                        layoutId="topbar-active-bar"
                        transition={{ duration: 0.2, ease: [0.2, 0, 0, 1] }}
                        aria-hidden="true"
                        className="absolute right-1 bottom-0 left-1 h-[3px] rounded-t-full bg-signal"
                      />
                    )}
                  </button>
                );
              })}
            </nav>
          </div>

          {/* Right: snow globe (52px), Android app icon, theme icon, avatar */}
          <div className="flex shrink-0 items-center gap-2">
            <div className="shrink-0 overflow-hidden" style={{ width: "52px", margin: 0 }}>
              <sthavya-winter
                style={{ width: "52px", margin: 0 }}
              ></sthavya-winter>
            </div>
            <a
              href={LATEST_RELEASE_URL}
              target="_blank"
              rel="noopener noreferrer"
              title="Get the Android app"
              aria-label="Get the Android app"
              className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
            >
              <Download className="h-[18px] w-[18px]" strokeWidth={1.75} />
            </a>
            <ThemePicker
              value={themeChoice}
              onChange={onThemeChange}
              compact
              placement="bottom-end"
            />
            <ProfileMenu
              isLive={isLive}
              onSignOut={onSignOut}
              showName={false}
              direction="down"
              align="right"
              layout={layout}
              onLayoutChange={onLayoutChange}
              showLayoutOption={isDesktop}
            />
          </div>
        </header>
      )}

      {/* Main page content */}
      <main
        className={`min-w-0 flex-1 ${
          fullBleed
            ? "flex flex-col p-0"
            : "mx-auto w-full max-w-[1440px] p-4 sm:p-6"
        }`}
      >
        {children}
      </main>
    </div>
  );
}
