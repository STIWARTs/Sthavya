import { useEffect, useRef, useState } from "react";
import {
  Bell,
  Check,
  LogOut,
  PanelLeft,
  PanelTop,
  Search,
  UserRound,
} from "lucide-react";
import type { AdminLayout } from "../../utils/adminLayout";

export function SearchButton({
  onClick,
  variant = "sidebar",
}: {
  onClick: () => void;
  variant?: "sidebar" | "icon";
}) {
  if (variant === "icon") {
    return (
      <button
        type="button"
        onClick={onClick}
        aria-label="Search (Ctrl K)"
        title="Search (Ctrl K)"
        className="inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
      >
        <Search className="h-[18px] w-[18px]" strokeWidth={1.75} />
      </button>
    );
  }

  return (
    <button
      type="button"
      onClick={onClick}
      aria-label="Open search and command palette"
      className="flex h-9 w-full items-center justify-between gap-2 rounded-[8px] border border-sidebar-border bg-sidebar px-2.5 text-[13px] text-sidebar-muted transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
    >
      <span className="flex min-w-0 items-center gap-2">
        <Search className="h-[16px] w-[16px] shrink-0" strokeWidth={1.75} />
        <span className="truncate">Search...</span>
      </span>
      <kbd className="shrink-0 rounded border border-sidebar-border px-1.5 py-0.5 font-mono text-[11px] text-sidebar-muted">
        Ctrl K
      </kbd>
    </button>
  );
}

export function NotificationBell({
  pendingCount,
  openReportsCount,
  onOpenPending,
  onOpenReports,
  align = "left",
  direction = "up",
}: {
  pendingCount: number;
  openReportsCount: number;
  onOpenPending: () => void;
  onOpenReports: () => void;
  align?: "left" | "right";
  direction?: "up" | "down";
}) {
  const [open, setOpen] = useState(false);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    function onPointerDown(e: MouseEvent) {
      if (ref.current && !ref.current.contains(e.target as Node)) {
        setOpen(false);
      }
    }
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") setOpen(false);
    }
    document.addEventListener("mousedown", onPointerDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onPointerDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open]);

  const total = pendingCount + openReportsCount;
  const posClass = `${direction === "up" ? "bottom-full mb-2" : "top-full mt-2"} ${
    align === "right" ? "right-0" : "left-0"
  }`;

  return (
    <div ref={ref} className="relative">
      <button
        type="button"
        aria-label="Notifications"
        title="Notifications"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="relative inline-flex h-9 w-9 items-center justify-center rounded-[8px] border border-sidebar-border bg-sidebar text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground"
      >
        <Bell className="h-[18px] w-[18px]" strokeWidth={1.75} />
        {total > 0 && (
          <span
            aria-hidden="true"
            className="absolute top-1.5 right-1.5 h-2 w-2 rounded-full bg-signal"
          />
        )}
      </button>

      {open && (
        <div
          className={`shadow-float absolute z-50 w-64 rounded-[12px] border border-border bg-popover p-3 text-popover-foreground ${posClass}`}
        >
          <div className="mb-2 flex items-center justify-between">
            <span className="text-[13px] font-semibold">Alerts</span>
            <span className="rounded-full bg-neutral-bg px-2 py-0.5 text-[12px] text-neutral">
              Live counts
            </span>
          </div>
          <div className="space-y-1 text-[13px]">
            <button
              type="button"
              onClick={() => {
                setOpen(false);
                onOpenPending();
              }}
              className="flex w-full items-center justify-between rounded-[8px] px-2.5 py-2 text-left hover:bg-accent"
            >
              <span>Pending listings</span>
              <span className="font-semibold tabular-nums">{pendingCount}</span>
            </button>
            <button
              type="button"
              onClick={() => {
                setOpen(false);
                onOpenReports();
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
  );
}

export function ProfileMenu({
  isLive,
  onSignOut,
  showName = true,
  direction = "up",
  align = "left",
  layout,
  onLayoutChange,
  showLayoutOption = true,
}: {
  isLive: boolean;
  onSignOut?: () => void;
  showName?: boolean;
  direction?: "up" | "down";
  align?: "left" | "right";
  layout?: AdminLayout;
  onLayoutChange?: (layout: AdminLayout) => void;
  showLayoutOption?: boolean;
}) {
  const [open, setOpen] = useState(false);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    function onPointerDown(e: MouseEvent) {
      if (ref.current && !ref.current.contains(e.target as Node)) {
        setOpen(false);
      }
    }
    function onKeyDown(e: KeyboardEvent) {
      if (e.key === "Escape") setOpen(false);
    }
    document.addEventListener("mousedown", onPointerDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onPointerDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open]);

  const posClass = `${direction === "up" ? "bottom-full mb-2" : "top-full mt-2"} ${
    align === "right" ? "right-0" : "left-0"
  }`;

  return (
    <div ref={ref} className={`relative ${showName ? "min-w-0 flex-1" : ""}`}>
      <button
        type="button"
        aria-label="Operator profile menu"
        title="Operator"
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className={`flex items-center rounded-[8px] text-left transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground ${
          showName
            ? "h-10 w-full gap-2.5 px-1.5"
            : "h-9 w-9 justify-center"
        }`}
      >
        <span className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-full border border-sidebar-border bg-sidebar-accent text-sidebar-accent-foreground">
          <UserRound className="h-[16px] w-[16px]" strokeWidth={1.75} />
        </span>
        {showName && (
          <span className="min-w-0 flex-1">
            <span className="block truncate text-[13px] font-semibold leading-4 text-sidebar-foreground">
              Operator
            </span>
            <span className="block truncate text-[12px] leading-4 text-sidebar-muted">
              {isLive ? "Live" : "Demo"}
            </span>
          </span>
        )}
      </button>

      {open && (
        <div
          className={`shadow-float absolute z-50 w-52 rounded-[12px] border border-border bg-popover p-1.5 text-popover-foreground ${posClass}`}
        >
          <div className="px-2.5 py-2">
            <p className="text-[13px] font-semibold text-foreground">
              Operator
            </p>
            <p className="text-[12px] text-muted-foreground">
              {isLive ? "Live workspace" : "Demo workspace"}
            </p>
          </div>
          {showLayoutOption && layout && onLayoutChange && (
            <>
              <div className="my-1 border-t border-border" />
              <div className="hidden min-[900px]:block">
                <p className="px-2.5 pt-1.5 pb-1 text-[12px] font-medium text-muted-foreground">
                  Layout
                </p>
                <div role="radiogroup" aria-label="Workspace layout" className="space-y-0.5">
                  {(
                    [
                      { id: "sidebar", label: "Sidebar", icon: PanelLeft },
                      { id: "topbar", label: "Top bar", icon: PanelTop },
                    ] as const
                  ).map((opt) => {
                    const Icon = opt.icon;
                    const checked = layout === opt.id;
                    return (
                      <button
                        key={opt.id}
                        type="button"
                        role="radio"
                        aria-checked={checked}
                        onClick={() => onLayoutChange(opt.id)}
                        className={`flex h-9 w-full items-center justify-between gap-2 rounded-[8px] px-2.5 text-left text-[13px] font-medium transition-colors ${
                          checked
                            ? "bg-primary-soft text-primary"
                            : "text-foreground hover:bg-accent"
                        }`}
                      >
                        <span className="flex items-center gap-2">
                          <Icon className="h-[16px] w-[16px]" strokeWidth={1.75} />
                          {opt.label}
                        </span>
                        {checked && (
                          <Check className="h-3.5 w-3.5 shrink-0" strokeWidth={2.2} />
                        )}
                      </button>
                    );
                  })}
                </div>
              </div>
            </>
          )}
          {onSignOut && (
            <>
              <div className="my-1 border-t border-border" />
              <button
                type="button"
                onClick={() => {
                  setOpen(false);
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
  );
}
